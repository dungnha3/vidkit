import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/vault_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('pbux_020_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async {
            return tempDir.path;
          },
        );
  });

  tearDown(() async {
    VaultService.installHookAfterStaging = null;
    VaultService.testHookBeforeInstallPublication = null;
    VaultService.testHookOnInstallPublicationFailure = null;
    VaultService.testHookBeforeRenamePublication = null;
    VaultService.testHookOnRenamePublicationFailure = null;
    if (VaultAccessController.instance.isUnlocked) {
      VaultAccessController.instance.lock();
    }
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('PBUX-020 Destination Collision Prevention', () {
    test(
      'resolveUniqueFile generates non-colliding names with counter suffixes',
      () {
        final file1 = File('${tempDir.path}/video.mp4');
        expect(
          VaultService.resolveUniqueFile(tempDir, 'video.mp4').path,
          file1.path,
        );

        file1.writeAsStringSync('original');
        final file2 = VaultService.resolveUniqueFile(tempDir, 'video.mp4');
        expect(file2.path, '${tempDir.path}/video (1).mp4');

        file2.writeAsStringSync('second');
        final file3 = VaultService.resolveUniqueFile(tempDir, 'video.mp4');
        expect(file3.path, '${tempDir.path}/video (2).mp4');
      },
    );

    test('resolveUniqueFile handles encrypted suffixes correctly', () {
      final enc1 = File('${tempDir.path}/clip.mp4.enc');
      expect(
        VaultService.resolveUniqueFile(
          tempDir,
          'clip.mp4',
          suffix: '.enc',
        ).path,
        enc1.path,
      );

      enc1.writeAsStringSync('encrypted1');
      final enc2 = VaultService.resolveUniqueFile(
        tempDir,
        'clip.mp4',
        suffix: '.enc',
      );
      expect(enc2.path, '${tempDir.path}/clip (1).mp4.enc');
    });

    test(
      'renameNoClobber prevents clobbering existing destination and preserves both files',
      () {
        final source = File('${tempDir.path}/source.mp4')
          ..writeAsStringSync('source-data');
        final existing = File('${tempDir.path}/existing.mp4')
          ..writeAsStringSync('existing-data');

        expect(
          () => VaultService.renameNoClobber(source, existing),
          throwsA(isA<FileSystemException>()),
        );

        expect(source.existsSync(), isTrue);
        expect(source.readAsStringSync(), 'source-data');
        expect(existing.existsSync(), isTrue);
        expect(existing.readAsStringSync(), 'existing-data');

        final target = File('${tempDir.path}/renamed.mp4');
        VaultService.renameNoClobber(source, target);

        expect(source.existsSync(), isFalse);
        expect(target.existsSync(), isTrue);
        expect(target.readAsStringSync(), 'source-data');
        expect(existing.readAsStringSync(), 'existing-data');
      },
    );

    test(
      'installFileNoClobber safely installs without clobbering competing destination',
      () {
        final subDir = Directory('${tempDir.path}/subdir')..createSync();
        final existing = File('${subDir.path}/clip.mp4')
          ..writeAsStringSync('original-clip');
        final staging = File('${tempDir.path}/staging.tmp')
          ..writeAsStringSync('staged-new-clip');

        final installed = VaultService.installFileNoClobber(
          sourceFile: staging,
          targetDir: subDir,
          baseFilename: 'clip.mp4',
        );

        expect(installed.path, '${subDir.path}/clip (1).mp4');
        expect(installed.existsSync(), isTrue);
        expect(installed.readAsStringSync(), 'staged-new-clip');
        expect(existing.existsSync(), isTrue);
        expect(existing.readAsStringSync(), 'original-clip');
      },
    );

    test(
      'installFileNoClobber: competing files at slots 0 and 1 do not clobber either file',
      () {
        final targetDir = Directory('${tempDir.path}/target')..createSync();

        File(
          '${targetDir.path}/video.mp4',
        ).writeAsStringSync('pre-existing-slot0');
        File(
          '${targetDir.path}/video (1).mp4',
        ).writeAsStringSync('competitor-slot1');

        final sourceBytes = 'new-content-bytes';
        final source = File('${tempDir.path}/source.mp4')
          ..writeAsStringSync(sourceBytes);

        final installed = VaultService.installFileNoClobber(
          sourceFile: source,
          targetDir: targetDir,
          baseFilename: 'video.mp4',
        );

        expect(installed.path, '${targetDir.path}/video (2).mp4');
        expect(installed.readAsStringSync(), sourceBytes);

        expect(
          File('${targetDir.path}/video.mp4').readAsStringSync(),
          'pre-existing-slot0',
        );
        expect(
          File('${targetDir.path}/video (1).mp4').readAsStringSync(),
          'competitor-slot1',
        );
        expect(source.existsSync(), isFalse);

        final stagingArtifacts = targetDir
            .listSync()
            .where((e) => e.path.contains('.install_staging_'))
            .toList();
        expect(
          stagingArtifacts,
          isEmpty,
          reason: 'No staging artifacts should remain after successful install',
        );
      },
    );

    test(
      'installFileNoClobber: staging failure leaves no incomplete artifact at final destination',
      () {
        final targetDir = Directory('${tempDir.path}/target2')..createSync();
        final nonExistentSource = File('${tempDir.path}/does_not_exist.mp4');

        expect(
          () => VaultService.installFileNoClobber(
            sourceFile: nonExistentSource,
            targetDir: targetDir,
            baseFilename: 'video.mp4',
          ),
          throwsA(isA<FileSystemException>()),
        );

        expect(
          File('${targetDir.path}/video.mp4').existsSync(),
          isFalse,
          reason: 'Final destination must not exist after a staging failure',
        );

        final stagingArtifacts = targetDir
            .listSync()
            .where((e) => e.path.contains('.install_staging_'))
            .toList();
        expect(
          stagingArtifacts,
          isEmpty,
          reason:
              'Staging artifacts must be cleaned up after a staging failure',
        );
      },
    );

    test(
      'installFileNoClobber: competing writer claiming destination before publication survives and install advances to next slot',
      () {
        final targetDir = Directory('${tempDir.path}/interleave_target')
          ..createSync();
        final source = File('${tempDir.path}/source.mp4')
          ..writeAsStringSync('my-unique-install-bytes');

        int hookCount = 0;
        VaultService.testHookBeforeInstallPublication = (candidate, dir) {
          hookCount++;
          if (hookCount == 1) {
            // Simulate a competitor claiming slot 0 immediately before commit.
            if (candidate.existsSync()) candidate.deleteSync();
            candidate.writeAsStringSync('competitor-bytes-slot0');
          }
        };

        final installed = VaultService.installFileNoClobber(
          sourceFile: source,
          targetDir: targetDir,
          baseFilename: 'video.mp4',
        );

        // Competitor file at slot 0 must survive completely intact
        final slot0 = File('${targetDir.path}/video.mp4');
        expect(slot0.existsSync(), isTrue);
        expect(slot0.readAsStringSync(), 'competitor-bytes-slot0');

        // Our install must advance to slot 1 and write the real content
        expect(installed.path, '${targetDir.path}/video (1).mp4');
        expect(installed.existsSync(), isTrue);
        expect(installed.readAsStringSync(), 'my-unique-install-bytes');

        // No staging artifacts remain
        final stagingArtifacts = targetDir
            .listSync()
            .where((e) => e.path.contains('.install_staging_'))
            .toList();
        expect(stagingArtifacts, isEmpty);
      },
    );

    test(
      'installFileNoClobber: competing zero-length destination survives a publication failure',
      () {
        final targetDir = Directory('${tempDir.path}/interleave_cleanup_target')
          ..createSync();
        final source = File('${tempDir.path}/source2.mp4')
          ..writeAsStringSync('source-data-for-cleanup-test');

        VaultService.testHookBeforeInstallPublication = (candidate, dir) {
          // A competitor claims the final path, then the operation fails.
          if (candidate.existsSync()) candidate.deleteSync();
          candidate.createSync(); // 0-byte file created by competitor
          throw const FileSystemException(
            'Injected simulation error after reservation replacement',
          );
        };

        expect(
          () => VaultService.installFileNoClobber(
            sourceFile: source,
            targetDir: targetDir,
            baseFilename: 'video.mp4',
          ),
          throwsA(isA<FileSystemException>()),
        );

        // The competitor's 0-length file must NOT be deleted by cleanup
        final slot0 = File('${targetDir.path}/video.mp4');
        expect(
          slot0.existsSync(),
          isTrue,
          reason: 'Competing zero-length file must not be deleted by cleanup',
        );
        expect(slot0.lengthSync(), equals(0));

        // Owned staging artifacts must be cleaned
        final stagingArtifacts = targetDir
            .listSync()
            .where((e) => e.path.contains('.install_staging_'))
            .toList();
        expect(stagingArtifacts, isEmpty);
      },
    );

    test(
      'renameNoClobber: competing writer claiming destination before publication survives and rename fails safely',
      () {
        final source = File('${tempDir.path}/source_rename.mp4')
          ..writeAsStringSync('source-rename-payload');
        final target = File('${tempDir.path}/target_rename.mp4');

        VaultService.testHookBeforeRenamePublication = (res) {
          // Competitor claims the target immediately before publication.
          if (res.existsSync()) res.deleteSync();
          res.writeAsStringSync('competitor-took-rename-slot');
        };

        expect(
          () => VaultService.renameNoClobber(source, target),
          throwsA(isA<FileSystemException>()),
        );

        // Competitor bytes survive
        expect(target.existsSync(), isTrue);
        expect(target.readAsStringSync(), 'competitor-took-rename-slot');

        // Source file survives
        expect(source.existsSync(), isTrue);
        expect(source.readAsStringSync(), 'source-rename-payload');
      },
    );

    test(
      'renameNoClobber: competing zero-length destination survives publication failure',
      () {
        final source = File('${tempDir.path}/source_rename_zero.mp4')
          ..writeAsStringSync('source-payload');
        final target = File('${tempDir.path}/target_rename_zero.mp4');

        VaultService.testHookBeforeRenamePublication = (res) {
          // Competitor claims the target with a 0-byte file.
          if (res.existsSync()) res.deleteSync();
          res.createSync();
        };

        expect(
          () => VaultService.renameNoClobber(source, target),
          throwsA(isA<FileSystemException>()),
        );

        // Competing zero-length file must NOT be deleted
        expect(target.existsSync(), isTrue);
        expect(target.lengthSync(), equals(0));
        expect(source.existsSync(), isTrue);
      },
    );

    test(
      'installFileNoClobber never exposes a final-path placeholder before atomic publication',
      () {
        final targetDir = Directory('${tempDir.path}/no_placeholder_install')
          ..createSync();
        final source = File('${tempDir.path}/no_placeholder_source.mp4')
          ..writeAsStringSync('complete-media-payload');
        var hookCalled = false;
        var finalPathWasVisibleBeforePublish = false;

        VaultService.testHookBeforeInstallPublication = (candidate, dir) {
          hookCalled = true;
          finalPathWasVisibleBeforePublish = candidate.existsSync();
        };

        final installed = VaultService.installFileNoClobber(
          sourceFile: source,
          targetDir: targetDir,
          baseFilename: 'video.mp4',
        );

        expect(hookCalled, isTrue);
        expect(
          finalPathWasVisibleBeforePublish,
          isFalse,
          reason:
              'A reservation/partial file at the final path is observable and can be replaced between claim and write',
        );
        expect(installed.readAsStringSync(), 'complete-media-payload');
      },
    );

    test(
      'renameNoClobber never exposes a final-path placeholder before atomic publication',
      () {
        final source = File('${tempDir.path}/no_placeholder_rename_source.mp4')
          ..writeAsStringSync('rename-payload');
        final target = File('${tempDir.path}/no_placeholder_rename_target.mp4');
        var hookCalled = false;
        var finalPathWasVisibleBeforePublish = false;

        VaultService.testHookBeforeRenamePublication = (candidate) {
          hookCalled = true;
          finalPathWasVisibleBeforePublish = candidate.existsSync();
        };

        VaultService.renameNoClobber(source, target);

        expect(hookCalled, isTrue);
        expect(
          finalPathWasVisibleBeforePublish,
          isFalse,
          reason:
              'Rename must not publish a mutable placeholder before the complete file is atomically committed',
        );
        expect(source.existsSync(), isFalse);
        expect(target.readAsStringSync(), 'rename-payload');
      },
    );

    test(
      'moveToVault operation survives collision with competing destination in vault',
      () async {
        await VaultService.initializePin('1234');
        await VaultAccessController.instance.authenticatePin('1234');
        expect(VaultAccessController.instance.isUnlocked, isTrue);

        final vaultDir = Directory('${tempDir.path}/.vault_files')
          ..createSync(recursive: true);
        final competingVaultFile = File('${vaultDir.path}/video.mp4.enc')
          ..writeAsStringSync('competing-vault-content');

        final publicFile = File('${tempDir.path}/video.mp4')
          ..writeAsStringSync('new-video-content');

        final installed = await VaultService.moveToVault(
          publicFile,
          overwrite: false,
        );

        expect(installed.path, '${vaultDir.path}/video (1).mp4.enc');
        expect(installed.existsSync(), isTrue);
        expect(competingVaultFile.existsSync(), isTrue);
        expect(
          competingVaultFile.readAsStringSync(),
          'competing-vault-content',
        );
        expect(publicFile.existsSync(), isFalse);
      },
    );

    test(
      'restoreFromVault operation survives collision with competing destination in target directory',
      () async {
        await VaultService.initializePin('1234');
        await VaultAccessController.instance.authenticatePin('1234');
        expect(VaultAccessController.instance.isUnlocked, isTrue);

        final publicFile = File('${tempDir.path}/restore_test.mp4')
          ..writeAsStringSync('payload-to-restore');
        final vaultFile = await VaultService.moveToVault(publicFile);
        expect(vaultFile.existsSync(), isTrue);

        final restoreDir = Directory('${tempDir.path}/restore_dir')
          ..createSync(recursive: true);
        final competingTarget = File('${restoreDir.path}/restore_test.mp4')
          ..writeAsStringSync('preexisting-target-content');

        final restored = await VaultService.restoreFromVault(
          vaultFile,
          restoreDir,
          overwrite: false,
        );

        expect(restored.path, '${restoreDir.path}/restore_test (1).mp4');
        expect(restored.existsSync(), isTrue);
        expect(restored.readAsStringSync(), 'payload-to-restore');
        expect(competingTarget.existsSync(), isTrue);
        expect(
          competingTarget.readAsStringSync(),
          'preexisting-target-content',
        );
      },
    );

    test(
      'restoreToLibrary publication failure removes plaintext destination staging and preserves vault file',
      () async {
        await VaultService.initializePin('1234');
        await VaultAccessController.instance.authenticatePin('1234');

        final publicFile = File('${tempDir.path}/restore_failure.mp4')
          ..writeAsStringSync('sensitive-restore-payload');
        final vaultFile = await VaultService.moveToVault(publicFile);
        final restoreDir = Directory('${tempDir.path}/restore_failure_dir')
          ..createSync(recursive: true);
        final store = DownloadFileStore(
          isAndroid: false,
          loadCustomDirectory: () async => restoreDir.path,
          loadExternalDirectory: () async => null,
          loadDocumentsDirectory: () async => restoreDir,
          loadPublicDirectory: (_) async => restoreDir,
          publishPublicFile: (File file, _) async => file,
        );
        VaultService.testHookBeforeInstallPublication = (_, _) {
          throw const FileSystemException('Injected publication failure');
        };

        await expectLater(
          VaultService.restoreToLibrary(vaultFile, fileStore: store),
          throwsA(isA<FileSystemException>()),
        );

        expect(vaultFile.existsSync(), isTrue);
        expect(
          restoreDir
              .listSync()
              .where(
                (entry) =>
                    entry.uri.pathSegments.last.startsWith('.vault_restore_'),
              )
              .toList(),
          isEmpty,
          reason: 'Failed restore must not expose decrypted staging bytes',
        );
      },
    );

    test(
      'moveToVault respects explicit overwrite flag when requested',
      () async {
        await VaultService.initializePin('1234');
        await VaultAccessController.instance.authenticatePin('1234');

        final vaultDir = Directory('${tempDir.path}/.vault_files')
          ..createSync(recursive: true);
        final existingVaultFile = File('${vaultDir.path}/overwrite_me.mp4.enc')
          ..writeAsStringSync('old-encrypted-data');

        final newPublicFile = File('${tempDir.path}/overwrite_me.mp4')
          ..writeAsStringSync('fresh-content');

        final installed = await VaultService.moveToVault(
          newPublicFile,
          overwrite: true,
        );

        expect(installed.path, existingVaultFile.path);
        expect(installed.existsSync(), isTrue);
        expect(
          installed.readAsBytesSync(),
          isNot('old-encrypted-data'.codeUnits),
        );
      },
    );

    testWidgets(
      'VaultMoveConfirmationDialog displays filename and collision warning',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VaultMoveConfirmationDialog(
                filename: 'test_video.mp4',
                isCollision: true,
                onCancel: () {},
                onConfirm: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('test_video.mp4'), findsOneWidget);
        expect(
          find.textContaining('already exists in the Vault'),
          findsOneWidget,
        );
      },
    );
  });
}
