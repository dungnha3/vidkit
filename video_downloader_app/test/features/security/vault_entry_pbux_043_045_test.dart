import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

import '../../helpers/pump_app.dart';

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final security = VaultSecurityService.instance;
  final access = VaultAccessController.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    security.resetForTesting();
    access.lock();
    access.clearPendingIntent();
  });

  tearDown(() {
    security.resetForTesting();
    access.lock();
    access.clearPendingIntent();
  });

  testWidgets(
    'setup remains open and single-flight until the whole operation completes',
    (tester) async {
      final setup = Completer<VaultSetupResult>();
      var setupCalls = 0;
      var opened = 0;

      await tester.pumpApp(
        FilesScreen(
          loadDirectories: () async => <Directory>[],
          thumbnailPathFor: (_) async => null,
          hasVaultPin: () async => false,
          setupVault: ({required primaryPin, decoyPin}) {
            setupCalls++;
            return setup.future;
          },
          openVault: () async => opened++,
        ),
        overrides: [
          subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
        ],
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('library-shortcut-vault')));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, '1234');

      await tester.tap(find.text('Create PIN'));
      await tester.pump();
      expect(setupCalls, 1);
      expect(find.text('Create PIN'), findsOneWidget);
      await tester.tap(find.text('Create PIN'));
      expect(setupCalls, 1);

      setup.complete(
        const VaultSetupResult(status: VaultSetupStatus.completed),
      );
      await tester.pump();
      expect(opened, 1);
    },
  );

  testWidgets(
    'configured biometric entry keeps PIN fallback after cancellation',
    (tester) async {
      await security.ensureInitialized();
      await security.setBiometricEnabled(true);
      security.biometricSupportCheckerOverride = () async =>
          BiometricSupport.face;
      var biometricCalls = 0;
      await tester.pumpApp(
        FilesScreen(
          loadDirectories: () async => <Directory>[],
          thumbnailPathFor: (_) async => null,
          hasVaultPin: () async => true,
          checkVaultBiometricSupport: () async => BiometricSupport.face,
          authenticateVaultBiometric: () async {
            biometricCalls++;
            return VaultBiometricAuthentication.cancelled;
          },
        ),
        overrides: [
          subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
        ],
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('library-shortcut-vault')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('files-vault-biometric')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('files-vault-biometric')));
      await tester.pump();

      expect(biometricCalls, 1);
      expect(
        find.byKey(const ValueKey('files-vault-biometric')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Biometric unlock was cancelled. Enter your PIN to continue.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'retained gate routes decoy PIN to Fake Vault without unlocking',
    (tester) async {
      await tester.pumpApp(
        VaultScreen(
          loadVaultFilesOverride: () async => <File>[],
          authenticatePinOverride: (_) async => VaultPinAuthentication.decoy,
        ),
      );

      await _enterVaultPin(tester, '1234');
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('vault-locked-gate')), findsNothing);
      expect(find.text('My videos'), findsOneWidget);
      expect(access.isUnlocked, isFalse);
    },
  );

  testWidgets('retained gate reports lockout and invalid PIN outcomes', (
    tester,
  ) async {
    await tester.pumpApp(
      VaultScreen(
        loadVaultFilesOverride: () async => <File>[],
        authenticatePinOverride: (_) async => VaultPinAuthentication.lockedOut,
      ),
    );

    await _enterVaultPin(tester, '1234');
    await tester.pump();
    expect(find.textContaining('Try again in'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpApp(
      VaultScreen(
        loadVaultFilesOverride: () async => <File>[],
        authenticatePinOverride: (_) async => VaultPinAuthentication.invalid,
      ),
    );
    await _enterVaultPin(tester, '1234');
    await tester.pump();
    expect(find.textContaining('Incorrect PIN.'), findsOneWidget);
  });

  testWidgets(
    'retained gate clears pending PIN authentication and rejects re-entry',
    (tester) async {
      final authentication = Completer<VaultPinAuthentication>();
      var calls = 0;
      await tester.pumpApp(
        VaultScreen(
          loadVaultFilesOverride: () async => <File>[],
          authenticatePinOverride: (_) {
            calls++;
            return authentication.future;
          },
        ),
      );

      await _enterVaultPin(tester, '1234', settle: false);
      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // The direct authentication callback remains single-flight while pending.
      await tester.pump();
      expect(calls, 1);

      authentication.complete(VaultPinAuthentication.error);
      await tester.pump();
      expect(find.byKey(const ValueKey('vault-locked-gate')), findsOneWidget);
      expect(
        find.text(
          'Vault security is temporarily unavailable. Please try again.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'retained gate shows and cancels emergency wipe without mutation',
    (tester) async {
      final security = VaultSecurityService.instance;
      await security.ensureInitialized();
      security.failedAttemptsSaverOverride = (_, _) async => true;
      for (var i = 0; i < VaultSecurityService.maxFailedAttempts; i++) {
        await security.recordFailedAuthentication();
      }

      await tester.pumpApp(
        VaultScreen(
          loadVaultFilesOverride: () async => <File>[],
          authenticatePinOverride: (_) async => VaultPinAuthentication.invalid,
        ),
      );
      await _enterVaultPin(tester, '1234');
      await tester.pump();
      expect(find.text('Secure vault locked'), findsOneWidget);
      expect(security.failedAttempts, VaultSecurityService.maxFailedAttempts);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(find.byKey(const ValueKey('vault-locked-gate')), findsOneWidget);
      expect(security.failedAttempts, VaultSecurityService.maxFailedAttempts);
    },
  );

  testWidgets('Back during biometric prompt revokes a late success', (
    tester,
  ) async {
    final prompt = Completer<VaultBiometricVerification>();
    await security.ensureInitialized();
    await security.setBiometricEnabled(true);
    security.biometricSupportCheckerOverride = () async =>
        BiometricSupport.face;
    security.biometricVerifierOverride = () => prompt.future;

    await tester.pumpApp(
      VaultScreen(loadVaultFilesOverride: () async => <File>[]),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('vault-key-biometric')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('vault-key-biometric')));
    await tester.pump();
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();

    prompt.complete(VaultBiometricVerification.authenticated);
    await tester.pump();
    expect(access.isUnlocked, isFalse);
  });
}

Future<void> _enterVaultPin(
  WidgetTester tester,
  String pin, {
  bool settle = true,
}) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.byKey(ValueKey('vault-key-$digit')));
    await tester.pump();
  }
  if (settle) await tester.pumpAndSettle();
}
