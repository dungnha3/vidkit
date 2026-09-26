import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class _CredentialStorage implements VaultCredentialStorage {
  final values = <String, String>{};
  int failWritesRemaining = 0;
  bool failAllWrites = false;
  bool corruptTargetOnWrite = false;
  bool failAllAfterCorruption = false;
  String? targetKey;

  @override
  Future<String?> read(String key) async {
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failAllWrites || failWritesRemaining > 0) {
      if (failWritesRemaining > 0) failWritesRemaining--;
      throw StateError('injected storage write failure');
    }
    if (corruptTargetOnWrite && key == targetKey) {
      values[key] = 'corrupt';
      corruptTargetOnWrite = false;
      if (failAllAfterCorruption) failAllWrites = true;
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async {
    if (failAllWrites || failWritesRemaining > 0) {
      if (failWritesRemaining > 0) failWritesRemaining--;
      throw StateError('injected storage delete failure');
    }
    values.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final access = VaultAccessController.instance;
  final security = VaultSecurityService.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    security.resetForTesting();
    access.lock();
    VaultService.resetCredentialStorageForTesting();
    VaultAccessController.resetClockForTesting();
    VaultAccessController.resetClockForTesting();
  });

  tearDown(() {
    security.resetForTesting();
    access.lock();
    VaultService.resetCredentialStorageForTesting();
    VaultAccessController.resetClockForTesting();
  });

  Future<_CredentialStorage> prepareStorage() async {
    final storage = _CredentialStorage();
    VaultService.credentialStorageOverride = storage;
    await VaultService.initializePin('1234');
    expect(await access.authenticatePin('1234'), VaultPinAuthentication.real);
    return storage;
  }

  test('primary write failure preserves the old credential', () async {
    final storage = await prepareStorage();
    storage.failWritesRemaining = 1;

    await expectLater(
      VaultService.setPin('5678'),
      throwsA(isA<StateError>()),
    );

    expect(await VaultService.verifyPin('1234'), isTrue);
    expect(await VaultService.verifyPin('5678'), isFalse);
  });

  test('decoy read-back mismatch rolls back without changing primary', () async {
    final storage = await prepareStorage();
    await VaultService.setDecoyPin('9999');
    storage.targetKey = 'vault_decoy_pin_hash';
    storage.corruptTargetOnWrite = true;

    await expectLater(
      VaultService.setDecoyPin('8888'),
      throwsA(isA<StateError>()),
    );

    expect(await VaultService.verifyPin('1234'), isTrue);
    expect(await VaultService.verifyDecoyPin('9999'), isTrue);
    expect(await VaultService.verifyDecoyPin('8888'), isFalse);
  });

  test('rollback failure is surfaced instead of reported as success', () async {
    final storage = await prepareStorage();
    storage.targetKey = 'vault_pin_hash';
    storage.corruptTargetOnWrite = true;
    storage.failAllAfterCorruption = true;

    await expectLater(
      VaultService.setPin('5678'),
      throwsA(isA<StateError>()),
    );
  });

  test('concurrent primary and decoy replacement cannot create equal credentials', () async {
    await prepareStorage();
    final results = await Future.wait([
      VaultService.setPin('5678').then((_) => true, onError: (_) => false),
      VaultService.setDecoyPin('5678').then((_) => true, onError: (_) => false),
    ]);
    expect(results.where((succeeded) => succeeded), hasLength(1));
    expect(await VaultService.verifyPin('5678') &&
        await VaultService.verifyDecoyPin('5678'), isFalse);
  });
}
