import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/vault_service.dart';

import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;
  late Directory moviesDir;
  late Directory musicDir;
  late Directory customDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    VaultAccessController.instance.lock();

    tempRoot = await Directory.systemTemp.createTemp('vault-pbux-050-');
    moviesDir = Directory('${tempRoot.path}/Movies/VidKit')..createSync(recursive: true);
    musicDir = Directory('${tempRoot.path}/Music/VidKit')..createSync(recursive: true);
    customDir = Directory('${tempRoot.path}/CustomDownloads')..createSync(recursive: true);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        return tempRoot.path;
      },
    );
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      tempRoot.deleteSync(recursive: true);
    }
  });

  DownloadFileStore createTestStore({
    bool isAndroid = true,
    String? customPath,
    List<String>? publishedFiles,
  }) {
    return DownloadFileStore(
      isAndroid: isAndroid,
      loadCustomDirectory: () async => customPath,
      loadExternalDirectory: () async => tempRoot,
      loadDocumentsDirectory: () async => tempRoot,
      loadPublicDirectory: (bool isAudioOnly) async =>
          isAudioOnly ? musicDir : moviesDir,
      publishPublicFile: (File stagedFile, bool isAudioOnly) async {
        final targetDirectory = isAudioOnly ? musicDir : moviesDir;
        final targetFile = File('${targetDirectory.path}/${stagedFile.uri.pathSegments.last}');
        await stagedFile.copy(targetFile.path);
        await stagedFile.delete();
        publishedFiles?.add(targetFile.path);
        return targetFile;
      },
    );
  }

  group('PBUX-050 Vault Restore to Library', () {
    test('restores video to public Movies directory on Android without custom dir', () async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      // Create a plain video file and move to vault
      final plainVideo = File('${tempRoot.path}/sample_video.mp4')
        ..writeAsStringSync('dummy video payload');
      final vaultVideo = await VaultService.moveToVault(plainVideo);
      expect(plainVideo.existsSync(), isFalse);
      expect(vaultVideo.existsSync(), isTrue);

      final published = <String>[];
      final store = createTestStore(isAndroid: true, publishedFiles: published);

      // Restore to library
      final restored = await VaultService.restoreToLibrary(vaultVideo, fileStore: store);

      // Restored into public Movies directory
      expect(restored.existsSync(), isTrue);
      expect(restored.parent.path, moviesDir.path);
      expect(restored.uri.pathSegments.last, 'sample_video.mp4');
      expect(restored.readAsStringSync(), 'dummy video payload');

      // Vault encrypted file removed only after publish succeeds
      expect(vaultVideo.existsSync(), isFalse);
    });

    test('restores audio to public Music directory on Android without custom dir', () async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      final plainAudio = File('${tempRoot.path}/podcast.mp3')
        ..writeAsStringSync('dummy audio payload');
      final vaultAudio = await VaultService.moveToVault(plainAudio);
      expect(plainAudio.existsSync(), isFalse);
      expect(vaultAudio.existsSync(), isTrue);

      final store = createTestStore(isAndroid: true);

      final restored = await VaultService.restoreToLibrary(vaultAudio, fileStore: store);

      // Restored into public Music directory
      expect(restored.existsSync(), isTrue);
      expect(restored.parent.path, musicDir.path);
      expect(restored.uri.pathSegments.last, 'podcast.mp3');
      expect(restored.readAsStringSync(), 'dummy audio payload');

      expect(vaultAudio.existsSync(), isFalse);
    });

    test('restores to configured custom directory regardless of media type', () async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      final plainVideo = File('${tempRoot.path}/custom_clip.mp4')
        ..writeAsStringSync('custom clip data');
      final vaultVideo = await VaultService.moveToVault(plainVideo);

      final store = createTestStore(isAndroid: true, customPath: customDir.path);

      final restored = await VaultService.restoreToLibrary(vaultVideo, fileStore: store);

      // Restored into configured custom directory
      expect(restored.existsSync(), isTrue);
      expect(restored.parent.path, customDir.path);
      expect(restored.uri.pathSegments.last, 'custom_clip.mp4');
      expect(vaultVideo.existsSync(), isFalse);
    });

    test('preserves encrypted vault copy if restore/publish fails', () async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      final plain = File('${tempRoot.path}/protected.mp4')
        ..writeAsStringSync('safe content');
      final vaultFile = await VaultService.moveToVault(plain);

      final failingStore = DownloadFileStore(
        isAndroid: true,
        loadCustomDirectory: () async => null,
        loadExternalDirectory: () async => tempRoot,
        loadDocumentsDirectory: () async => tempRoot,
        loadPublicDirectory: (_) async => moviesDir,
        publishPublicFile: (_, _) async => throw const FileSystemException('Publish simulated failure'),
      );

      await expectLater(
        VaultService.restoreToLibrary(vaultFile, fileStore: failingStore),
        throwsA(isA<FileSystemException>()),
      );

      // Encrypted file MUST remain in vault to prevent data loss
      expect(vaultFile.existsSync(), isTrue);
    });

    testWidgets('VaultScreen restores file and fires onFileRestored', (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (MethodCall methodCall) async => tempRoot.path,
      );

      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');

      final plain = File('${tempRoot.path}/test_item.mp3')
        ..writeAsStringSync('screen restore data');
      final vaultFile = await tester.runAsync(
        () => VaultService.moveToVault(plain),
      );
      expect(vaultFile!.existsSync(), isTrue);

      var restoredCallbackFired = false;
      final store = createTestStore(isAndroid: false, customPath: customDir.path);

      await tester.pumpApp(
        VaultScreen(
          fileStore: store,
          onFileRestored: () {
            restoredCallbackFired = true;
          },
        ),
        locale: const Locale('en'),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      // Vault screen shows the item
      expect(find.text('test_item.mp3'), findsOneWidget);

      // Tap popup menu on the item
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      // Tap "Restore to Library"
      await tester.tap(find.text('Restore to Library'));
      await tester.pump(const Duration(milliseconds: 250));

      // Loop pumping widget frames and allowing async isolates to complete
      final restoredFile = File('${customDir.path}/test_item.mp3');
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (restoredCallbackFired) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pump(const Duration(milliseconds: 100));

      // File restored to custom library location
      expect(restoredFile.existsSync(), isTrue);
      expect(restoredCallbackFired, isTrue);

      // Vault file list reloads and no longer shows the item
      expect(find.text('test_item.mp3'), findsNothing);
      expect(vaultFile.existsSync(), isFalse);
    });
  });
}
