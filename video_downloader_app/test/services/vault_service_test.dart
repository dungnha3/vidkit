import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/services/vault_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var epoch = 0;
  var epochAuthorized = false;
  var guardAllows = false;
  var guardedOperations = <VaultOperation>[];

  setUpAll(() {
    VaultService.configureAuthorization(
      guard: ({required operation}) async {
        guardedOperations.add(operation);
        return guardAllows;
      },
      currentEpoch: () => epoch,
      isEpochAuthorized: (candidate) => epochAuthorized && candidate == epoch,
    );
  });

  group('VaultService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      epoch++;
      epochAuthorized = false;
      guardAllows = false;
      guardedOperations = <VaultOperation>[];
    });

    test('hasPin returns false initially when no PIN set', () async {
      final hasPin = await VaultService.hasPin();
      expect(hasPin, isFalse);
    });

    test(
      'initializePin creates the first PIN and rejects replacement',
      () async {
        await VaultService.initializePin('1234');

        expect(await VaultService.verifyPin('1234'), isTrue);
        await expectLater(
          VaultService.initializePin('5678'),
          throwsA(isA<StateError>()),
        );
        expect(await VaultService.verifyPin('1234'), isTrue);
      },
    );

    test(
      'setPin rejects a locked Vault and preserves the current PIN',
      () async {
        await VaultService.initializePin('1234');

        await expectLater(
          VaultService.setPin('5678'),
          throwsA(isA<StateError>()),
        );

        expect(await VaultService.verifyPin('1234'), isTrue);
        expect(await VaultService.verifyPin('5678'), isFalse);
        expect(guardedOperations, isEmpty);
      },
    );

    test('setPin changes the PIN only through the changePin guard', () async {
      await VaultService.initializePin('1234');
      epochAuthorized = true;
      guardAllows = true;

      await VaultService.setPin('5678');

      expect(guardedOperations, [VaultOperation.changePin]);
      expect(await VaultService.verifyPin('1234'), isFalse);
      expect(await VaultService.verifyPin('5678'), isTrue);
    });

    test('setDecoyPin uses the same authorized changePin boundary', () async {
      await VaultService.initializePin('1234');
      epochAuthorized = true;
      guardAllows = true;

      await VaultService.setDecoyPin('0000');

      expect(guardedOperations, [VaultOperation.changePin]);
      expect(await VaultService.verifyDecoyPin('0000'), isTrue);
      expect(await VaultService.verifyPin('1234'), isTrue);
    });
  });
}
