import 'dart:io';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:video_downloader_app/services/vault_service.dart';

// Mock PathProviderPlatform for testing
class MockPathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  @override
  Future<String?> getApplicationDocumentsPath() async {
    return Directory.systemTemp.path;
  }

  @override
  Future<String?> getTemporaryPath() async {
    return Directory.systemTemp.path;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> mockSecureStorage = {};

  setUp(() {
    // Set up mock path provider
    PathProviderPlatform.instance = MockPathProviderPlatform();
    
    // Set up mock secure storage
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      if (methodCall.method == 'write') {
        final key = methodCall.arguments['key'] as String;
        final value = methodCall.arguments['value'] as String;
        mockSecureStorage[key] = value;
        return null;
      } else if (methodCall.method == 'read') {
        final key = methodCall.arguments['key'] as String;
        return mockSecureStorage[key];
      } else if (methodCall.method == 'delete') {
        final key = methodCall.arguments['key'] as String;
        mockSecureStorage.remove(key);
        return null;
      } else if (methodCall.method == 'deleteAll') {
        mockSecureStorage.clear();
        return null;
      } else if (methodCall.method == 'containsKey') {
        final key = methodCall.arguments['key'] as String;
        return mockSecureStorage.containsKey(key);
      }
      return null;
    });

    mockSecureStorage.clear();
    
    final vaultDir = Directory('${Directory.systemTemp.path}/.vault_files');
    if (vaultDir.existsSync()) {
      try {
        vaultDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Vault Encryption Tests', () {
    test('Should encrypt and decrypt file correctly', () async {
      // Create a test file
      final tempDir = Directory.systemTemp;
      final testFile = File('${tempDir.path}/test_video.mp4');
      final testContent = 'This is test video content';
      await testFile.writeAsString(testContent);

      // Encrypt file by moving to vault
      await VaultService.moveToVault(testFile);

      // Verify original file is deleted
      expect(await testFile.exists(), false);

      // Get vault files
      final vaultFiles = await VaultService.getVaultFiles();
      expect(vaultFiles.length, 1);

      // Decrypt file
      final decryptedFile = await VaultService.decryptFile(vaultFiles.first);
      final decryptedContent = await decryptedFile.readAsString();

      // Verify content matches
      expect(decryptedContent, testContent);

      // Cleanup
      await decryptedFile.delete();
      await vaultFiles.first.delete();
    });

    test('Should use different encryption keys per device', () async {
      // Get key 1
      final key1 = await VaultService.getEncryptionKey();
      
      // Clear storage to simulate new device
      await const FlutterSecureStorage().deleteAll();
      
      // Get key 2
      final key2 = await VaultService.getEncryptionKey();

      // Keys should be different
      expect(key1.bytes, isNot(equals(key2.bytes)));
    });

    test('Encrypted file should not be readable without decryption', () async {
      final tempDir = Directory.systemTemp;
      final testFile = File('${tempDir.path}/secret_video.mp4');
      final testContent = 'Secret content';
      await testFile.writeAsString(testContent);

      // Encrypt
      await VaultService.moveToVault(testFile);

      // Try to read encrypted file directly
      final vaultFiles = await VaultService.getVaultFiles();
      final encryptedBytes = await vaultFiles.first.readAsBytes();

      // Encrypted content should not match original
      expect(encryptedBytes, isNot(equals(utf8.encode('Secret content'))));

      // Cleanup
      await vaultFiles.first.delete();
    });

    test('Should handle large files without UI freeze', () async {
      // Create a large test file (10MB)
      final tempDir = Directory.systemTemp;
      final largeFile = File('${tempDir.path}/large_video.mp4');
      final largeContent = List.filled(10 * 1024 * 1024, 65); // 10MB of 'A'
      await largeFile.writeAsBytes(largeContent);

      // Start timer
      final stopwatch = Stopwatch()..start();

      // Encrypt (should run in background isolate)
      await VaultService.moveToVault(largeFile);

      stopwatch.stop();

      // Verify encryption completed
      final vaultFiles = await VaultService.getVaultFiles();
      expect(vaultFiles.length, 1);
      expect(vaultFiles.first.existsSync(), true);

      // Encryption should complete in reasonable time (< 30 seconds for 10MB)
      expect(stopwatch.elapsed.inSeconds, lessThan(30));

      // Cleanup
      await vaultFiles.first.delete();
    }, timeout: const Timeout(Duration(seconds: 60)));
  });

  group('PIN Security Tests', () {
    test('Should hash PIN with SHA-256', () async {
      const testPin = '1234';
      
      await VaultService.setPin(testPin);
      
      // Verify PIN
      final isValid = await VaultService.verifyPin(testPin);
      expect(isValid, true);

      // Wrong PIN should fail
      final isInvalid = await VaultService.verifyPin('4321');
      expect(isInvalid, false);
    });

    test('Should use constant-time comparison for PIN', () async {
      const correctPin = '1234';
      const wrongPin1 = '4321';
      const wrongPin2 = '1111';
      
      await VaultService.setPin(correctPin);

      // Measure time for correct PIN
      final stopwatch1 = Stopwatch()..start();
      await VaultService.verifyPin(correctPin);
      stopwatch1.stop();

      // Measure time for wrong PIN (different first char)
      final stopwatch2 = Stopwatch()..start();
      await VaultService.verifyPin(wrongPin1);
      stopwatch2.stop();

      // Measure time for wrong PIN (same first char)
      final stopwatch3 = Stopwatch()..start();
      await VaultService.verifyPin(wrongPin2);
      stopwatch3.stop();

      // Times should be similar (within 10ms) - constant-time comparison
      // This prevents timing attacks
      final diff1 = (stopwatch1.elapsedMicroseconds - stopwatch2.elapsedMicroseconds).abs();
      final diff2 = (stopwatch2.elapsedMicroseconds - stopwatch3.elapsedMicroseconds).abs();
      
      expect(diff1, lessThan(10000)); // Less than 10ms difference
      expect(diff2, lessThan(10000));
    });

    test('Should support decoy PIN for fake vault', () async {
      const realPin = '1234';
      const decoyPin = '5678';
      
      await VaultService.setPin(realPin);
      await VaultService.setDecoyPin(decoyPin);

      // Real PIN should work
      expect(await VaultService.verifyPin(realPin), true);
      
      // Decoy PIN should also work (but opens fake vault)
      expect(await VaultService.verifyDecoyPin(decoyPin), true);

      // Wrong PIN should fail both
      expect(await VaultService.verifyPin('0000'), false);
      expect(await VaultService.verifyDecoyPin('0000'), false);
    });

    test('PIN should not be stored in plain text', () async {
      const testPin = '1234';
      await VaultService.setPin(testPin);

      // Read directly from secure storage
      const storage = FlutterSecureStorage();
      final storedHash = await storage.read(key: 'vault_pin_hash');

      // Stored value should not be the plain PIN
      expect(storedHash, isNot(equals(testPin)));
      
      // Stored value should be a hash (64 chars for SHA-256)
      expect(storedHash?.length, 64);
    });
  });

  group('Vault Restore Tests', () {
    test('Should restore file from vault to public directory', () async {
      // Create and encrypt file
      final tempDir = Directory.systemTemp;
      final testFile = File('${tempDir.path}/restore_test.mp4');
      const testContent = 'Content to restore';
      await testFile.writeAsString(testContent);

      await VaultService.moveToVault(testFile);

      // Get vault file
      final vaultFiles = await VaultService.getVaultFiles();
      expect(vaultFiles.length, 1);

      // Create public directory
      final publicDir = Directory('${tempDir.path}/public');
      await publicDir.create();

      // Restore file
      await VaultService.restoreFromVault(vaultFiles.first, publicDir);

      // Verify restored file
      final restoredFile = File('${tempDir.path}/public/restore_test.mp4');
      expect(await restoredFile.exists(), true);
      
      final restoredContent = await restoredFile.readAsString();
      expect(restoredContent, testContent);

      // Verify vault file is deleted
      expect(await vaultFiles.first.exists(), false);

      // Cleanup
      await restoredFile.delete();
      await publicDir.delete();
    });
  });
}
