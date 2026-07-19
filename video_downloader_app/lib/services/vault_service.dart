import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';

// FIXED: Isolate Payloads for background encryption/decryption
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

/// FIXED: Top-level function to run encryption in a separate isolate.
Future<void> _encryptFileIsolate(_EncryptPayload payload) async {
  final inputFile = File(payload.inputPath);
  final outputFile = File(payload.outputPath);
  final key = encrypt.Key(Uint8List.fromList(payload.keyBytes));

  final inputStream = await inputFile.open(mode: FileMode.read);
  final outputStream = await outputFile.open(mode: FileMode.write);

  final iv = encrypt.IV.fromSecureRandom(16);
  await outputStream.writeFrom(iv.bytes);

  final encrypter = encrypt.Encrypter(encrypt.AES(key));
  const int chunkLength = 1024 * 1024; // 1MB chunk size
  final fileLength = await inputFile.length();
  int bytesRead = 0;

  while (bytesRead < fileLength) {
    final int remaining = fileLength - bytesRead;
    final int toRead = remaining > chunkLength ? chunkLength : remaining;
    final Uint8List chunkData = await inputStream.read(toRead);
    final encrypted = encrypter.encryptBytes(chunkData, iv: iv);

    final sizeBytes = Uint8List(4);
    ByteData.view(sizeBytes.buffer).setInt32(0, encrypted.bytes.length);
    await outputStream.writeFrom(sizeBytes);
    await outputStream.writeFrom(encrypted.bytes);

    bytesRead += toRead;
  }

  await inputStream.close();
  await outputStream.close();
}

/// FIXED: Top-level function to run decryption in a separate isolate.
Future<void> _decryptFileIsolate(_DecryptPayload payload) async {
  final inputFile = File(payload.inputPath);
  final outputFile = File(payload.outputPath);
  final key = encrypt.Key(Uint8List.fromList(payload.keyBytes));

  final inputStream = await inputFile.open(mode: FileMode.read);
  final outputStream = await outputFile.open(mode: FileMode.write);

  final fileLength = await inputFile.length();
  final ivBytes = await inputStream.read(16);
  final iv = encrypt.IV(ivBytes);
  final encrypter = encrypt.Encrypter(encrypt.AES(key));

  int bytesRead = 16;
  while (bytesRead < fileLength) {
    final sizeBytes = await inputStream.read(4);
    final size = ByteData.view(sizeBytes.buffer).getInt32(0);
    final encData = await inputStream.read(size);
    final decrypted = encrypter.decryptBytes(encrypt.Encrypted(encData), iv: iv);
    await outputStream.writeFrom(decrypted);
    bytesRead += 4 + size;
  }

  await inputStream.close();
  await outputStream.close();
}

class VaultService {
  static final _localAuth = LocalAuthentication();
  static const _storage = FlutterSecureStorage();
  static const _keyStorageKey = 'vault_encryption_key_v2';
  static const _pinSalt = 'VideoDowload_PIN_Salt_v1';

  /// FIXED: Get or create encryption key from secure storage
  static Future<encrypt.Key> _getKey() async {
    try {
      String? keyString = await _storage.read(key: _keyStorageKey);
      if (keyString == null) {
        final key = encrypt.Key.fromSecureRandom(32);
        keyString = base64.encode(key.bytes);
        await _storage.write(key: _keyStorageKey, value: keyString);
        return key;
      }
      return encrypt.Key(base64.decode(keyString));
    } on PlatformException catch (_) {
      throw Exception('Failed to access secure storage');
    }
  }

  /// Exposed for testing purposes
  static Future<encrypt.Key> getEncryptionKey() => _getKey();

  /// Hash PIN with salt using SHA-256
  static String _hashPin(String pin) {
    final bytes = utf8.encode(pin + _pinSalt);
    return sha256.convert(bytes).toString();
  }

  /// Authenticate using biometrics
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

  /// FIXED: Constant-time PIN comparison to prevent timing attacks
  static Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_pin_hash');
    if (stored == null) return pin.isEmpty;
    return _constantTimeCompare(_hashPin(pin), stored);
  }

  /// FIXED: Constant-time Decoy PIN comparison
  static Future<bool> verifyDecoyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_decoy_pin_hash');
    if (stored == null) return false;
    return _constantTimeCompare(_hashPin(pin), stored);
  }

  /// FIXED: Constant-time string comparison helper
  static bool _constantTimeCompare(String a, String b) {
    if (a.length != b.length) return false;
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  /// Set main vault PIN
  static Future<void> setPin(String pin) async {
    final hashed = _hashPin(pin);
    await _storage.write(key: 'vault_pin_hash', value: hashed);
  }

  /// Set decoy vault PIN
  static Future<void> setDecoyPin(String pin) async {
    final hashed = _hashPin(pin);
    await _storage.write(key: 'vault_decoy_pin_hash', value: hashed);
  }

  /// Check if vault has a PIN set
  static Future<bool> hasPin() async {
    return await _storage.read(key: 'vault_pin_hash') != null;
  }

  /// Get vault directory
  static Future<Directory> _vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory('${dir.path}/.vault_files');
    if (!await vault.exists()) {
      await vault.create(recursive: true);
    }
    return vault;
  }

  /// FIXED: Move file to vault with background encryption (no UI freeze)
  static Future<void> moveToVault(File file) async {
    final key = await _getKey();
    final vaultDir = await _vaultDir();
    final filename = file.uri.pathSegments.last;
    final vaultFile = File('${vaultDir.path}/$filename');

    // Run heavy encryption in background isolate
    await compute(_encryptFileIsolate, _EncryptPayload(
      inputPath: file.path,
      outputPath: vaultFile.path,
      keyBytes: key.bytes,
    ));

    await file.delete();
  }

  /// Get all files in vault
  static Future<List<File>> getVaultFiles() async {
    final vaultDir = await _vaultDir();
    if (!await vaultDir.exists()) return [];
    return vaultDir
        .listSync()
        .where((e) => e is File && !e.path.endsWith('.nomedia'))
        .map((e) => File(e.path))
        .toList();
  }

  /// FIXED: Restore file from vault with background decryption
  static Future<void> restoreFromVault(File vaultFile, Directory publicDir) async {
    final key = await _getKey();
    final filename = vaultFile.uri.pathSegments.last;
    final restoredFile = File('${publicDir.path}/$filename');
    
    // Decrypt in background isolate
    final cacheDir = await getTemporaryDirectory();
    final tempFile = File('${cacheDir.path}/temp_$filename');
    
    await compute(_decryptFileIsolate, _DecryptPayload(
      inputPath: vaultFile.path,
      outputPath: tempFile.path,
      keyBytes: key.bytes,
    ));
    
    await tempFile.copy(restoredFile.path);
    await tempFile.delete();
    await vaultFile.delete();
  }

  /// FIXED: Get temporary decrypted file with background decryption
  static Future<File> getTempDecryptedFile(File vaultFile) async {
    final key = await _getKey();
    final cacheDir = await getTemporaryDirectory();
    final filename = vaultFile.uri.pathSegments.last;
    final tempFile = File('${cacheDir.path}/temp_$filename');

    // Decrypt in background isolate
    await compute(_decryptFileIsolate, _DecryptPayload(
      inputPath: vaultFile.path,
      outputPath: tempFile.path,
      keyBytes: key.bytes,
    ));

    return tempFile;
  }
  
  /// FIXED: Decrypt file with background processing
  static Future<File> decryptFile(File file) async {
    final key = await _getKey();
    final cacheDir = await getTemporaryDirectory();
    final filename = file.uri.pathSegments.last;
    final out = File('${cacheDir.path}/dec_$filename');

    // Decrypt in background isolate
    await compute(_decryptFileIsolate, _DecryptPayload(
      inputPath: file.path,
      outputPath: out.path,
      keyBytes: key.bytes,
    ));

    return out;
  }

}
