import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_settings_screen.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    VaultAccessController.instance.lock();
    VaultSecurityService.instance.resetForTesting();
  });

  tearDown(() {
    VaultAccessController.instance.lock();
    VaultSecurityService.instance.resetForTesting();
  });

  group('PBUX-047 Vault PIN Validation & Cross-Credential Separation', () {
    test('initializePin rejects non-digit and wrong-length input', () async {
      await expectLater(
        VaultService.initializePin('abcd'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        VaultService.initializePin('123'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        VaultService.initializePin('12345'),
        throwsA(isA<ArgumentError>()),
      );

      // Valid 4 digits accepted
      await VaultService.initializePin('1234');
      expect(await VaultService.verifyPin('1234'), isTrue);
    });

    test('setPin and setDecoyPin reject non-4-digit input', () async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      await expectLater(
        VaultService.setPin('abcd'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        VaultService.setPin('12'),
        throwsA(isA<ArgumentError>()),
      );

      await expectLater(
        VaultService.setDecoyPin('wxyz'),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        VaultService.setDecoyPin('99999'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('setDecoyPin rejects matching primary PIN and vice versa', () async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      // Reject decoy matching primary
      await expectLater(
        VaultService.setDecoyPin('1234'),
        throwsA(isA<ArgumentError>()),
      );

      // Set valid distinct decoy PIN
      await VaultService.setDecoyPin('9999');
      expect(await VaultService.verifyDecoyPin('9999'), isTrue);

      // Reject primary matching existing decoy
      await expectLater(
        VaultService.setPin('9999'),
        throwsA(isA<ArgumentError>()),
      );

      // Original credentials preserved
      expect(await VaultService.verifyPin('1234'), isTrue);
      expect(await VaultService.verifyDecoyPin('9999'), isTrue);
    });

    testWidgets('VaultSettingsScreen rejects identical decoy PIN in dialog', (tester) async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      await tester.pumpApp(
        const VaultSettingsScreen(),
        locale: const Locale('en'),
      );
      await tester.pumpAndSettle();

      // Tap "Set up decoy PIN" tile
      await tester.tap(find.text('Set up decoy PIN'));
      await tester.pumpAndSettle();

      // The recent authentication used to enter Settings satisfies the
      // one-minute fresh-authentication window, so the change form opens
      // directly.
      expect(find.text('Set up decoy PIN'), findsWidgets);

      // Enter matching primary PIN: '1234'
      await tester.enterText(find.byType(TextField), '1234');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Error message shown and dialog stays open
      expect(
        find.text('The decoy PIN must differ from the primary PIN.'),
        findsOneWidget,
      );
      expect(find.text('Save'), findsOneWidget);

      // Decoy PIN is not saved
      expect(await VaultService.verifyDecoyPin('1234'), isFalse);
    });
  });
}
