import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart' as pc;

enum VaultOperation { list, play, move, restore, delete, changePin }

typedef VaultAuthorizationGuard =
    Future<bool> Function({required VaultOperation operation});
typedef VaultEpochAuthorization = bool Function(int epoch);

// ==========================================
// ISOLATE PAYLOADS
// ==========================================

class _EncryptPayload {
  _EncryptPayload({
    required this.inputPath,
    required this.outputPath,
    required this.keyBytes,
  });
  final String inputPath;
  final String outputPath;
  final List<int> keyBytes;
}

class _DecryptPayload {
  _DecryptPayload({
    required this.inputPath,
    required this.outputPath,
    required this.keyBytes,
  });
  final String inputPath;
  final String outputPath;
  final List<int> keyBytes;
}

// ==========================================
// AES-256-GCM HELPERS (top-level for isolate)
// ==========================================

/// Generate cryptographically secure random bytes.
Uint8List _randomBytes(int length) {
  final rng = Random.secure();
  return Uint8List.fromList(List.generate(length, (_) => rng.nextInt(256)));
}

/// Encrypt bytes with AES-256-GCM.
/// Output: [12-byte nonce][16-byte auth tag][ciphertext]
Uint8List _aesGcmEncrypt(Uint8List plaintext, Uint8List key) {
  final nonce = _randomBytes(12); // 96-bit nonce — GCM standard
  final cipher = pc.GCMBlockCipher(pc.AESEngine());
  final params = pc.AEADParameters(
    pc.KeyParameter(key),
    128, // 128-bit auth tag
    nonce,
    Uint8List(0), // no additional authenticated data
  );
  cipher.init(true, params);

  final ciphertext = cipher.process(plaintext);
  // ciphertext from pointycastle GCM already appends the 16-byte auth tag at end
  // Layout: nonce(12) + ciphertext+tag(n+16)
  final result = Uint8List(12 + ciphertext.length);
  result.setRange(0, 12, nonce);
  result.setRange(12, result.length, ciphertext);
  return result;
}

/// Decrypt bytes with AES-256-GCM. Throws [ArgumentError] if auth tag invalid.
Uint8List _aesGcmDecrypt(Uint8List data, Uint8List key) {
  if (data.length < 28)
    throw ArgumentError('Data too short to be valid AES-GCM');
  final nonce = data.sublist(0, 12);
  final ciphertextWithTag = data.sublist(12);

  final cipher = pc.GCMBlockCipher(pc.AESEngine());
  final params = pc.AEADParameters(
    pc.KeyParameter(key),
    128,
    nonce,
    Uint8List(0),
  );
  cipher.init(false, params);

  try {
    return cipher.process(ciphertextWithTag);
  } on pc.InvalidCipherTextException catch (e) {
    throw ArgumentError(
      'AES-GCM auth tag verification failed — file may be tampered: $e',
    );
  }
}

// ==========================================
// ISOLATE TOP-LEVEL FUNCTIONS
// ==========================================

/// Encrypt file in a separate isolate using AES-256-GCM.
/// Format: each chunk is [4-byte size][nonce+tag+ciphertext]
Future<void> _encryptFileIsolate(_EncryptPayload payload) async {
  final inputFile = File(payload.inputPath);
  final outputFile = File(payload.outputPath);
  final key = Uint8List.fromList(payload.keyBytes);

  final reader = await inputFile.open();
  final writer = await outputFile.open(mode: FileMode.write);

  try {
    const chunkSize = 1024 * 1024; // 1 MB
    while (true) {
      final chunk = await reader.read(chunkSize);
      if (chunk.isEmpty) break;

      final encrypted = _aesGcmEncrypt(chunk, key);

      final sizeHeader = Uint8List(4);
      ByteData.view(sizeHeader.buffer).setUint32(0, encrypted.length);

      await writer.writeFrom(sizeHeader);
      await writer.writeFrom(encrypted);
    }
  } finally {
    await reader.close();
    await writer.close();
  }
}

/// Decrypt file in a separate isolate using AES-256-GCM.
Future<void> _decryptFileIsolate(_DecryptPayload payload) async {
  final inputFile = File(payload.inputPath);
  final outputFile = File(payload.outputPath);
  final key = Uint8List.fromList(payload.keyBytes);

  final reader = await inputFile.open();
  final writer = await outputFile.open(mode: FileMode.write);

  try {
    final sizeBuffer = Uint8List(4);
    while (true) {
      final bytesRead = await reader.readInto(sizeBuffer);
      if (bytesRead == 0) break;
      if (bytesRead < 4) {
        throw ArgumentError('Malformed vault file: missing size header');
      }

      final size = ByteData.view(sizeBuffer.buffer).getUint32(0);

      final encChunk = await reader.read(size);
      if (encChunk.length < size) {
        throw ArgumentError(
          'Malformed vault file: declared chunk size exceeds file length',
        );
      }

      final decChunk = _aesGcmDecrypt(encChunk, key);
      await writer.writeFrom(decChunk);
    }
  } finally {
    await reader.close();
    await writer.close();
  }
}

// ==========================================
// VAULT SERVICE
// ==========================================

class VaultService {
  static final _localAuth = LocalAuthentication();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _keyStorageKey =
      'vault_encryption_key_v3'; // bumped version → forces new key
  static const _pinSaltKey = 'vault_pin_salt_v1'; // per-install random salt
  static const _pinVerifierVersion = 'v2';
  static const _pinKdfIterations = 210000;
  static const _vaultPlaintextPrefix = 'vault_plain_';
  static VaultAuthorizationGuard? _authorizationGuard;
  static int Function()? _currentEpoch;
  static VaultEpochAuthorization? _isEpochAuthorized;

  static void configureAuthorization({
    required VaultAuthorizationGuard guard,
    required int Function() currentEpoch,
    required VaultEpochAuthorization isEpochAuthorized,
  }) {
    if (_authorizationGuard != null) {
      throw StateError('Vault authorization is already configured');
    }
    _authorizationGuard = guard;
    _currentEpoch = currentEpoch;
    _isEpochAuthorized = isEpochAuthorized;
  }

  static Future<int> _requireAuthorization(VaultOperation operation) async {
    final guard = _authorizationGuard;
    final epoch = _currentEpoch?.call();
    if (guard == null ||
        epoch == null ||
        !(_isEpochAuthorized?.call(epoch) ?? false)) {
      throw StateError('Vault is locked for ${operation.name}');
    }
    if (!await guard(operation: operation)) {
      throw StateError('Vault is locked for ${operation.name}');
    }
    if (!(_isEpochAuthorized?.call(epoch) ?? false)) {
      throw StateError('Vault authorization was revoked');
    }
    return epoch;
  }

  static void _ensureEpochAuthorized(int epoch) {
    if (!(_isEpochAuthorized?.call(epoch) ?? false)) {
      throw StateError('Vault authorization was revoked');
    }
  }

  static File _vaultPlaintextFile(Directory directory, String filename) {
    final nonce =
        '${DateTime.now().microsecondsSinceEpoch}_${_randomBytes(4).join()}';
    return File('${directory.path}/$_vaultPlaintextPrefix${nonce}_$filename');
  }

  // ==========================================
  // KEY MANAGEMENT (FlutterSecureStorage = Keystore/Keychain backed)
  // ==========================================

  /// Get or generate the 256-bit AES key from secure storage.
  static Future<Uint8List> _getKey(int epoch) async {
    try {
      var keyString = await _storage.read(key: _keyStorageKey);
      _ensureEpochAuthorized(epoch);
      if (keyString == null) {
        final keyBytes = _randomBytes(32);
        keyString = base64.encode(keyBytes);
        _ensureEpochAuthorized(epoch);
        await _storage.write(key: _keyStorageKey, value: keyString);
        try {
          _ensureEpochAuthorized(epoch);
        } catch (_) {
          if (await _storage.read(key: _keyStorageKey) == keyString) {
            await _storage.delete(key: _keyStorageKey);
          }
          rethrow;
        }
        debugPrint('VaultService: generated new AES-256 key in secure storage');
        return keyBytes;
      }
      return base64.decode(keyString);
    } on PlatformException catch (e) {
      throw Exception('VaultService: cannot access secure storage — $e');
    }
  }

  /// Exposed for testing ONLY. Production callers still need an unlocked vault.
  static Future<Uint8List> getEncryptionKey() async {
    final epoch = await _requireAuthorization(VaultOperation.play);
    final key = await _getKey(epoch);
    _ensureEpochAuthorized(epoch);
    return key;
  }

  // ==========================================
  // PIN VERIFICATION (PBKDF2-HMAC-SHA256 with legacy migration)
  // ==========================================

  /// Get or generate per-install random salt (stored in secure storage).
  static Future<String> _getPinSalt([int? epoch]) async {
    var salt = await _storage.read(key: _pinSaltKey);
    if (epoch != null) _ensureEpochAuthorized(epoch);
    if (salt == null) {
      salt = base64.encode(_randomBytes(32));
      if (epoch != null) _ensureEpochAuthorized(epoch);
      await _storage.write(key: _pinSaltKey, value: salt);
      if (epoch != null) {
        try {
          _ensureEpochAuthorized(epoch);
        } catch (_) {
          if (await _storage.read(key: _pinSaltKey) == salt) {
            await _storage.delete(key: _pinSaltKey);
          }
          rethrow;
        }
      }
    }
    return salt;
  }

  static Future<String> _hashPin(String pin, [int? epoch]) async {
    final salt = await _getPinSalt(epoch);
    final derivator = pc.PBKDF2KeyDerivator(pc.HMac(pc.SHA256Digest(), 64))
      ..init(pc.Pbkdf2Parameters(base64.decode(salt), _pinKdfIterations, 32));
    final derived = derivator.process(Uint8List.fromList(utf8.encode(pin)));
    return '$_pinVerifierVersion\$$_pinKdfIterations\$${base64.encode(derived)}';
  }

  static Future<bool> _verifyStoredPin(
    String pin,
    String stored,
    String storageKey,
  ) async {
    if (stored.startsWith('$_pinVerifierVersion\$')) {
      return _constantTimeCompare(await _hashPin(pin), stored);
    }

    final salt = await _getPinSalt();
    final legacy = sha256.convert(utf8.encode(pin + salt)).toString();
    if (!_constantTimeCompare(legacy, stored)) return false;

    // Successful legacy authentication is the only migration authority.
    await _storage.write(key: storageKey, value: await _hashPin(pin));
    return true;
  }

  // ==========================================
  // BIOMETRIC
  // ==========================================

  static Future<bool> authenticate() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock Secure Vault',
        options: const AuthenticationOptions(biometricOnly: true),
      );
    } catch (_) {
      return false;
    }
  }

  // ==========================================
  // PIN VERIFICATION
  // ==========================================

  /// Constant-time compare to prevent timing attacks.
  static bool _constantTimeCompare(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  static Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_pin_hash');
    if (stored == null) return pin.isEmpty;
    return _verifyStoredPin(pin, stored, 'vault_pin_hash');
  }

  static Future<bool> verifyDecoyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_decoy_pin_hash');
    if (stored == null) return false;
    return _verifyStoredPin(pin, stored, 'vault_decoy_pin_hash');
  }

  static Future<void> setPin(String pin) async {
    final epoch = await _requireAuthorization(VaultOperation.changePin);
    final previous = await _storage.read(key: 'vault_pin_hash');
    _ensureEpochAuthorized(epoch);
    final next = await _hashPin(pin, epoch);
    _ensureEpochAuthorized(epoch);
    await _storage.write(key: 'vault_pin_hash', value: next);
    try {
      _ensureEpochAuthorized(epoch);
    } catch (_) {
      await _restoreStorageValue('vault_pin_hash', previous);
      rethrow;
    }
  }

  static Future<void> initializePin(String pin) async {
    if (await hasPin()) {
      throw StateError('Vault PIN is already configured');
    }
    await _storage.write(key: 'vault_pin_hash', value: await _hashPin(pin));
  }

  static Future<void> setDecoyPin(String pin) async {
    final epoch = await _requireAuthorization(VaultOperation.changePin);
    final previous = await _storage.read(key: 'vault_decoy_pin_hash');
    _ensureEpochAuthorized(epoch);
    final next = await _hashPin(pin, epoch);
    _ensureEpochAuthorized(epoch);
    await _storage.write(key: 'vault_decoy_pin_hash', value: next);
    try {
      _ensureEpochAuthorized(epoch);
    } catch (_) {
      await _restoreStorageValue('vault_decoy_pin_hash', previous);
      rethrow;
    }
  }

  static Future<void> _restoreStorageValue(String key, String? value) async {
    if (value == null) {
      await _storage.delete(key: key);
    } else {
      await _storage.write(key: key, value: value);
    }
  }

  static Future<bool> hasPin() async {
    return await _storage.read(key: 'vault_pin_hash') != null;
  }

  // ==========================================
  // FILE OPERATIONS
  // ==========================================

  static Future<Directory> _vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    return Directory('${dir.path}/.vault_files');
  }

  /// Encrypt and move a file into the vault (runs in background isolate).
  static Future<void> moveToVault(File file) async {
    final epoch = await _requireAuthorization(VaultOperation.move);
    final key = await _getKey(epoch);
    final vaultDir = await _vaultDir();
    _ensureEpochAuthorized(epoch);
    var createdVaultDir = false;
    if (!await vaultDir.exists()) {
      _ensureEpochAuthorized(epoch);
      await vaultDir.create(recursive: true);
      createdVaultDir = true;
      try {
        _ensureEpochAuthorized(epoch);
      } catch (_) {
        if (vaultDir.existsSync() && vaultDir.listSync().isEmpty) {
          vaultDir.deleteSync();
        }
        rethrow;
      }
    }
    final filename = file.uri.pathSegments.last;
    final vaultFile = File('${vaultDir.path}/$filename.enc');
    final stagingFile = File(
      '${vaultDir.path}/.vault_encrypt_${DateTime.now().microsecondsSinceEpoch}_$filename.enc',
    );

    try {
      await compute(
        _encryptFileIsolate,
        _EncryptPayload(
          inputPath: file.path,
          outputPath: stagingFile.path,
          keyBytes: key,
        ),
      );

      final stagingExists = await stagingFile.exists();
      _ensureEpochAuthorized(epoch);
      final stagingLength = stagingExists ? await stagingFile.length() : 0;
      _ensureEpochAuthorized(epoch);
      if (!stagingExists || stagingLength == 0) {
        throw Exception(
          'Xác minh tệp mã hóa thất bại. Tệp nguồn được giữ nguyên để tránh mất mát dữ liệu.',
        );
      }

      if (vaultFile.existsSync()) vaultFile.deleteSync();
      stagingFile.renameSync(vaultFile.path);
      file.deleteSync();
      debugPrint(
        'VaultService: encrypted and safely deleted original file: ${file.path} → ${vaultFile.path}',
      );
    } finally {
      if (stagingFile.existsSync()) stagingFile.deleteSync();
      if (createdVaultDir &&
          vaultDir.existsSync() &&
          vaultDir.listSync().isEmpty) {
        vaultDir.deleteSync();
      }
    }
  }

  /// Get all files stored in the vault.
  static Future<List<File>> getVaultFiles() async {
    final epoch = await _requireAuthorization(VaultOperation.list);
    final vaultDir = await _vaultDir();
    _ensureEpochAuthorized(epoch);
    final vaultExists = await vaultDir.exists();
    _ensureEpochAuthorized(epoch);
    if (!vaultExists) return [];
    final files = vaultDir
        .listSync()
        .where((e) => e is File && !e.path.endsWith('.nomedia'))
        .map((e) => File(e.path))
        .toList();
    _ensureEpochAuthorized(epoch);
    return files;
  }

  /// Decrypt and restore a vault file to a public directory (background isolate).
  static Future<void> restoreFromVault(
    File vaultFile,
    Directory publicDir,
  ) async {
    final epoch = await _requireAuthorization(VaultOperation.restore);
    final key = await _getKey(epoch);
    _ensureEpochAuthorized(epoch);
    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final restoredFile = File('${publicDir.path}/$filename');
    final stagingFile = File(
      '${publicDir.path}/.vault_restore_${DateTime.now().microsecondsSinceEpoch}_$filename',
    );

    final cacheDir = await getTemporaryDirectory();
    _ensureEpochAuthorized(epoch);
    final tempFile = _vaultPlaintextFile(cacheDir, filename);

    try {
      await compute(
        _decryptFileIsolate,
        _DecryptPayload(
          inputPath: vaultFile.path,
          outputPath: tempFile.path,
          keyBytes: key,
        ),
      );

      _ensureEpochAuthorized(epoch);
      await tempFile.copy(stagingFile.path);
      _ensureEpochAuthorized(epoch);

      if (restoredFile.existsSync()) restoredFile.deleteSync();
      stagingFile.renameSync(restoredFile.path);
      vaultFile.deleteSync();
    } finally {
      if (tempFile.existsSync()) tempFile.deleteSync();
      if (stagingFile.existsSync()) stagingFile.deleteSync();
    }
  }

  /// Get a temporary decrypted copy for playback (background isolate).
  static Future<File> getTempDecryptedFile(File vaultFile) async {
    final epoch = await _requireAuthorization(VaultOperation.play);
    final key = await _getKey(epoch);
    _ensureEpochAuthorized(epoch);
    final cacheDir = await getTemporaryDirectory();
    _ensureEpochAuthorized(epoch);
    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final tempFile = _vaultPlaintextFile(cacheDir, filename);

    try {
      await compute(
        _decryptFileIsolate,
        _DecryptPayload(
          inputPath: vaultFile.path,
          outputPath: tempFile.path,
          keyBytes: key,
        ),
      );

      _ensureEpochAuthorized(epoch);

      return tempFile;
    } catch (_) {
      if (await tempFile.exists()) await tempFile.delete();
      rethrow;
    }
  }

  /// Decrypt a file (alias for getTempDecryptedFile with dec_ prefix).
  static Future<File> decryptFile(File file) async {
    final epoch = await _requireAuthorization(VaultOperation.play);
    final key = await _getKey(epoch);
    _ensureEpochAuthorized(epoch);
    final cacheDir = await getTemporaryDirectory();
    _ensureEpochAuthorized(epoch);
    final filename = file.uri.pathSegments.last.replaceAll('.enc', '');
    final out = _vaultPlaintextFile(cacheDir, filename);

    try {
      await compute(
        _decryptFileIsolate,
        _DecryptPayload(
          inputPath: file.path,
          outputPath: out.path,
          keyBytes: key,
        ),
      );

      _ensureEpochAuthorized(epoch);

      return out;
    } catch (_) {
      if (await out.exists()) await out.delete();
      rethrow;
    }
  }

  static Future<void> deleteFromVault(File vaultFile) async {
    final epoch = await _requireAuthorization(VaultOperation.delete);
    _ensureEpochAuthorized(epoch);
    if (vaultFile.existsSync()) vaultFile.deleteSync();
  }

  static Future<void> deleteAllVaultFiles() async {
    final epoch = await _requireAuthorization(VaultOperation.delete);
    final vaultDir = await _vaultDir();
    _ensureEpochAuthorized(epoch);
    final vaultExists = await vaultDir.exists();
    _ensureEpochAuthorized(epoch);
    if (!vaultExists) return;
    for (final entry in vaultDir.listSync()) {
      if (entry is File && !entry.path.endsWith('.nomedia')) {
        entry.deleteSync();
      }
    }
  }

  static Future<void> emergencyWipe() async {
    final epoch = await _requireAuthorization(VaultOperation.delete);
    const credentialKeys = [
      _keyStorageKey,
      _pinSaltKey,
      'vault_pin_hash',
      'vault_decoy_pin_hash',
    ];
    final previousValues = <String, String?>{};
    for (final key in credentialKeys) {
      previousValues[key] = await _storage.read(key: key);
      _ensureEpochAuthorized(epoch);
    }
    final vaultDir = await _vaultDir();
    _ensureEpochAuthorized(epoch);
    final vaultExists = await vaultDir.exists();
    _ensureEpochAuthorized(epoch);

    try {
      for (final key in credentialKeys) {
        _ensureEpochAuthorized(epoch);
        await _storage.delete(key: key);
        _ensureEpochAuthorized(epoch);
      }

      if (vaultExists) {
        _ensureEpochAuthorized(epoch);
        for (final entry in vaultDir.listSync()) {
          if (entry is File && !entry.path.endsWith('.nomedia')) {
            entry.deleteSync();
          }
        }
      }
    } catch (_) {
      for (final entry in previousValues.entries) {
        await _restoreStorageValue(entry.key, entry.value);
      }
      rethrow;
    }
  }

  static Future<void> clearTemporaryPlaintextFiles() async {
    final cacheDir = await getTemporaryDirectory();
    if (!await cacheDir.exists()) return;
    for (final entry in cacheDir.listSync()) {
      if (entry is! File) continue;
      final name = entry.uri.pathSegments.last;
      if (name.startsWith(_vaultPlaintextPrefix)) {
        try {
          await entry.delete();
        } on FileSystemException {
          // A player/decrypt isolate may still hold the file; the post-decrypt
          // authorization check will make a second deletion attempt.
        }
      }
    }
  }
}
