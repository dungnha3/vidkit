import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart' as pc;

// ==========================================
// ISOLATE PAYLOADS
// ==========================================

class _EncryptPayload {
  final String inputPath;
  final String outputPath;
  final List<int> keyBytes;

  _EncryptPayload({
    required this.inputPath,
    required this.outputPath,
    required this.keyBytes,
  });
}

class _DecryptPayload {
  final String inputPath;
  final String outputPath;
  final List<int> keyBytes;

  _DecryptPayload({
    required this.inputPath,
    required this.outputPath,
    required this.keyBytes,
  });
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
  if (data.length < 28) throw ArgumentError('Data too short to be valid AES-GCM');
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
    throw ArgumentError('AES-GCM auth tag verification failed — file may be tampered: $e');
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

  final inputBytes = await inputFile.readAsBytes();
  const chunkSize = 1024 * 1024; // 1 MB
  final output = BytesBuilder();

  int offset = 0;
  while (offset < inputBytes.length) {
    final end = (offset + chunkSize).clamp(0, inputBytes.length);
    final chunk = inputBytes.sublist(offset, end);
    final encrypted = _aesGcmEncrypt(chunk, key);

    final sizeHeader = Uint8List(4);
    ByteData.view(sizeHeader.buffer).setUint32(0, encrypted.length, Endian.big);
    output.add(sizeHeader);
    output.add(encrypted);
    offset = end;
  }

  await outputFile.writeAsBytes(output.toBytes());
}

/// Decrypt file in a separate isolate using AES-256-GCM.
Future<void> _decryptFileIsolate(_DecryptPayload payload) async {
  final inputFile = File(payload.inputPath);
  final outputFile = File(payload.outputPath);
  final key = Uint8List.fromList(payload.keyBytes);

  final inputBytes = await inputFile.readAsBytes();
  final output = BytesBuilder();

  int offset = 0;
  while (offset < inputBytes.length) {
    if (offset + 4 > inputBytes.length) break;
    final size = ByteData.sublistView(inputBytes, offset, offset + 4).getUint32(0, Endian.big);
    offset += 4;

    if (offset + size > inputBytes.length) {
      throw ArgumentError('Malformed vault file: declared chunk size exceeds file length');
    }
    final encChunk = inputBytes.sublist(offset, offset + size);
    final decChunk = _aesGcmDecrypt(encChunk, key); // throws if tampered
    output.add(decChunk);
    offset += size;
  }

  await outputFile.writeAsBytes(output.toBytes());
}

// ==========================================
// VAULT SERVICE
// ==========================================

class VaultService {
  static final _localAuth = LocalAuthentication();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _keyStorageKey = 'vault_encryption_key_v3'; // bumped version → forces new key
  static const _pinSaltKey = 'vault_pin_salt_v1';          // per-install random salt

  // ==========================================
  // KEY MANAGEMENT (FlutterSecureStorage = Keystore/Keychain backed)
  // ==========================================

  /// Get or generate the 256-bit AES key from secure storage.
  static Future<Uint8List> _getKey() async {
    try {
      String? keyString = await _storage.read(key: _keyStorageKey);
      if (keyString == null) {
        final keyBytes = _randomBytes(32);
        keyString = base64.encode(keyBytes);
        await _storage.write(key: _keyStorageKey, value: keyString);
        debugPrint('VaultService: generated new AES-256 key in secure storage');
        return keyBytes;
      }
      return base64.decode(keyString);
    } on PlatformException catch (e) {
      throw Exception('VaultService: cannot access secure storage — $e');
    }
  }

  /// Exposed for testing ONLY.
  static Future<Uint8List> getEncryptionKey() => _getKey();

  // ==========================================
  // PIN HASHING  (SHA-256 with per-install random salt)
  // ==========================================

  /// Get or generate per-install random salt (stored in secure storage).
  static Future<String> _getPinSalt() async {
    String? salt = await _storage.read(key: _pinSaltKey);
    if (salt == null) {
      salt = base64.encode(_randomBytes(32));
      await _storage.write(key: _pinSaltKey, value: salt);
    }
    return salt;
  }

  static Future<String> _hashPin(String pin) async {
    final salt = await _getPinSalt();
    final bytes = utf8.encode(pin + salt);
    return sha256.convert(bytes).toString();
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
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  static Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_pin_hash');
    if (stored == null) return pin.isEmpty;
    return _constantTimeCompare(await _hashPin(pin), stored);
  }

  static Future<bool> verifyDecoyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_decoy_pin_hash');
    if (stored == null) return false;
    return _constantTimeCompare(await _hashPin(pin), stored);
  }

  static Future<void> setPin(String pin) async {
    await _storage.write(key: 'vault_pin_hash', value: await _hashPin(pin));
  }

  static Future<void> setDecoyPin(String pin) async {
    await _storage.write(key: 'vault_decoy_pin_hash', value: await _hashPin(pin));
  }

  static Future<bool> hasPin() async {
    return await _storage.read(key: 'vault_pin_hash') != null;
  }

  // ==========================================
  // FILE OPERATIONS
  // ==========================================

  static Future<Directory> _vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory('${dir.path}/.vault_files');
    if (!await vault.exists()) {
      await vault.create(recursive: true);
    }
    return vault;
  }

  /// Encrypt and move a file into the vault (runs in background isolate).
  static Future<void> moveToVault(File file) async {
    final key = await _getKey();
    final vaultDir = await _vaultDir();
    final filename = file.uri.pathSegments.last;
    final vaultFile = File('${vaultDir.path}/$filename.enc');

    await compute(_encryptFileIsolate, _EncryptPayload(
      inputPath: file.path,
      outputPath: vaultFile.path,
      keyBytes: key,
    ));

    // Verify vaultFile exists and has non-zero length before deleting source file
    if (await vaultFile.exists() && (await vaultFile.length()) > 0) {
      await file.delete();
      debugPrint('VaultService: encrypted and safely deleted original file: ${file.path} → ${vaultFile.path}');
    } else {
      throw Exception('Xác minh tệp mã hóa thất bại. Tệp nguồn được giữ nguyên để tránh mất mát dữ liệu.');
    }
  }

  /// Get all files stored in the vault.
  static Future<List<File>> getVaultFiles() async {
    final vaultDir = await _vaultDir();
    if (!await vaultDir.exists()) return [];
    return vaultDir
        .listSync()
        .where((e) => e is File && !e.path.endsWith('.nomedia'))
        .map((e) => File(e.path))
        .toList();
  }

  /// Decrypt and restore a vault file to a public directory (background isolate).
  static Future<void> restoreFromVault(File vaultFile, Directory publicDir) async {
    final key = await _getKey();
    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final restoredFile = File('${publicDir.path}/$filename');

    final cacheDir = await getTemporaryDirectory();
    final tempFile = File('${cacheDir.path}/temp_$filename');

    await compute(_decryptFileIsolate, _DecryptPayload(
      inputPath: vaultFile.path,
      outputPath: tempFile.path,
      keyBytes: key,
    ));

    await tempFile.copy(restoredFile.path);
    await tempFile.delete();
    await vaultFile.delete();
  }

  /// Get a temporary decrypted copy for playback (background isolate).
  static Future<File> getTempDecryptedFile(File vaultFile) async {
    final key = await _getKey();
    final cacheDir = await getTemporaryDirectory();
    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final tempFile = File('${cacheDir.path}/temp_$filename');

    await compute(_decryptFileIsolate, _DecryptPayload(
      inputPath: vaultFile.path,
      outputPath: tempFile.path,
      keyBytes: key,
    ));

    return tempFile;
  }

  /// Decrypt a file (alias for getTempDecryptedFile with dec_ prefix).
  static Future<File> decryptFile(File file) async {
    final key = await _getKey();
    final cacheDir = await getTemporaryDirectory();
    final filename = file.uri.pathSegments.last.replaceAll('.enc', '');
    final out = File('${cacheDir.path}/dec_$filename');

    await compute(_decryptFileIsolate, _DecryptPayload(
      inputPath: file.path,
      outputPath: out.path,
      keyBytes: key,
    ));

    return out;
  }
}
