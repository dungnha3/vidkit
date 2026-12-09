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
import 'package:video_downloader_app/services/android_media_store_service.dart';
import 'package:video_downloader_app/services/atomic_file_publisher.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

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

class _HashPinPayload {
  const _HashPinPayload({
    required this.pin,
    required this.saltBytes,
    required this.iterations,
    required this.version,
  });
  final String pin;
  final Uint8List saltBytes;
  final int iterations;
  final String version;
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
  if (data.length < 28) {
    throw ArgumentError('Data too short to be valid AES-GCM');
  }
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

String _hashPinIsolate(_HashPinPayload payload) {
  final derivator = pc.PBKDF2KeyDerivator(pc.HMac(pc.SHA256Digest(), 64))
    ..init(pc.Pbkdf2Parameters(payload.saltBytes, payload.iterations, 32));
  final derived = derivator.process(Uint8List.fromList(utf8.encode(payload.pin)));
  return '${payload.version}\$${payload.iterations}\$${base64.encode(derived)}';
}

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

/// Read exactly [length] bytes unless EOF is encountered before any byte.
///
/// [RandomAccessFile.read] may legally return fewer bytes than requested, so
/// Vault framing must not assume a single read fills the requested buffer.
Future<Uint8List?> _readExact(RandomAccessFile reader, int length) async {
  final buffer = Uint8List(length);
  var offset = 0;
  while (offset < length) {
    final read = await reader.readInto(buffer, offset, length);
    if (read == 0) {
      if (offset == 0) return null;
      throw ArgumentError('Malformed vault file: unexpected end of file');
    }
    offset += read;
  }
  return buffer;
}

/// Decrypt file in a separate isolate using AES-256-GCM.
Future<void> _decryptFileIsolate(_DecryptPayload payload) async {
  final inputFile = File(payload.inputPath);
  final outputFile = File(payload.outputPath);
  final key = Uint8List.fromList(payload.keyBytes);

  final reader = await inputFile.open();
  final writer = await outputFile.open(mode: FileMode.write);

  try {
    const maxEncryptedChunkSize = (1024 * 1024) + 28;
    while (true) {
      final sizeBuffer = await _readExact(reader, 4);
      if (sizeBuffer == null) break;

      final size = ByteData.view(sizeBuffer.buffer).getUint32(0);
      if (size < 28 || size > maxEncryptedChunkSize) {
        throw ArgumentError(
          'Malformed vault file: invalid encrypted chunk size $size',
        );
      }

      final encChunk = await _readExact(reader, size);
      if (encChunk == null) {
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

/// Narrow storage boundary for Vault credentials and their per-install salt.
///
/// The production implementation remains backed by FlutterSecureStorage. The
/// boundary exists so credential transactions can be tested with deterministic
/// read/write failures without replacing the file-encryption storage path.
abstract interface class VaultCredentialStorage {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

class _FlutterSecureCredentialStorage implements VaultCredentialStorage {
  const _FlutterSecureCredentialStorage(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class VaultService {
  static final _localAuth = LocalAuthentication();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static final VaultCredentialStorage _defaultCredentialStorage =
      _FlutterSecureCredentialStorage(_storage);

  /// Test-only replacement for credential reads/writes/deletes. Production
  /// callers leave this null and use the Keystore/Keychain-backed adapter.
  @visibleForTesting
  static VaultCredentialStorage? credentialStorageOverride;

  static VaultCredentialStorage get _credentialStorage =>
      credentialStorageOverride ?? _defaultCredentialStorage;

  static bool _credentialMutationActive = false;

  static Future<void> _mutateCredentials(Future<void> Function() action) async {
    if (_credentialMutationActive) {
      throw StateError('A Vault credential update is already in progress');
    }
    _credentialMutationActive = true;
    try {
      await action();
    } finally {
      _credentialMutationActive = false;
    }
  }

  @visibleForTesting
  static void resetCredentialStorageForTesting() {
    credentialStorageOverride = null;
  }

  /// Test-only replacement for the permanent-delete syscall. The production
  /// path always awaits [File.delete] and then verifies authoritative absence.
  @visibleForTesting
  static Future<void> Function(File file)? deleteFileOverride;

  @visibleForTesting
  static void resetDeleteFileOverrideForTesting() {
    deleteFileOverride = null;
  }

  /// Test-only replacement for Android public MediaStore cleanup when moving a
  /// public file into Vault.
  @visibleForTesting
  static Future<bool> Function(File file)? deletePublicMediaOverride;

  @visibleForTesting
  static void resetDeletePublicMediaOverrideForTesting() {
    deletePublicMediaOverride = null;
  }

  static const _keyStorageKey =
      'vault_encryption_key_v3'; // bumped version → forces new key
  static const _pinSaltKey = 'vault_pin_salt_v1'; // per-install random salt
  static const _pinVerifierVersion = 'v2';
  static const _pinKdfIterations = 210000;
  static const _vaultPlaintextPrefix = 'vault_plain_';
  static VaultAuthorizationGuard? _authorizationGuard;
  static int Function()? _currentEpoch;
  static VaultEpochAuthorization? _isEpochAuthorized;
  static VoidCallback? onFileRestoredToLibrary;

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
    final dotIndex = filename.lastIndexOf('.');
    final extension = dotIndex >= 0 ? filename.substring(dotIndex) : '';
    return File('${directory.path}/$_vaultPlaintextPrefix$nonce$extension');
  }

  static Future<Digest> _fileDigest(File file) async {
    if (!await file.exists()) {
      throw FileSystemException('File does not exist', file.path);
    }
    return sha256.bind(file.openRead()).first;
  }

  static Future<void> _verifyPlaintextCopy({
    required File expected,
    required File actual,
    required String failureMessage,
  }) async {
    if (!await actual.exists()) {
      throw FileSystemException(failureMessage, actual.path);
    }
    final expectedLength = await expected.length();
    final actualLength = await actual.length();
    if (expectedLength != actualLength) {
      throw FileSystemException(failureMessage, actual.path);
    }
    final expectedDigest = await _fileDigest(expected);
    final actualDigest = await _fileDigest(actual);
    if (expectedDigest != actualDigest) {
      throw FileSystemException(failureMessage, actual.path);
    }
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
    var salt = await _credentialStorage.read(_pinSaltKey);
    if (epoch != null) _ensureEpochAuthorized(epoch);
    if (salt == null) {
      salt = base64.encode(_randomBytes(32));
      if (epoch != null) _ensureEpochAuthorized(epoch);
      await _credentialStorage.write(_pinSaltKey, salt);
      if (epoch != null) {
        try {
          _ensureEpochAuthorized(epoch);
        } catch (_) {
          if (await _credentialStorage.read(_pinSaltKey) == salt) {
            await _credentialStorage.delete(_pinSaltKey);
          }
          rethrow;
        }
      }
    }
    return salt;
  }

  /// Test-only knob to force running PBKDF2 in a real background isolate even
  /// under `AutomatedTestWidgetsFlutterBinding` (when not running inside a
  /// FakeAsync `testWidgets` pump loop).
  @visibleForTesting
  static bool forceBackgroundPinKdfInTests = false;

  static Future<String> _hashPin(String pin, [int? epoch]) async {
    final salt = await _getPinSalt(epoch);
    final payload = _HashPinPayload(
      pin: pin,
      saltBytes: base64.decode(salt),
      iterations: _pinKdfIterations,
      version: _pinVerifierVersion,
    );
    final isWidgetTestBinding =
        kDebugMode &&
        BindingBase.debugBindingType()?.toString() ==
            'AutomatedTestWidgetsFlutterBinding';
    final useIsolate = !isWidgetTestBinding || forceBackgroundPinKdfInTests;
    final derived = useIsolate
        ? await compute(_hashPinIsolate, payload)
        : await Future<String>.microtask(() => _hashPinIsolate(payload));
    if (epoch != null) _ensureEpochAuthorized(epoch);
    return derived;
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
    await _credentialStorage.write(storageKey, await _hashPin(pin));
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
    final stored = await _credentialStorage.read('vault_pin_hash');
    if (stored == null) return false;
    return _verifyStoredPin(pin, stored, 'vault_pin_hash');
  }

  static Future<bool> verifyDecoyPin(String pin) async {
    final stored = await _credentialStorage.read('vault_decoy_pin_hash');
    if (stored == null) return false;
    return _verifyStoredPin(pin, stored, 'vault_decoy_pin_hash');
  }

  static bool isValidPin(String pin) {
    return RegExp(r'^\d{4}$').hasMatch(pin);
  }

  static Future<void> setPin(String pin) async {
    await _replacePinHash(
      pin: pin,
      targetKey: 'vault_pin_hash',
      oppositeKey: 'vault_decoy_pin_hash',
      mismatchMessage: 'Primary PIN must differ from decoy PIN',
    );
  }

  static Future<void> initializePin(String pin) async {
    if (!isValidPin(pin)) {
      throw ArgumentError('PIN must be exactly 4 digits');
    }
    if (await hasPin()) {
      throw StateError('Vault PIN is already configured');
    }
    await initializeCredentials(primaryPin: pin);
  }

  /// Creates the selected primary/decoy credential set as one logical
  /// transaction. Secure storage has no multi-key transaction primitive, so we
  /// snapshot every affected value, verify each committed value by read-back,
  /// and restore the snapshot on every failure.
  static Future<void> initializeCredentials({
    required String primaryPin,
    String? decoyPin,
  }) => _mutateCredentials(() async {
    if (!isValidPin(primaryPin)) {
      throw ArgumentError('PIN must be exactly 4 digits');
    }
    final normalizedDecoy = decoyPin?.trim();
    if (normalizedDecoy != null && normalizedDecoy.isNotEmpty) {
      if (!isValidPin(normalizedDecoy)) {
        throw ArgumentError('Decoy PIN must be exactly 4 digits');
      }
      if (normalizedDecoy == primaryPin) {
        throw ArgumentError('Primary PIN must differ from decoy PIN');
      }
    }
    if (await hasPin()) {
      throw StateError('Vault PIN is already configured');
    }

    const primaryKey = 'vault_pin_hash';
    const decoyKey = 'vault_decoy_pin_hash';
    final storage = _credentialStorage;
    final previous = <String, String?>{
      _pinSaltKey: await storage.read(_pinSaltKey),
      primaryKey: await storage.read(primaryKey),
      decoyKey: await storage.read(decoyKey),
    };

    try {
      // Prepare both hashes before publishing either credential. _hashPin may
      // create the salt; the snapshot above makes that mutation rollbackable.
      final primaryHash = await _hashPin(primaryPin);
      final decoyHash = normalizedDecoy == null || normalizedDecoy.isEmpty
          ? null
          : await _hashPin(normalizedDecoy);

      await storage.write(primaryKey, primaryHash);
      if (decoyHash == null) {
        await storage.delete(decoyKey);
      } else {
        await storage.write(decoyKey, decoyHash);
      }

      if (await storage.read(primaryKey) != primaryHash ||
          await storage.read(decoyKey) != decoyHash ||
          await storage.read(_pinSaltKey) == null) {
        throw StateError('Vault credential verification failed');
      }
    } catch (error) {
      Object? rollbackError;
      for (final entry in previous.entries) {
        try {
          await _restoreStorageSnapshotValue(storage, entry.key, entry.value);
        } catch (restoreFailure) {
          rollbackError ??= restoreFailure;
        }
      }
      if (rollbackError != null) {
        throw StateError(
          'Vault credential setup failed and rollback could not be confirmed',
        );
      }
      rethrow;
    }
  });

  static Future<void> setDecoyPin(String pin) async {
    await _replacePinHash(
      pin: pin,
      targetKey: 'vault_decoy_pin_hash',
      oppositeKey: 'vault_pin_hash',
      mismatchMessage: 'Decoy PIN must differ from primary PIN',
    );
  }

  /// Replaces one PIN verifier while preserving the complete credential
  /// snapshot if hashing, persistence, read-back or authorization fails.
  static Future<void> _replacePinHash({
    required String pin,
    required String targetKey,
    required String oppositeKey,
    required String mismatchMessage,
  }) => _mutateCredentials(() async {
    if (!isValidPin(pin)) {
      throw ArgumentError(
        targetKey == 'vault_pin_hash'
            ? 'PIN must be exactly 4 digits'
            : 'Decoy PIN must be exactly 4 digits',
      );
    }
    final epoch = await _requireAuthorization(VaultOperation.changePin);
    _ensureEpochAuthorized(epoch);
    final storage = _credentialStorage;
    final previous = <String, String?>{
      _pinSaltKey: await storage.read(_pinSaltKey),
      targetKey: await storage.read(targetKey),
      oppositeKey: await storage.read(oppositeKey),
    };

    try {
      // This read may migrate a legacy opposite verifier. The opposite value
      // is included in the snapshot so that migration is also rollback-safe.
      final oppositeMatches = oppositeKey == 'vault_pin_hash'
          ? await verifyPin(pin)
          : await verifyDecoyPin(pin);
      if (oppositeMatches) throw ArgumentError(mismatchMessage);
      _ensureEpochAuthorized(epoch);

      final next = await _hashPin(pin, epoch);
      final nextSalt = await storage.read(_pinSaltKey);
      _ensureEpochAuthorized(epoch);
      if (nextSalt == null) {
        throw StateError('PIN salt could not be verified');
      }
      await storage.write(targetKey, next);
      _ensureEpochAuthorized(epoch);
      final storedTarget = await storage.read(targetKey);
      final storedSalt = await storage.read(_pinSaltKey);
      if (storedTarget != next || storedSalt != nextSalt) {
        throw StateError('PIN update could not be verified');
      }
      _ensureEpochAuthorized(epoch);
    } catch (error) {
      Object? rollbackError;
      for (final entry in previous.entries) {
        try {
          await _restoreStorageSnapshotValue(storage, entry.key, entry.value);
        } catch (restoreFailure) {
          rollbackError ??= restoreFailure;
        }
      }
      if (rollbackError != null) {
        throw StateError(
          'PIN update failed and rollback could not be confirmed',
        );
      }
      rethrow;
    }
  });

  static Future<void> _restoreStorageSnapshotValue(
    VaultCredentialStorage storage,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await storage.delete(key);
    } else {
      await storage.write(key, value);
    }
    if (await storage.read(key) != value) {
      throw StateError('Credential rollback could not be verified');
    }
  }

  static Future<void> _restoreStorageValue(String key, String? value) async {
    if (value == null) {
      await _credentialStorage.delete(key);
    } else {
      await _credentialStorage.write(key, value);
    }
  }

  static Future<bool> hasPin() async {
    return await _credentialStorage.read('vault_pin_hash') != null;
  }

  // ==========================================
  // FILE OPERATIONS
  // ==========================================

  static Future<Directory> _vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    return Directory('${dir.path}/.vault_files');
  }

  /// Resolves a non-colliding file in [dir] based on [filename].
  /// If [filename] already exists, appends " (1)", " (2)", etc. before the extension.
  static File resolveUniqueFile(
    Directory dir,
    String filename, {
    String suffix = '',
  }) {
    final candidate = File('${dir.path}/$filename$suffix');
    if (!candidate.existsSync()) {
      return candidate;
    }

    final dotIndex = filename.lastIndexOf('.');
    final baseName = dotIndex > 0 ? filename.substring(0, dotIndex) : filename;
    final extension = dotIndex > 0 ? filename.substring(dotIndex) : '';

    var counter = 1;
    while (true) {
      final uniqueFile = File(
        '${dir.path}/$baseName ($counter)$extension$suffix',
      );
      if (!uniqueFile.existsSync()) {
        return uniqueFile;
      }
      counter++;
    }
  }

  /// Atomically publishes the complete [sourceFile] in [targetDir] without
  /// exposing a reservation or partial destination and without replacing an
  /// existing filesystem entry.
  ///
  /// Publication uses the operating system's atomic no-replace move primitive,
  /// with a POSIX hard-link fallback. The call either exposes the already-
  /// complete source at the candidate path or fails because another writer owns
  /// that path. There is no check/reopen window at the final path.
  ///
  /// Test hooks run immediately before the atomic publication attempt. The
  /// candidate path does not belong to this operation at that point.
  @visibleForTesting
  static void Function(Directory targetDir)? installHookAfterStaging;

  @visibleForTesting
  static void Function(File candidate, Directory targetDir)?
  testHookBeforeInstallPublication;

  @visibleForTesting
  static void Function(File candidate, Directory targetDir)?
  testHookOnInstallPublicationFailure;

  @visibleForTesting
  static void Function(File target)? testHookBeforeRenamePublication;

  @visibleForTesting
  static void Function(File target)? testHookOnRenamePublicationFailure;

  @visibleForTesting
  static void Function(File stagingFile)? testHookAfterEncryption;

  static File installFileNoClobber({
    required File sourceFile,
    required Directory targetDir,
    required String baseFilename,
    String suffix = '',
  }) {
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }
    final dotIndex = baseFilename.lastIndexOf('.');
    final nameWithoutExt = dotIndex > 0
        ? baseFilename.substring(0, dotIndex)
        : baseFilename;
    final ext = dotIndex > 0 ? baseFilename.substring(dotIndex) : '';

    if (!sourceFile.existsSync()) {
      throw FileSystemException('Source file does not exist', sourceFile.path);
    }
    if (sourceFile.lengthSync() == 0) {
      throw FileSystemException('Source file is empty', sourceFile.path);
    }

    installHookAfterStaging?.call(targetDir);

    var counter = 0;
    while (true) {
      final candidateName = counter == 0
          ? '$baseFilename$suffix'
          : '$nameWithoutExt ($counter)$ext$suffix';
      final candidate = File('${targetDir.path}/$candidateName');

      testHookBeforeInstallPublication?.call(candidate, targetDir);

      try {
        final published = publishFileNoReplace(sourceFile, candidate);
        if (!published) {
          counter++;
          continue;
        }
      } catch (_) {
        testHookOnInstallPublicationFailure?.call(candidate, targetDir);
        rethrow;
      }

      return candidate;
    }
  }

  /// Renames [source] to [target] atomically without clobbering an existing file.
  /// Throws [FileSystemException] if [target] already exists or is created concurrently.
  static void renameNoClobber(File source, File target) {
    if (source.path == target.path) return;
    if (target.existsSync()) {
      throw FileSystemException('Destination already exists', target.path);
    }

    testHookBeforeRenamePublication?.call(target);
    try {
      final published = publishFileNoReplace(source, target);
      if (!published) {
        throw FileSystemException(
          'Destination already exists or was created concurrently',
          target.path,
        );
      }
    } catch (_) {
      testHookOnRenamePublicationFailure?.call(target);
      rethrow;
    }
  }

  /// Checks whether an encrypted file for [filename] already exists in the vault.
  static Future<bool> hasVaultFile(String filename) async {
    final vaultDir = await _vaultDir();
    return File('${vaultDir.path}/$filename.enc').existsSync();
  }

  /// Encrypt and move a file into the vault (runs in background isolate).
  static Future<File> moveToVault(File file, {bool overwrite = false}) async {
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
    final vaultFile = overwrite
        ? File('${vaultDir.path}/$filename.enc')
        : resolveUniqueFile(vaultDir, filename, suffix: '.enc');
    final stagingFile = File(
      '${vaultDir.path}/.vault_encrypt_${DateTime.now().microsecondsSinceEpoch}_$filename.enc',
    );
    final cacheDir = await getTemporaryDirectory();
    _ensureEpochAuthorized(epoch);
    final verificationFile = _vaultPlaintextFile(cacheDir, filename);

    try {
      await compute(
        _encryptFileIsolate,
        _EncryptPayload(
          inputPath: file.path,
          outputPath: stagingFile.path,
          keyBytes: key,
        ),
      );

      testHookAfterEncryption?.call(stagingFile);
      final stagingExists = await stagingFile.exists();
      _ensureEpochAuthorized(epoch);
      final stagingLength = stagingExists ? await stagingFile.length() : 0;
      _ensureEpochAuthorized(epoch);
      if (!stagingExists || stagingLength == 0) {
        throw FileSystemException(
          'Encrypted Vault staging verification failed; source file was preserved',
          stagingFile.path,
        );
      }

      await compute(
        _decryptFileIsolate,
        _DecryptPayload(
          inputPath: stagingFile.path,
          outputPath: verificationFile.path,
          keyBytes: key,
        ),
      );
      _ensureEpochAuthorized(epoch);
      await _verifyPlaintextCopy(
        expected: file,
        actual: verificationFile,
        failureMessage:
            'Encrypted Vault round-trip verification failed; source file was preserved',
      );
      _ensureEpochAuthorized(epoch);

      final File finalVaultFile;
      if (overwrite) {
        if (vaultFile.existsSync()) vaultFile.deleteSync();
        stagingFile.renameSync(vaultFile.path);
        finalVaultFile = vaultFile;
      } else {
        finalVaultFile = installFileNoClobber(
          sourceFile: stagingFile,
          targetDir: vaultDir,
          baseFilename: filename,
          suffix: '.enc',
        );
      }
      _ensureEpochAuthorized(epoch);
      if (deletePublicMediaOverride != null &&
          AndroidMediaStoreService.isPublicMediaPath(file.path)) {
        final deleted = await deletePublicMediaOverride!(file);
        if (!deleted && file.existsSync()) {
          file.deleteSync();
        }
      } else if (Platform.isAndroid &&
          AndroidMediaStoreService.isPublicMediaPath(file.path)) {
        final deleted = await AndroidMediaStoreService.deletePublicFile(
          file.path,
        );
        if (!deleted && file.existsSync()) {
          file.deleteSync();
        }
      } else {
        file.deleteSync();
      }
      debugPrint('VaultService: encrypted and moved file to vault');
      return finalVaultFile;
    } finally {
      if (verificationFile.existsSync()) verificationFile.deleteSync();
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
        .where((entry) {
          if (entry is! File) return false;
          final name = entry.uri.pathSegments.last;
          return name.endsWith('.enc') && !name.startsWith('.vault_encrypt_');
        })
        .map((entry) => File(entry.path))
        .toList();
    _ensureEpochAuthorized(epoch);
    return files;
  }

  /// Decrypt and restore a vault file to the active Library location (custom dir or Movies/Music).
  static Future<File> restoreToLibrary(
    File vaultFile, {
    DownloadFileStore? fileStore,
    bool overwrite = false,
  }) async {
    final store = fileStore ?? downloadFileStore;
    final epoch = await _requireAuthorization(VaultOperation.restore);
    final key = await _getKey(epoch);
    _ensureEpochAuthorized(epoch);

    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final isAudio = DownloadFileStore.isAudio(filename);

    final targetDir = await store.directory(
      mediaType: isAudio ? DownloadMediaType.audio : DownloadMediaType.video,
    );
    _ensureEpochAuthorized(epoch);

    final resolvedTarget = overwrite
        ? File('${targetDir.path}/$filename')
        : resolveUniqueFile(targetDir, filename);

    final customPath = (await store.customDownloadDirectory())?.trim();
    final usesMediaStore =
        store.isAndroid && (customPath == null || customPath.isEmpty);

    final cacheDir = await getTemporaryDirectory();
    _ensureEpochAuthorized(epoch);
    final resolvedFilename = resolvedTarget.uri.pathSegments.last;
    final stagingFile = File('${cacheDir.path}/.staging_$resolvedFilename');
    File? destinationStagingFile;

    try {
      await compute(
        _decryptFileIsolate,
        _DecryptPayload(
          inputPath: vaultFile.path,
          outputPath: stagingFile.path,
          keyBytes: key,
        ),
      );

      _ensureEpochAuthorized(epoch);
      if (!await stagingFile.exists() || await stagingFile.length() == 0) {
        throw const FileSystemException('Decrypted file verification failed');
      }
      final plaintextLength = await stagingFile.length();
      final plaintextDigest = await _fileDigest(stagingFile);
      _ensureEpochAuthorized(epoch);

      File finalFile;
      if (usesMediaStore) {
        final namedStaging = File('${cacheDir.path}/$resolvedFilename');
        if (namedStaging.path != stagingFile.path) {
          if (await namedStaging.exists()) await namedStaging.delete();
          await stagingFile.rename(namedStaging.path);
        }
        finalFile = await store.finalizeDownload(
          namedStaging,
          mediaType: isAudio
              ? DownloadMediaType.audio
              : DownloadMediaType.video,
        );
      } else {
        if (!await targetDir.exists()) {
          await targetDir.create(recursive: true);
        }
        final destStaging = File(
          '${targetDir.path}/.vault_restore_${DateTime.now().microsecondsSinceEpoch}_$resolvedFilename',
        );
        destinationStagingFile = destStaging;
        await stagingFile.copy(destStaging.path);
        _ensureEpochAuthorized(epoch);
        if (overwrite) {
          if (await resolvedTarget.exists()) {
            await resolvedTarget.delete();
          }
          await destStaging.rename(resolvedTarget.path);
          finalFile = resolvedTarget;
        } else {
          finalFile = installFileNoClobber(
            sourceFile: destStaging,
            targetDir: targetDir,
            baseFilename: filename,
          );
        }
      }

      try {
        // Publication can race with an app lifecycle lock. Treat authorization
        // revocation exactly like integrity failure and remove any newly
        // published plaintext before propagating the failure.
        _ensureEpochAuthorized(epoch);
        if (!await finalFile.exists() ||
            await finalFile.length() != plaintextLength) {
          throw FileSystemException(
            'Published file could not be verified in library',
            finalFile.path,
          );
        }
        final publishedDigest = await _fileDigest(finalFile);
        _ensureEpochAuthorized(epoch);
        if (publishedDigest != plaintextDigest) {
          throw FileSystemException(
            'Published file integrity verification failed; Vault copy was preserved',
            finalFile.path,
          );
        }
      } catch (_) {
        if (await finalFile.exists()) {
          await finalFile.delete();
        }
        rethrow;
      }
      _ensureEpochAuthorized(epoch);
      await vaultFile.delete();

      return finalFile;
    } finally {
      if (await stagingFile.exists()) {
        await stagingFile.delete();
      }
      final namedStaging = File('${cacheDir.path}/$resolvedFilename');
      if (await namedStaging.exists()) {
        await namedStaging.delete();
      }
      final destStaging = destinationStagingFile;
      if (destStaging != null && await destStaging.exists()) {
        await destStaging.delete();
      }
    }
  }

  /// Decrypt and restore a vault file to a public directory (background isolate).
  static Future<File> restoreFromVault(
    File vaultFile,
    Directory publicDir, {
    bool overwrite = false,
  }) async {
    final epoch = await _requireAuthorization(VaultOperation.restore);
    final key = await _getKey(epoch);
    _ensureEpochAuthorized(epoch);
    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final restoredFile = overwrite
        ? File('${publicDir.path}/$filename')
        : resolveUniqueFile(publicDir, filename);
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
      if (!await tempFile.exists() || await tempFile.length() == 0) {
        throw const FileSystemException('Decrypted file verification failed');
      }
      final plaintextLength = await tempFile.length();
      final plaintextDigest = await _fileDigest(tempFile);
      _ensureEpochAuthorized(epoch);
      await tempFile.copy(stagingFile.path);
      _ensureEpochAuthorized(epoch);

      final File finalRestoredFile;
      if (overwrite) {
        if (restoredFile.existsSync()) restoredFile.deleteSync();
        stagingFile.renameSync(restoredFile.path);
        finalRestoredFile = restoredFile;
      } else {
        finalRestoredFile = installFileNoClobber(
          sourceFile: stagingFile,
          targetDir: publicDir,
          baseFilename: filename,
        );
      }
      try {
        _ensureEpochAuthorized(epoch);
        if (!await finalRestoredFile.exists() ||
            await finalRestoredFile.length() != plaintextLength ||
            await _fileDigest(finalRestoredFile) != plaintextDigest) {
          throw FileSystemException(
            'Restored file integrity verification failed; Vault copy was preserved',
            finalRestoredFile.path,
          );
        }
      } catch (_) {
        if (await finalRestoredFile.exists()) {
          await finalRestoredFile.delete();
        }
        rethrow;
      }
      _ensureEpochAuthorized(epoch);
      vaultFile.deleteSync();
      return finalRestoredFile;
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
    if (!await vaultFile.exists()) return;
    _ensureEpochAuthorized(epoch);

    try {
      await (deleteFileOverride?.call(vaultFile) ?? vaultFile.delete());
    } catch (_) {
      // A delete may have committed before surfacing an I/O error. Treat
      // confirmed absence as success, but never claim success while bytes
      // remain on disk.
      _ensureEpochAuthorized(epoch);
      if (!await vaultFile.exists()) return;
      rethrow;
    }

    _ensureEpochAuthorized(epoch);
    if (await vaultFile.exists()) {
      throw const FileSystemException(
        'Vault file deletion could not be confirmed',
      );
    }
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
      _pinSaltKey,
      'vault_pin_hash',
      'vault_decoy_pin_hash',
    ];
    final previousValues = <String, String?>{};
    final previousEncryptionKey = await _storage.read(key: _keyStorageKey);
    for (final key in credentialKeys) {
      previousValues[key] = await _credentialStorage.read(key);
      _ensureEpochAuthorized(epoch);
    }
    final vaultDir = await _vaultDir();
    _ensureEpochAuthorized(epoch);
    final vaultExists = await vaultDir.exists();
    _ensureEpochAuthorized(epoch);

    try {
      _ensureEpochAuthorized(epoch);
      await _storage.delete(key: _keyStorageKey);
      for (final key in credentialKeys) {
        _ensureEpochAuthorized(epoch);
        await _credentialStorage.delete(key);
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
      await _restoreFileStorageValue(_keyStorageKey, previousEncryptionKey);
      for (final entry in previousValues.entries) {
        await _restoreStorageValue(entry.key, entry.value);
      }
      rethrow;
    }
  }

  static Future<void> _restoreFileStorageValue(
    String key,
    String? value,
  ) async {
    if (value == null) {
      await _storage.delete(key: key);
    } else {
      await _storage.write(key: key, value: value);
    }
  }

  /// Comprehensive cleanup of all temporary plaintext cache and interrupted staging files.
  /// Scans cache for `vault_plain_*`, download directories for `.vault_restore_*`,
  /// and vault directory for `.vault_encrypt_*`.
  static Future<void> cleanupStalePlaintextAndStagingFiles() async {
    // 1. Temporary decrypted playback files in cache
    try {
      final cacheDir = await getTemporaryDirectory();
      if (await cacheDir.exists()) {
        for (final entry in cacheDir.listSync()) {
          if (entry is File) {
            final name = entry.uri.pathSegments.last;
            if (name.startsWith(_vaultPlaintextPrefix) ||
                name.contains('vault_plain_') ||
                name.startsWith('.vault_restore_')) {
              try {
                entry.deleteSync();
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}

    // 2. Plaintext staging files in download directories
    try {
      final dirs = await downloadFileStore.directories();
      for (final dir in dirs) {
        if (await dir.exists()) {
          for (final entry in dir.listSync()) {
            if (entry is File) {
              final name = entry.uri.pathSegments.last;
              if (name.startsWith('.vault_restore_') ||
                  name.contains('vault_restore_') ||
                  name.startsWith(_vaultPlaintextPrefix)) {
                try {
                  entry.deleteSync();
                } catch (_) {}
              }
            }
          }
        }
      }
    } catch (_) {}

    // 3. Interrupted encrypt staging files in vault directory
    try {
      final vaultDir = await _vaultDir();
      if (await vaultDir.exists()) {
        for (final entry in vaultDir.listSync()) {
          if (entry is File) {
            final name = entry.uri.pathSegments.last;
            if (name.startsWith('.vault_encrypt_') ||
                name.contains('vault_encrypt_')) {
              try {
                entry.deleteSync();
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}
  }

  static Future<void> clearTemporaryPlaintextFiles() async {
    await cleanupStalePlaintextAndStagingFiles();
  }
}
