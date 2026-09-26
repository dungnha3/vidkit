import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class _FakeCredentialStorage implements VaultCredentialStorage {
  final values = <String, String>{};
  String? failWriteKey;
  Completer<void>? primaryWrite;
  Completer<void>? writeStarted;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (key == 'vault_pin_hash' && primaryWrite != null) {
      writeStarted!.complete();
      await primaryWrite!.future;
    }
    if (key == failWriteKey) throw StateError('injected write failure');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final access = VaultAccessController.instance;
  final security = VaultSecurityService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    security.resetForTesting();
    access.lock();
    access.clearPendingIntent();
    VaultService.resetCredentialStorageForTesting();
  });

  tearDown(() {
    security.resetForTesting();
    access.lock();
    VaultService.resetCredentialStorageForTesting();
    access.handleLifecycleState(AppLifecycleState.resumed);
  });

  test('setup cannot unlock after background during credential creation', () async {
    final storage = _FakeCredentialStorage()
      ..primaryWrite = Completer<void>()
      ..writeStarted = Completer<void>();
    VaultService.credentialStorageOverride = storage;
    final setup = access.setupVault(primaryPin: '1234');
    await storage.writeStarted!.future;
    access.handleLifecycleState(AppLifecycleState.paused);
    access.handleLifecycleState(AppLifecycleState.resumed);
    storage.primaryWrite!.complete();
    final result = await setup;
    expect(result.status, VaultSetupStatus.configuredNeedsUnlock);
    expect(access.isUnlocked, isFalse);
    expect(await VaultService.verifyPin('1234'), isTrue);
  });

  test('setup returns completed only after real PIN unlocks', () async {
    final storage = _FakeCredentialStorage();
    VaultService.credentialStorageOverride = storage;

    final result = await access.setupVault(
      primaryPin: '1234',
      decoyPin: '0000',
    );

    expect(result.status, VaultSetupStatus.completed);
    expect(access.isUnlocked, isTrue);
    expect(await VaultService.verifyPin('1234'), isTrue);
    expect(await VaultService.verifyDecoyPin('0000'), isTrue);
  });

  test('transaction failure reconciles to notConfigured', () async {
    final storage = _FakeCredentialStorage()..failWriteKey = 'vault_pin_hash';
    VaultService.credentialStorageOverride = storage;

    final result = await access.setupVault(primaryPin: '1234');

    expect(result.status, VaultSetupStatus.notConfigured);
    expect(access.isUnlocked, isFalse);
    expect(await VaultService.hasPin(), isFalse);
  });

  test(
    'unlock persistence failure reports configured recovery state',
    () async {
      final storage = _FakeCredentialStorage();
      VaultService.credentialStorageOverride = storage;
      security.failedAttemptsSaverOverride = (_, __) async => false;

      final result = await access.setupVault(primaryPin: '1234');

      expect(result.status, VaultSetupStatus.configuredNeedsUnlock);
      expect(result.authentication, VaultPinAuthentication.error);
      expect(access.isUnlocked, isFalse);
      expect(await VaultService.hasPin(), isTrue);
    },
  );

  test(
    'biometric outcomes stay typed and do not count as PIN failures',
    () async {
      security.biometricSupportCheckerOverride = () async =>
          BiometricSupport.face;
      security.biometricVerifierOverride = () async =>
          VaultBiometricVerification.cancelled;
      await security.ensureInitialized();
      await security.setBiometricEnabled(true);

      final result = await access.reauthenticateDetailed();

      expect(result, VaultBiometricAuthentication.cancelled);
      expect(access.isUnlocked, isFalse);
      expect(security.failedAttempts, 0);
    },
  );

  test(
    'biometric authentication is single-flight and revocation wins',
    () async {
      final prompt = Completer<VaultBiometricVerification>();
      var calls = 0;
      security.biometricSupportCheckerOverride = () async =>
          BiometricSupport.face;
      security.biometricVerifierOverride = () {
        calls++;
        return prompt.future;
      };
      await security.ensureInitialized();
      await security.setBiometricEnabled(true);

      final first = access.reauthenticateDetailed();
      await Future<void>.value();
      final second = await access.reauthenticateDetailed();
      access.handleLifecycleState(AppLifecycleState.paused);
      prompt.complete(VaultBiometricVerification.authenticated);
      final firstResult = await first;

      expect(second, VaultBiometricAuthentication.busy);
      expect(firstResult, VaultBiometricAuthentication.revoked);
      expect(calls, 1);
      expect(access.isUnlocked, isFalse);
      access.handleLifecycleState(AppLifecycleState.resumed);
    },
  );

  test(
    'biometric outcome mapping remains fail-closed across support and persistence states',
    () async {
      await security.ensureInitialized();
      security.biometricSupportCheckerOverride = () async =>
          BiometricSupport.face;
      security.biometricVerifierOverride = () async =>
          VaultBiometricVerification.authenticated;
      security.failedAttemptsSaverOverride = (_, _) async => true;
      await security.setBiometricEnabled(true);

      expect(
        await access.reauthenticateDetailed(),
        VaultBiometricAuthentication.authenticated,
      );
      expect(access.isUnlocked, isTrue);
      access.lock();

      await security.setBiometricEnabled(false);
      expect(
        await access.reauthenticateDetailed(),
        VaultBiometricAuthentication.disabled,
      );

      await security.setBiometricEnabled(true);
      security.biometricSupportCheckerOverride = () async =>
          BiometricSupport.notSupported;
      security.biometricVerifierOverride = () async =>
          VaultBiometricVerification.unavailable;
      expect(
        await access.reauthenticateDetailed(),
        VaultBiometricAuthentication.unavailable,
      );
      security.biometricSupportCheckerOverride = () async =>
          BiometricSupport.face;
      security.biometricVerifierOverride = () async {
        throw StateError('platform failure');
      };
      expect(
        await access.reauthenticateDetailed(),
        VaultBiometricAuthentication.error,
      );

      security.biometricVerifierOverride = () async =>
          VaultBiometricVerification.authenticated;
      security.failedAttemptsSaverOverride = (_, _) async => false;
      expect(
        await access.reauthenticateDetailed(),
        VaultBiometricAuthentication.error,
      );
      expect(access.isUnlocked, isFalse);
    },
  );
}
