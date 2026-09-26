import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_settings_screen.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

import '../../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final access = VaultAccessController.instance;
  final security = VaultSecurityService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    security.resetForTesting();
    access.lock();
    access.handleLifecycleState(AppLifecycleState.resumed);
    VaultService.resetCredentialStorageForTesting();
    VaultAccessController.resetClockForTesting();
  });

  tearDown(() {
    security.resetForTesting();
    access.lock();
    access.handleLifecycleState(AppLifecycleState.resumed);
    VaultService.resetCredentialStorageForTesting();
    VaultAccessController.resetClockForTesting();
  });

  Future<void> authorizeSettings() async {
    await VaultService.initializePin('1234');
    expect(await access.authenticatePin('1234'), VaultPinAuthentication.real);
  }

  testWidgets('disposing Settings revokes a pending real PIN authentication', (tester) async {
    await VaultService.initializePin('1234');
    final saving = Completer<void>();
    final persisted = Completer<bool>();
    security.failedAttemptsSaverOverride = (_, __) {
      saving.complete();
      return persisted.future;
    };
    await tester.pumpApp(VaultSettingsScreen(
      checkBiometricSupportOverride: () async => BiometricSupport.notSupported,
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '1234');
    await tester.tap(find.text('Unlock'));
    await tester.runAsync(() => saving.future);
    await tester.pumpWidget(const SizedBox());
    persisted.complete(true);
    await tester.pumpAndSettle();
    expect(access.isUnlocked, isFalse);
  });

  testWidgets('fresh authentication is reused for an immediate PIN change', (
    tester,
  ) async {
    await authorizeSettings();
    var biometricCalls = 0;
    var fallbackPinCalls = 0;

    await tester.pumpApp(
      VaultSettingsScreen(
        checkBiometricSupportOverride: () async => BiometricSupport.face,
        authenticateBiometricOverride: () async {
          biometricCalls++;
          return VaultBiometricAuthentication.error;
        },
        authenticatePinOverride: (pin, {allowDuringLockout = false}) async {
          fallbackPinCalls++;
          return VaultPinAuthentication.real;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change primary PIN').first);
    await tester.pump();

    expect(find.text('New PIN (4 digits)'), findsOneWidget);
    expect(biometricCalls, 0);
    expect(fallbackPinCalls, 0);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
  });

  testWidgets('retained Settings gate keeps typed PIN failures locked', (
    tester,
  ) async {
    await VaultService.initializePin('1234');
    var calls = 0;
    await tester.pumpApp(
      VaultSettingsScreen(
        checkBiometricSupportOverride: () async => BiometricSupport.notSupported,
        authenticatePinOverride: (pin, {allowDuringLockout = false}) async {
          calls++;
          return VaultPinAuthentication.decoy;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '0000');
    await tester.tap(find.text('Unlock'));
    await tester.pump();

    expect(calls, 1);
    expect(find.byKey(const ValueKey('vault-settings-locked-gate')), findsOneWidget);
    expect(find.textContaining('Incorrect PIN.'), findsOneWidget);
    expect(find.text('Unlock'), findsOneWidget);
  });

  testWidgets('credential update stays pending, then retains a retryable error', (
    tester,
  ) async {
    await authorizeSettings();
    var attempts = 0;
    var write = Completer<void>();
    await tester.pumpApp(
      VaultSettingsScreen(
        checkBiometricSupportOverride: () async => BiometricSupport.notSupported,
        setPrimaryPinOverride: (_) {
          attempts++;
          return write.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change primary PIN').first);
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '5678');
    await tester.tap(find.text('Save'));
    await tester.pump();
    // While the write is pending the action is disabled; a second tap must not
    // start another persistence attempt.
    await tester.tap(find.byType(FilledButton));
    expect(attempts, 1);

    write.completeError(StateError('injected persistence failure'));
    await tester.pump();
    expect(find.textContaining('previous PIN remains active'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    write = Completer<void>();
    await tester.tap(find.text('Save'));
    expect(attempts, 2);
    write.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('PIN updated.'), findsOneWidget);
  });

  testWidgets('biometric enable requires support/auth and persists only after success', (
    tester,
  ) async {
    await authorizeSettings();
    var enrollment = VaultBiometricAuthentication.cancelled;
    var enableCalls = 0;
    await tester.pumpApp(
      VaultSettingsScreen(
        checkBiometricSupportOverride: () async => BiometricSupport.face,
        authenticateBiometricForEnrollmentOverride: () async => enrollment,
        setBiometricEnabledOverride: (enabled) async {
          enableCalls++;
          await security.setBiometricEnabled(enabled);
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(enableCalls, 0);
    expect(find.textContaining('setup was cancelled'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);

    enrollment = VaultBiometricAuthentication.authenticated;
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(enableCalls, 1);
    expect(security.isBiometricEnabled, isTrue);
  });

  testWidgets('revocation during biometric preference save restores disabled state', (tester) async {
    await authorizeSettings();
    final saving = Completer<void>();
    final persisted = Completer<bool>();
    var durable = false;
    security.biometricSaverOverride = (enabled) async {
      if (enabled) {
        saving.complete();
        await persisted.future;
      }
      durable = enabled;
      return true;
    };
    await tester.pumpApp(VaultSettingsScreen(
      checkBiometricSupportOverride: () async => BiometricSupport.face,
      authenticateBiometricForEnrollmentOverride: () async => VaultBiometricAuthentication.authenticated,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.runAsync(() => saving.future);
    access.lock();
    persisted.complete(true);
    await tester.pumpAndSettle();
    expect(durable, isFalse);
    expect(security.isBiometricEnabled, isFalse);
    expect(access.isUnlocked, isFalse);
  });

  testWidgets('disposing Settings prevents a pending credential write from committing', (tester) async {
    await authorizeSettings();
    final resume = Completer<void>();
    final finished = Completer<void>();
    var attempted = false;
    await tester.pumpApp(VaultSettingsScreen(
      checkBiometricSupportOverride: () async => BiometricSupport.notSupported,
      setPrimaryPinOverride: (pin) async {
        attempted = true;
        await resume.future;
        try {
          await VaultService.setPin(pin);
        } finally {
          finished.complete();
        }
      },
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change primary PIN').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '5678');
    await tester.tap(find.text('Save').last);
    await tester.pump();
    expect(attempted, isTrue);
    await tester.pumpWidget(const SizedBox());
    resume.complete();
    await tester.runAsync(() => finished.future);
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => VaultService.verifyPin('1234')), isTrue);
    expect(access.isUnlocked, isFalse);
  });
}
