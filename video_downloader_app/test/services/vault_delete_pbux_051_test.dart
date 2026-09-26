import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/vault_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var epoch = 0;
  var epochAuthorized = false;
  var guardAllows = false;

  setUpAll(() {
    VaultService.configureAuthorization(
      guard: ({required operation}) async => guardAllows,
      currentEpoch: () => epoch,
      isEpochAuthorized: (candidate) =>
          epochAuthorized && candidate == epoch,
    );
  });

  late Directory tempDir;

  setUp(() async {
    epoch++;
    epochAuthorized = true;
    guardAllows = true;
    VaultService.resetDeleteFileOverrideForTesting();
    tempDir = await Directory.systemTemp.createTemp('vault-delete-pbux-051-');
  });

  tearDown(() async {
    VaultService.resetDeleteFileOverrideForTesting();
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('deletes an existing encrypted file and confirms absence', () async {
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('encrypted-bytes');

    await VaultService.deleteFromVault(file);

    expect(await file.exists(), isFalse);
  });

  test('already-missing target is idempotent success', () async {
    final file = File('${tempDir.path}/missing.mp4.enc');
    var deleteCalls = 0;
    VaultService.deleteFileOverride = (_) async => deleteCalls++;

    await VaultService.deleteFromVault(file);

    expect(deleteCalls, 0);
    expect(await file.exists(), isFalse);
  });

  test('authorization denial leaves encrypted bytes unchanged', () async {
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('must-remain');
    guardAllows = false;

    await expectLater(
      VaultService.deleteFromVault(file),
      throwsA(isA<StateError>()),
    );

    expect(await file.readAsString(), 'must-remain');
  });

  test('successful delete callback that leaves bytes throws and preserves file',
      () async {
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('still-protected');
    VaultService.deleteFileOverride = (_) async {};

    await expectLater(
      VaultService.deleteFromVault(file),
      throwsA(isA<FileSystemException>()),
    );

    expect(await file.readAsString(), 'still-protected');
  });

  test('delete failure while bytes remain is rethrown', () async {
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('still-protected');
    final failure = FileSystemException('injected delete failure');
    VaultService.deleteFileOverride = (_) async => throw failure;

    await expectLater(VaultService.deleteFromVault(file), throwsA(same(failure)));
    expect(await file.readAsString(), 'still-protected');
  });

  test('delete-then-throw is recognized as committed absence', () async {
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('encrypted-bytes');
    VaultService.deleteFileOverride = (target) async {
      await target.delete();
      throw const FileSystemException('late delete acknowledgement failure');
    };

    await VaultService.deleteFromVault(file);

    expect(await file.exists(), isFalse);
  });
}
