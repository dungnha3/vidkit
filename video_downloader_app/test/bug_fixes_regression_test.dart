import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:dio/dio.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/services/download_engine.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/browser_cache_service.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/services/thumbnail_service.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import 'package:video_downloader_app/widgets/no_ads_button.dart';

import 'helpers/file_mutation_journal_fake.dart';

class _FakeFfmpegSession extends FFmpegSession {
  _FakeFfmpegSession(this._code);
  final ReturnCode? _code;

  @override
  Future<ReturnCode?> getReturnCode() async => _code;
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeCoordinator implements FileMutationCoordinator {
  final calls = <String>[];
  final _pending = ValueNotifier<int>(0);

  @override
  ValueListenable<int> get pendingRecovery => _pending;

  @override
  Future<int> recoverPending() async => 0;

  @override
  Future<FileMutationResult> delete(File source) async {
    calls.add('delete:${source.path}');
    if (source.existsSync()) source.deleteSync();
    return FileMutationResult(oldPath: source.path);
  }

  @override
  Future<FileMutationResult> moveToVault(File source) async {
    calls.add('moveToVault:${source.path}');
    if (source.existsSync()) source.deleteSync();
    return FileMutationResult(oldPath: source.path);
  }

  @override
  Future<FileMutationResult> rename(File source, String newName) async {
    calls.add('rename:${source.path}->$newName');
    final target = File(
      '${source.parent.path}${Platform.pathSeparator}$newName',
    );
    source.renameSync(target.path);
    return FileMutationResult(oldPath: source.path, newPath: target.path);
  }

  @override
  Future<FileMutationResult> restoreFromVault(File source) async {
    calls.add('restore:${source.path}');
    return FileMutationResult(oldPath: source.path, newPath: source.path);
  }
}

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

class _FakeConnectivityPlatform extends ConnectivityPlatform {
  final _controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.wifi,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;

  void close() => _controller.close();
}

class _NoOpDao extends DownloadDao {
  @override
  Future<List<DownloadTask>> getAll() async => [];

  @override
  Future<void> insert(DownloadTask task) async {}

  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {}

  @override
  Future<void> delete(String id) async {}
}

class _FakeNotificationService implements NotificationService {
  int cancelCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> areNotificationsAllowed() async => true;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> showPersistentNotification({
    required List<String> activeDownloads,
  }) async {}

  @override
  Future<void> showCompletionNotification(String title, String body) async {}

  @override
  Future<void> cancelPersistentNotification() async => cancelCalls++;
}

class _WifiOnlyDisabledNotifier extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;
}

class _NotificationsEnabledNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  tearDown(() {
    AudioExtractor.debugDurationReader = null;
    AudioExtractor.debugExecuteAsync = null;
  });

  group('P0 regressions', () {
    test('AudioExtractor awaits async MP3 completion callback and handles null duration', () async {
      AudioExtractor.debugDurationReader = (_) async => null;
      AudioExtractor.debugExecuteAsync =
          (command, [completeCallback, logCallback, statisticsCallback]) async {
            final session = _FakeFfmpegSession(ReturnCode(ReturnCode.success));
            Future<void>.delayed(
              const Duration(milliseconds: 15),
              () => completeCallback?.call(session),
            );
            return session;
          };

      final output = await AudioExtractor.extract(
        '/tmp/sample.mp4',
        format: 'mp3',
        bitrate: '192k',
      );
      expect(output, '/tmp/sample.mp3');

      AudioExtractor.debugExecuteAsync =
          (command, [completeCallback, logCallback, statisticsCallback]) async {
            final session = _FakeFfmpegSession(ReturnCode(ReturnCode.cancel));
            Future<void>.delayed(
              const Duration(milliseconds: 10),
              () => completeCallback?.call(session),
            );
            return session;
          };
      final failed = await AudioExtractor.extract(
        '/tmp/sample.mp4',
        format: 'mp3',
      );
      expect(failed, isNull);
    });

    testWidgets(
      'FilesScreen inside nested Navigator dismisses root progress dialog cleanly and uses FileMutationCoordinator',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final root = await tester.runAsync(
          () => Directory.systemTemp.createTemp('files-nested-nav-'),
        );
        addTearDown(() => root!.delete(recursive: true));
        final clip = File('${root!.path}${Platform.pathSeparator}clip.mp4');
        await tester.runAsync(() => clip.writeAsBytes([1, 2, 3]));
        final coordinator = _FakeCoordinator();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
              fileMutationCoordinatorProvider.overrideWithValue(coordinator),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => FilesScreen(
                    loadDirectories: () async => [root],
                    thumbnailPathFor: (_) async => null,
                    hasVaultPin: () async => true,
                    hasVaultFile: (_) async => false,
                    authenticateVaultMove: (_) async => true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Options for clip.mp4'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move to secure vault'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move'));
        await tester.pumpAndSettle();

        expect(coordinator.calls, ['moveToVault:${clip.path}']);
        // No modal CircularProgressIndicator left stuck on root Navigator.
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('File moved to Vault successfully.'), findsOneWidget);
      },
    );
  });

  group('P1/P2 regressions', () {
    testWidgets('FilesScreen rename and delete route through FileMutationCoordinator', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final root = await tester.runAsync(
        () => Directory.systemTemp.createTemp('files-coordinator-'),
      );
      addTearDown(() => root!.delete(recursive: true));
      final clip = File('${root!.path}${Platform.pathSeparator}alpha.mp4');
      await tester.runAsync(() => clip.writeAsBytes([1, 2, 3]));
      final coordinator = _FakeCoordinator();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
            fileMutationCoordinatorProvider.overrideWithValue(coordinator),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FilesScreen(
              loadDirectories: () async => [root],
              thumbnailPathFor: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Options for alpha.mp4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename file'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'renamed.mp4');
      await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
      await tester.pumpAndSettle();

      expect(coordinator.calls, contains('rename:${clip.path}->renamed.mp4'));
      expect(find.text('renamed.mp4'), findsOneWidget);

      await tester.tap(find.byTooltip('Options for renamed.mp4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete file'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(
        coordinator.calls,
        contains(
          'delete:${root.path}${Platform.pathSeparator}renamed.mp4',
        ),
      );
    });

    test('MultiThreadDownloadEngine handles 49 bytes across 8 threads without inverted ranges', () async {
      final root = await Directory.systemTemp.createTemp('engine-49b-8t-');
      addTearDown(() => root.delete(recursive: true));
      final savePath = '${root.path}${Platform.pathSeparator}tiny.mp4';
      const totalBytes = 49;
      final ranges = <String>[];
      final statuses = <DownloadEngineStatus>[];

      final adapter = _RecordingAdapter((options) async {
        final range = options.headers['Range']! as String;
        ranges.add(range);
        final match = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range)!;
        final start = int.parse(match.group(1)!);
        final end = int.parse(match.group(2)!);
        expect(start <= end, isTrue);
        return ResponseBody.fromBytes(
          [for (var b = start; b <= end; b++) b],
          206,
          headers: {
            Headers.contentLengthHeader: ['${end - start + 1}'],
            'content-range': ['bytes $start-$end/$totalBytes'],
          },
        );
      });

      final engine = MultiThreadDownloadEngine(
        dio: Dio()..httpClientAdapter = adapter,
        createDio: () => Dio()..httpClientAdapter = adapter,
        resolveDownloadUrl: (uri, _, _) async => (
          uri,
          Response<dynamic>(
            requestOptions: RequestOptions(path: uri.toString()),
            statusCode: 200,
            headers: Headers.fromMap({
              Headers.contentLengthHeader: ['$totalBytes'],
              'accept-ranges': ['bytes'],
              'etag': ['"49b"'],
            }),
          ),
        ),
        freeBytesForPath: (_) async => 1024 * 1024 * 1024,
      );

      await engine.startDownload(
        taskId: 'tiny-multi',
        url: 'https://example.com/tiny.mp4',
        savePath: savePath,
        maxThreads: 8,
        onProgress: statuses.add,
      );

      expect(statuses.where((s) => s.isFailed).map((s) => s.error), isEmpty);
      expect(ranges, hasLength(8));
      expect(await File(savePath).readAsBytes(), [
        for (var b = 0; b < totalBytes; b++) b,
      ]);
      expect(statuses.any((s) => s.isMerging), isTrue);
    });

    test('DownloadFileStore.directories falls back when custom directory cannot be created', () async {
      final root = await Directory.systemTemp.createTemp('file-store-fb-');
      addTearDown(() => root.delete(recursive: true));
      final blockingFile = File('${root.path}${Platform.pathSeparator}not_a_dir')
        ..writeAsStringSync('blocked');
      final fallbackDir = Directory('${root.path}${Platform.pathSeparator}docs')
        ..createSync();

      final store = DownloadFileStore(
        isAndroid: false,
        loadCustomDirectory: () async => blockingFile.path,
        loadExternalDirectory: () async => null,
        loadDocumentsDirectory: () async => fallbackDir,
        loadPublicDirectory: (_) async => fallbackDir,
        publishPublicFile: (File file, _) async => file,
      );

      final dirs = await store.directories();
      expect(dirs.single.path, fallbackDir.path);
    });

    test('DownloadDao migrates v6 database to v7 and persists total_bytes', () async {
      final root = await Directory.systemTemp.createTemp('dao-v7-');
      addTearDown(() => root.delete(recursive: true));
      final dbPath = '${root.path}${Platform.pathSeparator}downloads_v6.db';
      final legacy = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 6,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE downloads (
                id TEXT PRIMARY KEY,
                url TEXT NOT NULL,
                title TEXT NOT NULL,
                progress REAL NOT NULL DEFAULT 0,
                status TEXT NOT NULL,
                native_task_id TEXT,
                file_path TEXT,
                error_message TEXT,
                http_headers TEXT,
                is_audio_only INTEGER NOT NULL DEFAULT 0,
                media_type TEXT NOT NULL DEFAULT 'video',
                audio_bitrate TEXT NOT NULL DEFAULT '128k',
                one_video_pro_access INTEGER NOT NULL DEFAULT 0,
                recovery_phase TEXT NOT NULL DEFAULT 'none',
                pending_output_path TEXT,
                publication_id TEXT,
                publication_path TEXT,
                created_at INTEGER NOT NULL
              )
            ''');
          },
        ),
      );
      await legacy.close();

      final dao = DownloadDao(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePath: dbPath,
      );
      addTearDown(dao.close);
      final task = DownloadTask(
        id: 't-size',
        url: 'https://example.com/v.mp4',
        title: 'Sized Video',
        progress: 100,
        status: DownloadStatus.completed,
        totalBytes: 4096,
      );
      await dao.insert(task);
      task.totalBytes.value = 8192;
      await dao.persistTaskLifecycle(task);

      final restored = await dao.getAll();
      expect(restored.single.totalBytes.value, 8192);
    });

    test('DownloadsListNotifier resume clears stale speed label', () async {
      SharedPreferences.setMockInitialValues({});
      final connectivity = _FakeConnectivityPlatform();
      ConnectivityPlatform.instance = connectivity;
      addTearDown(connectivity.close);
      final notifications = _FakeNotificationService();
      final container = ProviderContainer(
        overrides: [
          downloadDaoProvider.overrideWithValue(_NoOpDao()),
          notificationServiceProvider.overrideWithValue(notifications),
          wifiOnlyDownloadProvider.overrideWith(_WifiOnlyDisabledNotifier.new),
          persistentNotificationEnabledProvider.overrideWith(
            _NotificationsEnabledNotifier.new,
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(downloadsListProvider.notifier);
      final paused = DownloadTask(
        id: 'p-1',
        url: 'https://example.com/a.mp4',
        title: 'Paused Clip',
        status: DownloadStatus.paused,
        speed: 'Paused',
      );
      await notifier.add(paused);
      // Pause it immediately if queued started or ensure paused status
      paused.status.value = DownloadStatus.paused;
      paused.speed.value = 'Paused';

      await notifier.resume('p-1');
      expect(paused.speed.value, isNot('Paused'));
    });

    test('BrowserCacheService preserves vault_plain_* temp files', () async {
      final root = await Directory.systemTemp.createTemp('cache-vault-plain-');
      addTearDown(() => root.delete(recursive: true));
      final vaultTemp = File(
        '${root.path}${Platform.pathSeparator}vault_plain_secret.mp4',
      )..writeAsStringSync('secret');
      final webCache = File(
        '${root.path}${Platform.pathSeparator}cache_entry.tmp',
      )..writeAsStringSync('temp');

      final service = BrowserCacheService(
        clearWebViewCache: () async {},
        temporaryDirectory: () async => root,
      );
      await service.clear();

      expect(await vaultTemp.exists(), isTrue);
      expect(await webCache.exists(), isFalse);
    });

    test('ThumbnailService avoids filename collisions across directories and LegalComplianceService blocks FQDN trailing dots', () async {
      final docs = await Directory.systemTemp.createTemp('thumb-paths-');
      addTearDown(() => docs.delete(recursive: true));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path,
          );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              null,
            );
      });

      final thumbA = await ThumbnailService.getThumbnailPath('/folder_a/clip.mp4');
      final thumbB = await ThumbnailService.getThumbnailPath('/folder_b/clip.mp4');
      expect(thumbA, isNot(equals(thumbB)));

      expect(
        LegalComplianceService.instance.shouldBlockNavigation(
          'https://www.youtube.com./watch?v=123',
        ),
        isTrue,
      );
    });

    test('ThumbnailService.deleteThumbnailFor removes cached frame and avoids creating .thumbnails when absent', () async {
      final docs = await Directory.systemTemp.createTemp('thumb-delete-');
      addTearDown(() => docs.delete(recursive: true));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path,
          );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              null,
            );
      });

      await ThumbnailService.deleteThumbnailFor('/folder/missing.mp4');
      expect(await Directory('${docs.path}/.thumbnails').exists(), isFalse);

      final thumbPath = await ThumbnailService.getThumbnailPath('/folder/clip.mp4');
      await File(thumbPath).writeAsBytes(const [1, 2, 3]);
      expect(await File(thumbPath).exists(), isTrue);

      await ThumbnailService.deleteThumbnailFor('/folder/clip.mp4');
      expect(await File(thumbPath).exists(), isFalse);
    });

    test('DefaultFileMutationCoordinator runs best-effort thumbnail cleanup on delete, vault move, and rename', () async {
      final cleaned = <String>[];
      var throwOnCleanup = false;
      final dao = _NoopMutationDao();
      final coordinator = DefaultFileMutationCoordinator(
        dao: dao,
        journal: MemoryFileMutationJournal(),
        updatePlaylists: (_, _) async {},
        deleteOperation: (_) async {},
        moveToVaultOperation: (source) async => File('/vault/${source.uri.pathSegments.last}.enc'),
        renameOperation: (_, _) async {},
        cleanupThumbnail: (path) async {
          cleaned.add(path);
          if (throwOnCleanup) throw StateError('disk locked');
        },
      );

      await coordinator.delete(File('/library/a.mp4'));
      await coordinator.moveToVault(File('/library/b.mp4'));
      throwOnCleanup = true;
      final renamed = await coordinator.rename(File('/library/c.mp4'), 'd.mp4');

      expect(renamed.newPath, endsWith('d.mp4'));
      expect(cleaned, ['/library/a.mp4', '/library/b.mp4', '/library/c.mp4']);
    });

    testWidgets('NoAdsButton pushes SubscriptionScreen onto rootNavigator above nested tab navigators', (tester) async {
      final nestedNavKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(_FreeSubscriptionNotifier.new),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Navigator(
                key: nestedNavKey,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(actions: const [NoAdsButton()]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byType(IconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(SubscriptionScreen), findsOneWidget);
      expect(nestedNavKey.currentState?.canPop(), isFalse);
    });

    testWidgets('FeatureGuideDialog.showFirstTime deduplicates concurrent calls in the same tick', (tester) async {
      final docs = Directory.systemTemp.createTempSync('feature-guide-');
      addTearDown(() {
        if (docs.existsSync()) docs.deleteSync(recursive: true);
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path,
          );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              null,
            );
      });

      const guide = FeatureGuideSet(
        id: 'race_guard_guide',
        title: 'Race guard',
        subtitle: 'Subtitle',
        icon: Icons.help_outline,
        steps: [
          GuideStep(
            stepNumber: 1,
            title: 'Step',
            description: 'Desc',
            iconType: 'help',
            mockupWidget: ColoredBox(color: Colors.transparent),
          ),
        ],
      );

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              hostContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pump();

      late Future<void> f1;
      late Future<void> f2;
      final marker = File('${docs.path}/.feature_guide_race_guard_guide');
      await tester.runAsync(() async {
        f1 = FeatureGuideDialog.showFirstTime(hostContext, guide);
        f2 = FeatureGuideDialog.showFirstTime(hostContext, guide);
        await f2.timeout(const Duration(seconds: 2));
        for (var i = 0; i < 100 && !marker.existsSync(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      expect(marker.existsSync(), isTrue);
      await tester.pumpAndSettle();

      expect(find.byType(FeatureGuideDialog), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureGuideDialog), findsNothing);
      await tester.runAsync(() => f1.timeout(const Duration(seconds: 2)));
    });
  });
}

class _FreeSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _NoopMutationDao extends DownloadDao {
  @override
  Future<int> updateFilePath(String oldPath, String newPath) async => 1;

  @override
  Future<int> markFileAbsent(String path) async => 1;
}
