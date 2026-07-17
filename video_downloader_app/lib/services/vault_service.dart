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

  /// Encrypt a file
  static Future<void> encryptFile(File file) async {
    final iv = encrypt.IV.fromSecureRandom(16);
    final encrypter = encrypt.Encrypter(encrypt.AES(_key));
    final data = await file.readAsBytes();
    final encrypted = encrypter.encryptBytes(data, iv: iv);
    await file.writeAsBytes(iv.bytes + encrypted.bytes as Uint8List);
  }

  /// Decrypt a file
  static Future<File> decryptFile(File file) async {
    final bytes = await file.readAsBytes();
    final iv = encrypt.IV(bytes.sublist(0, 16));
    final encrypter = encrypt.Encrypter(encrypt.AES(_key));
    final decrypted = encrypter.decryptBytes(encrypt.Encrypted(bytes.sublist(16)), iv: iv);
    final out = File('${file.path}.dec');
    await out.writeAsBytes(decrypted);
    return out;
  }
}
