import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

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
    access.clearPendingIntent();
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

  test('change-PIN fresh authentication expires exactly after one minute', () async {
    final base = DateTime(2026, 9, 5, 12);
    VaultAccessController.nowOverride = () => base;
    await VaultService.initializePin('1234');
    expect(
      await access.authenticatePin('1234'),
      VaultPinAuthentication.real,
    );

    expect(
      await access.requireUnlocked(operation: VaultOperation.changePin),
      isTrue,
    );

    VaultAccessController.nowOverride =
        () => base.add(const Duration(minutes: 1));
    expect(
      await access.requireUnlocked(operation: VaultOperation.changePin),
      isTrue,
    );

    VaultAccessController.nowOverride =
        () => base.add(const Duration(minutes: 1, microseconds: 1));
    expect(
      await access.requireUnlocked(operation: VaultOperation.changePin),
      isFalse,
    );

    access.lock();
    VaultAccessController.nowOverride = () => base;
    expect(
      await access.requireUnlocked(operation: VaultOperation.changePin),
      isFalse,
    );
  });

  test('missing primary credential cannot authenticate an empty PIN', () async {
    expect(await access.authenticatePin(''), VaultPinAuthentication.invalid);
    expect(access.isUnlocked, isFalse);
    expect(await access.requireUnlocked(operation: VaultOperation.list), isFalse);
  });

  test('biometric preference writes reject overlap before persistence', () async {
    final started = Completer<void>();
    final persisted = Completer<bool>();
    security.biometricSaverOverride = (_) {
      if (!started.isCompleted) started.complete();
      return persisted.future;
    };
    final first = security.setBiometricEnabled(true);
    await started.future;
    final second = security.setBiometricEnabled(false);
    persisted.complete(true);
    await expectLater(second, throwsStateError);
    await first;
    expect(security.isBiometricEnabled, isTrue);
  });

  test('biometric enrollment succeeds while the setting is disabled', () async {
    await VaultService.initializePin('1234');
    security.biometricSupportCheckerOverride = () async => BiometricSupport.face;
    security.biometricVerifierOverride =
        () async => VaultBiometricVerification.authenticated;

    expect(security.isBiometricEnabled, isFalse);
    final result = await access.authenticateBiometricForEnrollment();

    expect(result, VaultBiometricAuthentication.authenticated);
    expect(access.isUnlocked, isTrue);
    expect(security.isBiometricEnabled, isFalse);
  });

  test('unsupported enrollment stays locked and does not count a PIN failure', () async {
    await VaultService.initializePin('1234');
    security.biometricSupportCheckerOverride =
        () async => BiometricSupport.notSupported;

    final result = await access.authenticateBiometricForEnrollment();

    expect(result, VaultBiometricAuthentication.unavailable);
    expect(access.isUnlocked, isFalse);
    expect(security.failedAttempts, 0);
  });

  test('revocation wins over a late biometric enrollment result', () async {
    await VaultService.initializePin('1234');
    final started = Completer<void>();
    final prompt = Completer<VaultBiometricVerification>();
    security.biometricSupportCheckerOverride = () async => BiometricSupport.face;
    security.biometricVerifierOverride = () {
      if (!started.isCompleted) started.complete();
      return prompt.future;
    };

    final attempt = access.authenticateBiometricForEnrollment();
    await started.future;
    expect(access.isBiometricPromptActive, isTrue);
    access.handleLifecycleState(AppLifecycleState.paused);
    prompt.complete(VaultBiometricVerification.authenticated);

    expect(
      await attempt,
      VaultBiometricAuthentication.revoked,
    );
    expect(access.isUnlocked, isFalse);
  });

  for (final method in ['pin', 'biometric', 'enrollment']) {
    test('$method cannot unlock after revoke during authentication persistence', () async {
      await VaultService.initializePin('1234');
      await security.setBiometricEnabled(true);
      security.biometricSupportCheckerOverride = () async => BiometricSupport.face;
      security.biometricVerifierOverride = () async => VaultBiometricVerification.authenticated;
      final started = Completer<void>();
      final persist = Completer<bool>();
      security.failedAttemptsSaverOverride = (_, __) {
        started.complete();
        return persist.future;
      };
      final Future<Object> attempt = switch (method) {
        'pin' => access.authenticatePin('1234'),
        'biometric' => access.reauthenticateDetailed(),
        _ => access.authenticateBiometricForEnrollment(),
      };
      await started.future;
      access.handleLifecycleState(AppLifecycleState.paused);
      access.handleLifecycleState(AppLifecycleState.resumed);
      persist.complete(true);
      expect(await attempt, method == 'pin'
          ? VaultPinAuthentication.revoked : VaultBiometricAuthentication.revoked);
      expect(access.isUnlocked, isFalse);
      expect(await access.requireUnlocked(operation: VaultOperation.changePin), isFalse);
    });
  }
}
