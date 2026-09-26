import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class _FakeCredentialStorage implements VaultCredentialStorage {
  _FakeCredentialStorage([Map<String, String>? initial])
    : values = {...?initial};

  final Map<String, String> values;
  String? failWriteKey;
  bool failNextWrite = false;
  String? failDeleteKey;
  bool failNextDelete = false;
  bool ignoreDeletes = false;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (failNextWrite || failWriteKey == key) {
      failNextWrite = false;
      throw StateError('injected write failure');
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (ignoreDeletes) return;
    if (failNextDelete || failDeleteKey == key) {
      failNextDelete = false;
      throw StateError('injected delete failure');
    }
    values.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    VaultService.resetCredentialStorageForTesting();
  });

  tearDown(VaultService.resetCredentialStorageForTesting);

  test('initializes the selected primary and decoy credentials together', () async {
    final storage = _FakeCredentialStorage();
    VaultService.credentialStorageOverride = storage;

    await VaultService.initializeCredentials(
      primaryPin: '1234',
      decoyPin: '0000',
    );

    expect(await VaultService.verifyPin('1234'), isTrue);
    expect(await VaultService.verifyDecoyPin('0000'), isTrue);
    await expectLater(
      VaultService.initializeCredentials(primaryPin: '5678'),
      throwsA(isA<StateError>()),
    );
    expect(await VaultService.verifyPin('1234'), isTrue);
  });

  test('primary write failure leaves no credential or salt behind', () async {
    final storage = _FakeCredentialStorage();
    storage.failWriteKey = 'vault_pin_hash';
    VaultService.credentialStorageOverride = storage;

    await expectLater(
      VaultService.initializeCredentials(primaryPin: '1234'),
      throwsA(isA<StateError>()),
    );

    expect(storage.values, isEmpty);
    expect(await VaultService.hasPin(), isFalse);
  });

  test('decoy write failure rolls back the complete selected credential set', () async {
    final storage = _FakeCredentialStorage();
    storage.failWriteKey = 'vault_decoy_pin_hash';
    VaultService.credentialStorageOverride = storage;

    await expectLater(
      VaultService.initializeCredentials(
        primaryPin: '1234',
        decoyPin: '0000',
      ),
      throwsA(isA<StateError>()),
    );

    expect(storage.values, isEmpty);
    expect(await VaultService.hasPin(), isFalse);
    expect(await VaultService.verifyDecoyPin('0000'), isFalse);
  });

  test('validation rejects invalid or equal credentials before mutation', () async {
    final storage = _FakeCredentialStorage();
    VaultService.credentialStorageOverride = storage;

    await expectLater(
      VaultService.initializeCredentials(primaryPin: '12'),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      VaultService.initializeCredentials(
        primaryPin: '1234',
        decoyPin: '1234',
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(storage.values, isEmpty);
  });

  test('setup detects silent rollback failure rather than claiming restored snapshot', () async {
    final storage = _FakeCredentialStorage()
      ..failWriteKey = 'vault_decoy_pin_hash'
      ..ignoreDeletes = true;
    VaultService.credentialStorageOverride = storage;
    await expectLater(
      VaultService.initializeCredentials(primaryPin: '1234', decoyPin: '9999'),
      throwsA(isA<StateError>().having((e) => e.message, 'rollback outcome',
          contains('rollback could not be confirmed'))),
    );
    expect(await VaultService.hasPin(), isTrue);
  });
}
