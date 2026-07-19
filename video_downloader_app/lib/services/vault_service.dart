import 'dart:io';
import 'dart:typed_data';
import 'package:local_auth/local_auth.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path_provider/path_provider.dart';

class VaultService {
  static final _localAuth = LocalAuthentication();
  static final _key = encrypt.Key.fromLength(32);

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

  /// Verify the real PIN
  static Future<bool> verifyPin(String pin) async {
    final file = await _pinFile();
    if (!await file.exists()) return pin.isEmpty;
    return await file.readAsString() == pin;
  }

  /// Verify the decoy (fake) PIN
  static Future<bool> verifyDecoyPin(String pin) async {
    final file = await _decoyPinFile();
    if (!await file.exists()) return false;
    return await file.readAsString() == pin;
  }

  static Future<void> setPin(String pin) async {
    final file = await _pinFile();
    await file.writeAsString(pin);
  }

  static Future<void> setDecoyPin(String pin) async {
    final file = await _decoyPinFile();
    await file.writeAsString(pin);
  }

  /// Check if a real PIN has been set
  static Future<bool> hasPin() async {
    final file = await _pinFile();
    return await file.exists();
  }

  static Future<File> _pinFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/.vault_pin');
  }

  static Future<File> _decoyPinFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/.vault_decoy_pin');
  }

  /// Secure Vault Folder
  static Future<Directory> _vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory('${dir.path}/.vault_files');
    if (!await vault.exists()) {
      await vault.create(recursive: true);
    }
    return vault;
  }

  /// Encrypt and move a public file to the secure vault
  static Future<void> moveToVault(File file) async {
    final vaultDir = await _vaultDir();
    final filename = file.uri.pathSegments.last;
    final vaultFile = File('${vaultDir.path}/$filename');

    final rafInput = await file.open(mode: FileMode.read);
    final rafOutput = await vaultFile.open(mode: FileMode.write);

    final iv = encrypt.IV.fromSecureRandom(16);
    await rafOutput.writeFrom(iv.bytes);

    final encrypter = encrypt.Encrypter(encrypt.AES(_key));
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

  /// Decrypt a vault file and restore it to the public downloads folder
  static Future<void> restoreFromVault(File vaultFile, Directory publicDir) async {
    final filename = vaultFile.uri.pathSegments.last;
    final restoredFile = File('${publicDir.path}/$filename');

    // Decrypt the file
    final tempDecrypted = await decryptFile(vaultFile);

    // Copy to public folder
    await tempDecrypted.copy(restoredFile.path);

    // Clean up
    await tempDecrypted.delete();
    await vaultFile.delete();
  }

  /// Decrypt a file to a temp cache file for playback and return it
  static Future<File> getTempDecryptedFile(File vaultFile) async {
    final cacheDir = await getTemporaryDirectory();
    final filename = vaultFile.uri.pathSegments.last;
    final tempFile = File('${cacheDir.path}/temp_$filename');

    final rafInput = await vaultFile.open(mode: FileMode.read);
    final rafOutput = await tempFile.open(mode: FileMode.write);

    final fileLength = await vaultFile.length();
    final ivBytes = await rafInput.read(16);
    final iv = encrypt.IV(ivBytes);
    final encrypter = encrypt.Encrypter(encrypt.AES(_key));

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

  /// Encrypt a file (Legacy Helper)
  static Future<void> encryptFile(File file) async {
    final tempFile = File('${file.path}.enc');
    final rafInput = await file.open(mode: FileMode.read);
    final rafOutput = await tempFile.open(mode: FileMode.write);

    final iv = encrypt.IV.fromSecureRandom(16);
    await rafOutput.writeFrom(iv.bytes);

    final encrypter = encrypt.Encrypter(encrypt.AES(_key));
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

  /// Decrypt a file
  static Future<File> decryptFile(File file) async {
    final out = File('${file.path}.dec');
    final rafInput = await file.open(mode: FileMode.read);
    final rafOutput = await out.open(mode: FileMode.write);

    final fileLength = await file.length();
    final ivBytes = await rafInput.read(16);
    final iv = encrypt.IV(ivBytes);
    final encrypter = encrypt.Encrypter(encrypt.AES(_key));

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
