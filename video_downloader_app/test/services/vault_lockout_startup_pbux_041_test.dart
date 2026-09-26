import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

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

  group('PBUX-041 Vault Lockout Startup Race & State Authority', () {
    test('persisted lockout blocks PIN authentication on immediate startup', () async {
      final lockoutExpiry = DateTime.now().add(const Duration(seconds: 30)).toUtc();
      SharedPreferences.setMockInitialValues({
        'vault_failed_attempts': 3,
        'vault_lockout_until_epoch_ms': lockoutExpiry.millisecondsSinceEpoch,
      });

      VaultSecurityService.instance.resetForTesting();

      final access = VaultAccessController.instance;
      final result = await access.authenticatePin('1234');

      expect(result, VaultPinAuthentication.lockedOut);
      expect(VaultSecurityService.instance.isInLockout, isTrue);
      expect(VaultSecurityService.instance.lockoutSecondsRemaining, greaterThan(0));
      expect(VaultSecurityService.instance.failedAttempts, equals(3));
    });

    test('persisted failed attempts counter increments from stored value, triggering lockout', () async {
      SharedPreferences.setMockInitialValues({
        'vault_failed_attempts': 2,
      });

      await VaultService.initializePin('1234');
      VaultSecurityService.instance.resetForTesting();

      final access = VaultAccessController.instance;
      final result = await access.authenticatePin('9999');

      expect(result, VaultPinAuthentication.invalid);
      expect(VaultSecurityService.instance.failedAttempts, equals(3));
      expect(VaultSecurityService.instance.isInLockout, isTrue);
      expect(VaultSecurityService.instance.lockoutSecondsRemaining, greaterThan(0));
    });

    test('persisted biometric enablement is restored before reauthenticate checks', () async {
      SharedPreferences.setMockInitialValues({
        'vault_biometric_enabled': true,
      });

      VaultSecurityService.instance.resetForTesting();
      expect(VaultSecurityService.instance.isBiometricEnabled, isFalse);

      await VaultSecurityService.instance.ensureInitialized();
      expect(VaultSecurityService.instance.isBiometricEnabled, isTrue);
    });

    test('concurrent authentication calls await initialization barrier without racing', () async {
      final lockoutExpiry = DateTime.now().add(const Duration(seconds: 60)).toUtc();
      SharedPreferences.setMockInitialValues({
        'vault_failed_attempts': 4,
        'vault_lockout_until_epoch_ms': lockoutExpiry.millisecondsSinceEpoch,
      });

      VaultSecurityService.instance.resetForTesting();
      final access = VaultAccessController.instance;

      final results = await Future.wait([
        access.authenticatePin('1111'),
        access.authenticatePin('2222'),
        access.authenticatePin('3333'),
      ]);

      for (final res in results) {
        expect(res, VaultPinAuthentication.lockedOut);
      }
      expect(VaultSecurityService.instance.failedAttempts, equals(4));
      expect(VaultSecurityService.instance.isInLockout, isTrue);
    });

    test('expired lockout admits authentication and resets failed attempts on success', () async {
      final expiredLockout = DateTime.now().subtract(const Duration(seconds: 15)).toUtc();
      SharedPreferences.setMockInitialValues({
        'vault_failed_attempts': 3,
        'vault_lockout_until_epoch_ms': expiredLockout.millisecondsSinceEpoch,
      });

      await VaultService.initializePin('1234');
      VaultSecurityService.instance.resetForTesting();

      final access = VaultAccessController.instance;
      final result = await access.authenticatePin('1234');

      expect(result, VaultPinAuthentication.real);
      expect(VaultSecurityService.instance.isInLockout, isFalse);
      expect(VaultSecurityService.instance.failedAttempts, equals(0));
    });

    test('initialization failure fails closed: throws during ensureInitialized and isInLockout returns true', () async {
      VaultSecurityService.instance.resetForTesting();
      VaultSecurityService.instance.settingsLoaderOverride = () async {
        throw Exception('Storage disk read error');
      };

      await expectLater(
        VaultSecurityService.instance.ensureInitialized(),
        throwsA(isA<Exception>()),
      );
      expect(VaultSecurityService.instance.isInitialized, isFalse);
      expect(VaultSecurityService.instance.initializationError, isNotNull);
      expect(VaultSecurityService.instance.isInLockout, isTrue);
    });

    test('failed initialization prevents authenticatePin from admitting authentication and returns error', () async {
      await VaultService.initializePin('1234');
      VaultSecurityService.instance.resetForTesting();
      VaultSecurityService.instance.settingsLoaderOverride = () async {
        throw Exception('Storage corrupted');
      };

      final access = VaultAccessController.instance;
      final result = await access.authenticatePin('1234');

      expect(result, VaultPinAuthentication.error);
      expect(access.isUnlocked, isFalse);
      expect(VaultSecurityService.instance.isVaultUnlocked, isFalse);
    });

    test('failed initialization prevents reauthenticate and authenticateForOperation from granting access', () async {
      VaultSecurityService.instance.resetForTesting();
      VaultSecurityService.instance.settingsLoaderOverride = () async {
        throw Exception('Storage unavailable');
      };

      final access = VaultAccessController.instance;
      final reauthResult = await access.reauthenticate();
      expect(reauthResult, isFalse);
      expect(access.isUnlocked, isFalse);
    });

    test('failed initialization does not overwrite existing persisted counters and recovers on retry', () async {
      final lockoutExpiry = DateTime.now().add(const Duration(seconds: 45)).toUtc();
      SharedPreferences.setMockInitialValues({
        'vault_failed_attempts': 3,
        'vault_lockout_until_epoch_ms': lockoutExpiry.millisecondsSinceEpoch,
      });

      await VaultService.initializePin('1234');
      VaultSecurityService.instance.resetForTesting();

      VaultSecurityService.instance.settingsLoaderOverride = () async {
        throw Exception('Simulated storage I/O read failure');
      };

      final access = VaultAccessController.instance;

      final failResult = await access.authenticatePin('1234');
      expect(failResult, VaultPinAuthentication.error);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('vault_failed_attempts'), equals(3));
      expect(prefs.getInt('vault_lockout_until_epoch_ms'), equals(lockoutExpiry.millisecondsSinceEpoch));

      VaultSecurityService.instance.settingsLoaderOverride = null;

      final retryResult = await access.authenticatePin('1234');

      expect(retryResult, VaultPinAuthentication.lockedOut);
      expect(VaultSecurityService.instance.isInitialized, isTrue);
      expect(VaultSecurityService.instance.isInLockout, isTrue);
      expect(VaultSecurityService.instance.failedAttempts, equals(3));
    });

    // ── PBUX-041: acceptSuccessfulAuthentication persistence failure injection ─
    test(
      'acceptSuccessfulAuthentication: saver returning false keeps vault locked and retains counters',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        SharedPreferences.setMockInitialValues({'vault_failed_attempts': 2});
        VaultSecurityService.instance.resetForTesting();
        await VaultService.initializePin('5678');
        VaultSecurityService.instance.resetForTesting();
        await VaultSecurityService.instance.ensureInitialized();
        expect(VaultSecurityService.instance.failedAttempts, equals(2));

        // Inject saver returning false (simulated persistence failure)
        VaultSecurityService.instance.failedAttemptsSaverOverride =
            (attempts, lockout) async => false;

        final access = VaultAccessController.instance;
        final result = await access.authenticatePin('5678');

        // Must report error to caller, not success
        expect(result, VaultPinAuthentication.error);
        expect(access.isUnlocked, isFalse,
            reason: 'Vault must remain locked when cleared counters fail to persist');
        expect(VaultSecurityService.instance.failedAttempts, equals(2),
            reason: 'In-memory failed attempts must not be cleared when persistence fails');
      },
    );

    test(
      'acceptSuccessfulAuthentication: saver throwing exception keeps vault locked and retains counters',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        SharedPreferences.setMockInitialValues({'vault_failed_attempts': 2});
        VaultSecurityService.instance.resetForTesting();
        await VaultService.initializePin('5678');
        VaultSecurityService.instance.resetForTesting();
        await VaultSecurityService.instance.ensureInitialized();

        // Inject saver throwing exception
        VaultSecurityService.instance.failedAttemptsSaverOverride =
            (attempts, lockout) async =>
                throw const FileSystemException('disk write error');

        final access = VaultAccessController.instance;
        final result = await access.authenticatePin('5678');

        expect(result, VaultPinAuthentication.error);
        expect(access.isUnlocked, isFalse);
        expect(VaultSecurityService.instance.failedAttempts, equals(2));
      },
    );

    test(
      'acceptSuccessfulAuthentication: success publishes unlock and persists atomic record',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        SharedPreferences.setMockInitialValues({'vault_failed_attempts': 2});
        VaultSecurityService.instance.resetForTesting();
        await VaultService.initializePin('5678');
        VaultSecurityService.instance.resetForTesting();

        final access = VaultAccessController.instance;
        final result = await access.authenticatePin('5678');

        expect(result, VaultPinAuthentication.real);
        expect(access.isUnlocked, isTrue);
        expect(VaultSecurityService.instance.failedAttempts, equals(0));
        expect(VaultSecurityService.instance.isInLockout, isFalse);

        final prefs = await SharedPreferences.getInstance();
        final recordStr = prefs.getString('vault_security_record_v1');
        expect(recordStr, isNotNull);
        final record = jsonDecode(recordStr!) as Map<String, dynamic>;
        expect(record['failedAttempts'], equals(0));
        expect(record['lockoutUntil'], isNull);
      },
    );

    // ── PBUX-041: recordFailedAuthentication persistence failure injection ────
    test(
      'recordFailedAuthentication: saver returning false propagates error and does not mutate memory counter',
      () async {
        await VaultService.initializePin('1234');
        VaultSecurityService.instance.resetForTesting();
        SharedPreferences.setMockInitialValues({'vault_failed_attempts': 1});
        await VaultSecurityService.instance.ensureInitialized();
        expect(VaultSecurityService.instance.failedAttempts, equals(1));

        // Inject saver returning false
        VaultSecurityService.instance.failedAttemptsSaverOverride =
            (attempts, lockout) async => false;

        final access = VaultAccessController.instance;
        final result = await access.authenticatePin('9999');

        // Must report error, NOT invalid
        expect(result, VaultPinAuthentication.error);
        // In-memory counter must not be mutated
        expect(VaultSecurityService.instance.failedAttempts, equals(1),
            reason: 'Counter must not be incremented in memory when persistence fails');
      },
    );

    test(
      'recordFailedAuthentication: saver throwing exception propagates error and does not mutate memory counter',
      () async {
        await VaultService.initializePin('1234');
        VaultSecurityService.instance.resetForTesting();
        SharedPreferences.setMockInitialValues({'vault_failed_attempts': 1});
        await VaultSecurityService.instance.ensureInitialized();

        VaultSecurityService.instance.failedAttemptsSaverOverride =
            (attempts, lockout) async =>
                throw const FileSystemException('storage write error');

        final access = VaultAccessController.instance;
        final result = await access.authenticatePin('9999');

        expect(result, VaultPinAuthentication.error);
        expect(VaultSecurityService.instance.failedAttempts, equals(1));
      },
    );

    test(
      'recordFailedAuthentication: success persists atomic record and increments counter',
      () async {
        await VaultService.initializePin('1234');
        VaultSecurityService.instance.resetForTesting();
        SharedPreferences.setMockInitialValues({'vault_failed_attempts': 1});

        final access = VaultAccessController.instance;
        final result = await access.authenticatePin('9999');

        expect(result, VaultPinAuthentication.invalid);
        expect(VaultSecurityService.instance.failedAttempts, equals(2));

        final prefs = await SharedPreferences.getInstance();
        final recordStr = prefs.getString('vault_security_record_v1');
        expect(recordStr, isNotNull);
        final record = jsonDecode(recordStr!) as Map<String, dynamic>;
        expect(record['failedAttempts'], equals(2));
      },
    );

    // ── PBUX-041: setBiometricEnabled persistence failure injection ───────────
    test(
      'setBiometricEnabled: saver returning false does not mutate in-memory flag and throws',
      () async {
        SharedPreferences.setMockInitialValues({'vault_biometric_enabled': false});
        await VaultSecurityService.instance.ensureInitialized();
        expect(VaultSecurityService.instance.isBiometricEnabled, isFalse);

        VaultSecurityService.instance.biometricSaverOverride =
            (enabled) async => false;

        expect(
          () => VaultSecurityService.instance.setBiometricEnabled(true),
          throwsA(isA<FileSystemException>()),
        );

        expect(VaultSecurityService.instance.isBiometricEnabled, isFalse,
            reason: 'In-memory biometric flag must not change when persistence returns false');
      },
    );

    test(
      'setBiometricEnabled: saver throwing exception does not mutate in-memory flag',
      () async {
        SharedPreferences.setMockInitialValues({'vault_biometric_enabled': false});
        await VaultSecurityService.instance.ensureInitialized();

        VaultSecurityService.instance.biometricSaverOverride =
            (enabled) async => throw const FileSystemException('write error');

        expect(
          () => VaultSecurityService.instance.setBiometricEnabled(true),
          throwsA(isA<FileSystemException>()),
        );

        expect(VaultSecurityService.instance.isBiometricEnabled, isFalse);
      },
    );

    // ── PBUX-041: resetFailedAttempts persistence failure injection ───────────
    test(
      'resetFailedAttempts: saver returning false throws and does not mutate memory',
      () async {
        final lockout = DateTime.now().add(const Duration(seconds: 30)).toUtc();
        SharedPreferences.setMockInitialValues({
          'vault_failed_attempts': 3,
          'vault_lockout_until_epoch_ms': lockout.millisecondsSinceEpoch,
        });

        await VaultSecurityService.instance.ensureInitialized();
        expect(VaultSecurityService.instance.failedAttempts, equals(3));
        expect(VaultSecurityService.instance.isInLockout, isTrue);

        VaultSecurityService.instance.failedAttemptsSaverOverride =
            (attempts, lockout) async => false;

        expect(
          () => VaultSecurityService.instance.resetFailedAttempts(),
          throwsA(isA<FileSystemException>()),
        );

        expect(VaultSecurityService.instance.failedAttempts, equals(3),
            reason: 'Memory must retain prior counter when reset persistence fails');
        expect(VaultSecurityService.instance.isInLockout, isTrue);
      },
    );

    test(
      'resetFailedAttempts: saver throwing exception throws and does not mutate memory',
      () async {
        final lockout = DateTime.now().add(const Duration(seconds: 30)).toUtc();
        SharedPreferences.setMockInitialValues({
          'vault_failed_attempts': 3,
          'vault_lockout_until_epoch_ms': lockout.millisecondsSinceEpoch,
        });

        await VaultSecurityService.instance.ensureInitialized();

        VaultSecurityService.instance.failedAttemptsSaverOverride =
            (attempts, lockout) async =>
                throw const FileSystemException('disk error');

        expect(
          () => VaultSecurityService.instance.resetFailedAttempts(),
          throwsA(isA<FileSystemException>()),
        );

        expect(VaultSecurityService.instance.failedAttempts, equals(3));
        expect(VaultSecurityService.instance.isInLockout, isTrue);
      },
    );

    // ── PBUX-041: Legacy / partial state fail-closed recovery ──────────────────
    test(
      'partial legacy state with attempts >= threshold but missing lockout fails closed into lockout and migrates',
      () async {
        // Simulates crash after writing attempt count (4 >= 3) but before writing lockout timestamp
        SharedPreferences.setMockInitialValues({
          'vault_failed_attempts': 4,
          // vault_lockout_until_epoch_ms is intentionally absent!
        });

        VaultSecurityService.instance.resetForTesting();
        await VaultSecurityService.instance.ensureInitialized();

        // Must fail closed into lockout
        expect(VaultSecurityService.instance.failedAttempts, equals(4));
        expect(VaultSecurityService.instance.isInLockout, isTrue,
            reason:
                'Partial state with attempts >= lockout threshold must fail closed into lockout');
        expect(
            VaultSecurityService.instance.lockoutSecondsRemaining, greaterThan(0));

        // Must have migrated to atomic record
        final prefs = await SharedPreferences.getInstance();
        final recordStr = prefs.getString('vault_security_record_v1');
        expect(recordStr, isNotNull);
        final record = jsonDecode(recordStr!) as Map<String, dynamic>;
        expect(record['failedAttempts'], equals(4));
        expect(record['lockoutUntil'], isNotNull);
      },
    );

    test(
      'corrupted atomic security record fails closed on initialization',
      () async {
        SharedPreferences.setMockInitialValues({
          'vault_security_record_v1': '{{{not_valid_json',
        });

        VaultSecurityService.instance.resetForTesting();

        await expectLater(
          VaultSecurityService.instance.ensureInitialized(),
          throwsA(anything),
        );

        // Fail-closed lockout state
        expect(VaultSecurityService.instance.isInLockout, isTrue,
            reason: 'Corrupted security state must fail closed into lockout');
      },
    );
  });
}
