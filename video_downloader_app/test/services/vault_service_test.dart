import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/services/vault_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VaultService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
    });

    test('hasPin returns false initially when no PIN set', () async {
      final hasPin = await VaultService.hasPin();
      expect(hasPin, isFalse);
    });

    test('setPin and verifyPin work correctly', () async {
      await VaultService.setPin('1234');
      final isValid = await VaultService.verifyPin('1234');
      expect(isValid, isTrue);
    });

    test('setDecoyPin and verifyDecoyPin work correctly', () async {
      await VaultService.setDecoyPin('0000');
      final isDecoy = await VaultService.verifyDecoyPin('0000');
      expect(isDecoy, isTrue);
    });
  });
}
