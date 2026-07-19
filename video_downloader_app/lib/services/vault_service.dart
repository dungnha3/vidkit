import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:local_auth/local_auth.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';

class VaultService {
  static final _localAuth = LocalAuthentication();
  static const _storage = FlutterSecureStorage();
  static const _keyStorageKey = 'vault_encryption_key_v2';
  static const _pinSalt = 'VideoDowload_PIN_Salt_v1';

  /// Get or generate per-device encryption key (FIXED: No longer static)
  static Future<encrypt.Key> _getKey() async {
    String? keyString = await _storage.read(key: _keyStorageKey);
    
    if (keyString == null) {
      // Generate new random key on first use
      final key = encrypt.Key.fromSecureRandom(32);
      keyString = base64.encode(key.bytes);
      await _storage.write(key: _keyStorageKey, value: keyString);
      return key;
    }
    
    return encrypt.Key(base64.decode(keyString));
  }

  /// Hash PIN with SHA-256 + salt (FIXED: No longer plaintext)
  static String _hashPin(String pin) {
    final bytes = utf8.encode(pin + _pinSalt);
    return sha256.convert(bytes).toString();
  }

  /// Authenticate via biometrics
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

  /// Verify the real PIN (FIXED: Now uses hash comparison)
  static Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_pin_hash');
    if (stored == null) return pin.isEmpty;
    
    final hashed = _hashPin(pin);
    
    // Constant-time comparison to prevent timing attacks
    if (stored.length != hashed.length) return false;
    
    int result = 0;
    for (int i = 0; i < stored.length; i++) {
      result |= stored.codeUnitAt(i) ^ hashed.codeUnitAt(i);
    }
    return result == 0;
  }

  /// Verify the decoy (fake) PIN (FIXED: Now uses hash)
  static Future<bool> verifyDecoyPin(String pin) async {
    final stored = await _storage.read(key: 'vault_decoy_pin_hash');
    if (stored == null) return false;
    
    final hashed = _hashPin(pin);
    
    // Constant-time comparison
    if (stored.length != hashed.length) return false;
    
    int result = 0;
    for (int i = 0; i < stored.length; i++) {
      result |= stored.codeUnitAt(i) ^ hashed.codeUnitAt(i);
    }
    return result == 0;
  }

  /// Set PIN (FIXED: Stores hash only)
  static Future<void> setPin(String pin) async {
    final hashed = _hashPin(pin);
    await _storage.write(key: 'vault_pin_hash', value: hashed);
  }

  /// Set Decoy PIN (FIXED: Stores hash only)
  static Future<void> setDecoyPin(String pin) async {
    final hashed = _hashPin(pin);
    await _storage.write(key: 'vault_decoy_pin_hash', value: hashed);
  }

  /// Check if a real PIN has been set
  static Future<bool> hasPin() async {
    return await _storage.read(key: 'vault_pin_hash') != null;
  }

  /// Secure Vault Folder
  static Future<Directory> _vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory('\/.vault_files');
    if (!await vault.exists()) {
      await vault.create(recursive: true);
    }
    return vault;
  }

  /// Encrypt and move a public file to the secure vault (FIXED: Uses per-device key)
  static Future<void> moveToVault(File file) async {
    final key = await _getKey(); // Per-device key
    final vaultDir = await _vaultDir();
    final filename = file.uri.pathSegments.last;
    final vaultFile = File('\/\');

    final rafInput = await file.open(mode: FileMode.read);
    final rafOutput = await vaultFile.open(mode: FileMode.write);

    final iv = encrypt.IV.fromSecureRandom(16);
    await rafOutput.writeFrom(iv.bytes);

    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final int chunkLength = 1024 * 1024; // 1MB chunk size
    final fileLength = await file.length();
    int bytesRead = 0;

    while (bytesRead < fileLength) {
      final int remaining = fileLength - bytesRead;
      final int toRead = remaining > chunkLength ? chunkLength : remaining;
      final Uint8List chunkData = await rafInput.read(toRead);
      final encrypted = encrypter.encryptBytes(chunkData, iv: iv);

      final sizeBytes = Uint8List(4);
      ByteData.view(sizeBytes.buffer).setInt32(0, encrypted.bytes.length);
      await rafOutput.writeFrom(sizeBytes);
      await rafOutput.writeFrom(encrypted.bytes);

      bytesRead += toRead;
    }

    await rafInput.close();
    await rafOutput.close();
    await file.delete();
  }

  /// List all encrypted files inside the private vault
  static Future<List<File>> getVaultFiles() async {
    final vaultDir = await _vaultDir();
    if (!await vaultDir.exists()) return [];
    return vaultDir
        .listSync()
        .where((e) => e is File && !e.path.endsWith('.nomedia'))
        .map((e) => File(e.path))
        .toList();
  }

  /// Decrypt a vault file and restore it to the public downloads folder (FIXED: Uses per-device key)
  static Future<void> restoreFromVault(File vaultFile, Directory publicDir) async {
    final filename = vaultFile.uri.pathSegments.last;
    final restoredFile = File('\/\');

    // Decrypt the file
    final tempDecrypted = await decryptFile(vaultFile);

    // Copy to public folder
    await tempDecrypted.copy(restoredFile.path);

    // Clean up
    await tempDecrypted.delete();
    await vaultFile.delete();
  }

  /// Decrypt a file to a temp cache file for playback and return it (FIXED: Uses per-device key)
  static Future<File> getTempDecryptedFile(File vaultFile) async {
    final key = await _getKey(); // Per-device key
    final cacheDir = await getTemporaryDirectory();
    final filename = vaultFile.uri.pathSegments.last;
    final tempFile = File('\/temp_\');

    final rafInput = await vaultFile.open(mode: FileMode.read);
    final rafOutput = await tempFile.open(mode: FileMode.write);

    final fileLength = await vaultFile.length();
    final ivBytes = await rafInput.read(16);
    final iv = encrypt.IV(ivBytes);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));

    int bytesRead = 16;
    while (bytesRead < fileLength) {
      final sizeBytes = await rafInput.read(4);
      final size = ByteData.view(sizeBytes.buffer).getInt32(0);

      final encData = await rafInput.read(size);
      final decrypted = encrypter.decryptBytes(encrypt.Encrypted(encData), iv: iv);
      await rafOutput.writeFrom(decrypted);

      bytesRead += 4 + size;
    }

    await rafInput.close();
    await rafOutput.close();
    return tempFile;
  }

  /// Encrypt a file (Legacy Helper) (FIXED: Uses per-device key)
  static Future<void> encryptFile(File file) async {
    final key = await _getKey(); // Per-device key
    final tempFile = File('\.enc');
    final rafInput = await file.open(mode: FileMode.read);
    final rafOutput = await tempFile.open(mode: FileMode.write);

    final iv = encrypt.IV.fromSecureRandom(16);
    await rafOutput.writeFrom(iv.bytes);

    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final int chunkLength = 1024 * 1024;
    final fileLength = await file.length();
    int bytesRead = 0;

    while (bytesRead < fileLength) {
      final int remaining = fileLength - bytesRead;
      final int toRead = remaining > chunkLength ? chunkLength : remaining;
      final Uint8List chunkData = await rafInput.read(toRead);
      final encrypted = encrypter.encryptBytes(chunkData, iv: iv);

      final sizeBytes = Uint8List(4);
      ByteData.view(sizeBytes.buffer).setInt32(0, encrypted.bytes.length);
      await rafOutput.writeFrom(sizeBytes);
      await rafOutput.writeFrom(encrypted.bytes);

      bytesRead += toRead;
    }

    await rafInput.close();
    await rafOutput.close();
    await file.delete();
    await tempFile.rename(file.path);
  }

  /// Decrypt a file (FIXED: Uses per-device key)
  static Future<File> decryptFile(File file) async {
    final key = await _getKey(); // Per-device key
    final out = File('\.dec');
    final rafInput = await file.open(mode: FileMode.read);
    final rafOutput = await out.open(mode: FileMode.write);

    final fileLength = await file.length();
    final ivBytes = await rafInput.read(16);
    final iv = encrypt.IV(ivBytes);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));

    int bytesRead = 16;
    while (bytesRead < fileLength) {
      final sizeBytes = await rafInput.read(4);
      final size = ByteData.view(sizeBytes.buffer).getInt32(0);

      final encData = await rafInput.read(size);
      final decrypted = encrypter.decryptBytes(encrypt.Encrypted(encData), iv: iv);
      await rafOutput.writeFrom(decrypted);

      bytesRead += 4 + size;
    }

    await rafInput.close();
    await rafOutput.close();
    return out;
  }
}
