import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/services/task_id_generator.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/batch_download_sheet.dart';

class _FakePathProviderPlatform extends PathProviderPlatform {
  String? documentsPath;
  bool shouldThrow = false;

  _FakePathProviderPlatform({this.documentsPath});

  @override
  Future<String?> getApplicationDocumentsPath() async {
    if (shouldThrow) {
      throw const FileSystemException('Path lookup failed');
    }
    return documentsPath;
  }

  @override
  Future<String?> getApplicationSupportPath() async {
    if (shouldThrow) {
      throw const FileSystemException('Path lookup failed');
    }
    return documentsPath;
  }

  @override
  Future<String?> getTemporaryPath() async => documentsPath;
}

class _FakeConnectivityPlatform extends ConnectivityPlatform {
  _FakeConnectivityPlatform(this.current);

  List<ConnectivityResult> current;
  final controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;

  void emit(List<ConnectivityResult> value) {
    current = value;
    controller.add(value);
  }

  void dispose() {
    controller.close();
  }
}

class _FakeNotificationService implements NotificationService {
  final bool allowed;
  int cancelCalls = 0;

  _FakeNotificationService({this.allowed = true});

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> areNotificationsAllowed() async => allowed;

  @override
  Future<bool> requestPermissions() async => allowed;

  @override
  Future<void> showPersistentNotification({
    required List<String> activeDownloads,
  }) async {}

  @override
  Future<void> showCompletionNotification(String title, String body) async {}

  @override
  Future<void> cancelPersistentNotification() async {
    cancelCalls++;
  }
}

class _TrackingDao extends DownloadDao {
  final insertedTasks = <DownloadTask>[];
  Completer<void>? insertCompleter;

  @override
  Future<List<DownloadTask>> getAll() async => List.unmodifiable(insertedTasks);

  @override
  Future<void> insert(DownloadTask task) async {
    if (insertCompleter != null) {
      await insertCompleter!.future;
    }
    final existingIdx = insertedTasks.indexWhere((t) => t.id == task.id);
    if (existingIdx >= 0) {
      throw StateError('UNIQUE constraint failed: downloads.id');
    }
    insertedTasks.add(task);
  }

  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {}

  @override
  Future<void> update(
    String id,
    double progress,
    String status, {
    String? errorMessage,
    String? filePath,
  }) async {}

  @override
  Future<void> delete(String id) async {
    insertedTasks.removeWhere((t) => t.id == id);
  }
}

class _FailingNotificationNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => true;

  @override
  Future<void> toggle(bool value) async {
    throw const FileSystemException('Storage full');
  }
}

class _FreeSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() =>
      const SubscriptionState(isEntitlementLoaded: true);
}

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() =>
      const SubscriptionState(isPro: true, isEntitlementLoaded: true);
}

class _WifiOnlyDisabledNotifier extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> toggle(bool value) async => state = AsyncData(value);
}

class _HydrationPurchaseGateway implements PurchaseGateway {
  _HydrationPurchaseGateway(this.customerInfoFuture);

  Future<CustomerInfo> customerInfoFuture;
  int getCustomerInfoCalls = 0;

  @override
  Future<void> configure(String apiKey) async {}

  @override
  void addCustomerInfoUpdateListener(
    void Function(CustomerInfo customerInfo) listener,
  ) {}

  @override
  Future<CustomerInfo> getCustomerInfo() {
    getCustomerInfoCalls++;
    return customerInfoFuture;
  }

  @override
  Future<Offerings> getOfferings() async => const Offerings({});

  @override
  Future<CustomerInfo> purchasePackage(Package package) async =>
      customerInfoFuture;

  @override
  Future<CustomerInfo> restorePurchases() async => customerInfoFuture;
}

CustomerInfo _freeCustomerInfo() => const CustomerInfo(
  EntitlementInfos({}, {}),
  {},
  [],
  [],
  [],
  '2026-01-01T00:00:00Z',
  'test-user',
  {},
  '2026-01-01T00:00:00Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  PathProviderPlatform? originalPlatform;
  late _FakePathProviderPlatform fakePlatform;
  late _FakeConnectivityPlatform connectivityPlatform;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vidkit-pbux010-test-');
    originalPlatform = PathProviderPlatform.instance;
    fakePlatform = _FakePathProviderPlatform(documentsPath: tempDir.path);
    PathProviderPlatform.instance = fakePlatform;

    connectivityPlatform = _FakeConnectivityPlatform([ConnectivityResult.wifi]);
    ConnectivityPlatform.instance = connectivityPlatform;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tempDir.path,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(
            'com.nltdstudio.vidkit/battery_optimization',
          ),
          (_) async => false,
        );

    // Default: copyright accepted so download pipeline can proceed directly
    SettingsService.testReadOverride = (filename) async => 'true';
    File('${tempDir.path}/.copyright_accepted').writeAsStringSync('true');
  });

  tearDown(() async {
    SettingsService.testReadOverride = null;
    SettingsService.testWriteOverride = null;
    TaskIdGenerator.resetForTesting();
    connectivityPlatform.dispose();
    if (originalPlatform != null) {
      PathProviderPlatform.instance = originalPlatform!;
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(
            'com.nltdstudio.vidkit/battery_optimization',
          ),
          null,
        );
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  Future<void> pumpPickerModal(
    WidgetTester tester, {
    required _TrackingDao dao,
    _FakeNotificationService? notificationService,
    PersistentNotificationNotifier Function()? notificationNotifierOverride,
    Widget Function(BuildContext context, String url, String title, Map<String, String>? headers)? playerBuilder,
    Future<void> Function(BuildContext context, ExtractFormat format)? onPlay,
    GlobalKey<QualityPickerSheetState>? sheetKey,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => tempDir.path,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel(
        'com.nltdstudio.vidkit/battery_optimization',
      ),
      (_) async => false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          downloadDaoProvider.overrideWithValue(dao),
          subscriptionProvider.overrideWith(_FreeSubscriptionNotifier.new),
          wifiOnlyDownloadProvider.overrideWith(_WifiOnlyDisabledNotifier.new),
          notificationServiceProvider.overrideWithValue(
            notificationService ?? _FakeNotificationService(),
          ),
          if (notificationNotifierOverride != null)
            persistentNotificationEnabledProvider.overrideWith(
              notificationNotifierOverride,
            ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => QualityPickerSheet(
                      key: sheetKey,
                      formats: const [
                        ExtractFormat(
                          quality: '720p',
                          ext: 'mp4',
                          url: 'https://cdn.example.com/video_720.mp4',
                          size: 50,
                        ),
                      ],
                      videoTitle: 'Test Video',
                      siteName: 'Example',
                      playerBuilder: playerBuilder ??
                          (_, url, title, _) =>
                              Scaffold(body: Text('Player: $title')),
                      onPlay: onPlay,
                    ),
                  );
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();
  }


  testWidgets(
    'PBUX-010: rapid repeated taps on Download create only one task and disable button while in-flight',
    (tester) async {
      final dao = _TrackingDao();
      final insertCompleter = Completer<void>();
      dao.insertCompleter = insertCompleter;

      await pumpPickerModal(tester, dao: dao);

      final downloadButtonFinder = find.widgetWithText(FilledButton, 'Download');
      expect(downloadButtonFinder, findsOneWidget);

      // First tap starts submission
      await tester.tap(downloadButtonFinder);
      await tester.pump();

      // Verify button is now disabled during submission
      final inFlightButton = tester.widget<FilledButton>(downloadButtonFinder);
      expect(inFlightButton.onPressed, isNull);

      // Verify circular progress indicator is shown
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Rapid second tap while still submitting
      await tester.tap(downloadButtonFinder, warnIfMissed: false);
      await tester.pump();

      // Allow any async channels to process
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      // If copyright consent dialog appeared, agree to it
      final agreeButton = find.widgetWithText(FilledButton, 'Agree');
      if (agreeButton.evaluate().isNotEmpty) {
        await tester.tap(agreeButton);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      // If notification permission dialog appeared, decline it
      final notNowButton = find.text('Not now');
      if (notNowButton.evaluate().isNotEmpty) {
        await tester.tap(notNowButton);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      // Complete the in-flight insertion
      insertCompleter.complete();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Exactly one task was inserted
      expect(dao.insertedTasks.length, 1);
      expect(dao.insertedTasks.first.url, 'https://cdn.example.com/video_720.mp4');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PBUX-011: optional notification preference write failure does not block download',
    (tester) async {
      final dao = _TrackingDao();

      await pumpPickerModal(
        tester,
        dao: dao,
        notificationService: _FakeNotificationService(allowed: false),
        notificationNotifierOverride: _FailingNotificationNotifier.new,
      );

      final downloadButtonFinder = find.widgetWithText(FilledButton, 'Download');
      await tester.tap(downloadButtonFinder);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      // If copyright consent dialog appeared, agree to it
      final agreeButton = find.widgetWithText(FilledButton, 'Agree');
      if (agreeButton.evaluate().isNotEmpty) {
        await tester.tap(agreeButton);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      // If notification permission dialog appeared, decline it
      final notNowButton = find.text('Not now');
      if (notNowButton.evaluate().isNotEmpty) {
        await tester.tap(notNowButton);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Download still succeeds despite notification failure
      expect(dao.insertedTasks.length, 1);
      expect(dao.insertedTasks.first.url, 'https://cdn.example.com/video_720.mp4');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PBUX-010: Play operation maintains in-flight state and rejects direct callback re-entry until downstream completes',
    (tester) async {
      final dao = _TrackingDao();
      final sheetKey = GlobalKey<QualityPickerSheetState>();
      Completer<void>? activeCompleter = Completer<void>();
      var downstreamCallCount = 0;
      ExtractFormat? capturedFormat;

      await pumpPickerModal(
        tester,
        dao: dao,
        sheetKey: sheetKey,
        onPlay: (context, format) async {
          downstreamCallCount++;
          capturedFormat = format;
          if (activeCompleter != null) {
            await activeCompleter.future;
          }
        },
      );

      const format = ExtractFormat(
        quality: '720p',
        ext: 'mp4',
        url: 'https://cdn.example.com/video_720.mp4',
        size: 50,
      );

      final playButtonFinder = find.widgetWithText(OutlinedButton, 'Play');
      expect(playButtonFinder, findsOneWidget);
      expect(sheetKey.currentState!.isPlayingForTesting, isFalse);

      // 1. Start first Play operation with a controllable/pending downstream Future
      await tester.tap(playButtonFinder);
      await tester.pump();

      expect(downstreamCallCount, 1);
      expect(capturedFormat?.quality, '720p');
      expect(sheetKey.currentState!.isPlayingForTesting, isTrue);

      // Button is disabled in UI while in-flight
      final disabledButton = tester.widget<OutlinedButton>(playButtonFinder);
      expect(disabledButton.onPressed, isNull);

      // 2. Invoke the Play method/pipeline a second time directly while the first Future is still pending
      final rejectedPlayFuture = sheetKey.currentState!.playDirectlyForTesting(format);
      await tester.pump();
      await rejectedPlayFuture;

      // 3. Assert that the downstream player/navigation operation has been invoked exactly once
      expect(downstreamCallCount, 1);
      expect(sheetKey.currentState!.isPlayingForTesting, isTrue);

      // 4. Complete the first downstream Future
      activeCompleter.complete();
      await tester.pump();

      // 5. Verify _isPlaying/operation state is released
      expect(sheetKey.currentState!.isPlayingForTesting, isFalse);
      final reenabledButton = tester.widget<OutlinedButton>(playButtonFinder);
      expect(reenabledButton.onPressed, isNotNull);

      // 6. Invoke Play again
      activeCompleter = Completer<void>();
      final secondPlayFuture = sheetKey.currentState!.playDirectlyForTesting(format);
      await tester.pump();

      // 7. Assert that a legitimate new Play operation is now allowed
      expect(downstreamCallCount, 2);
      expect(sheetKey.currentState!.isPlayingForTesting, isTrue);

      // Clean up second operation
      activeCompleter.complete();
      await tester.pump();
      await secondPlayFuture;
      expect(sheetKey.currentState!.isPlayingForTesting, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PBUX-010: rapid repeated taps on Play trigger only one player navigation',
    (tester) async {
      final dao = _TrackingDao();
      var playerBuildCount = 0;

      await pumpPickerModal(
        tester,
        dao: dao,
        playerBuilder: (_, url, title, _) {
          playerBuildCount++;
          return Scaffold(body: Text('Player: $title'));
        },
      );

      final playButtonFinder = find.widgetWithText(OutlinedButton, 'Play');
      expect(playButtonFinder, findsOneWidget);

      // Rapidly tap Play multiple times
      await tester.tap(playButtonFinder);
      await tester.tap(playButtonFinder, warnIfMissed: false);
      await tester.pump();
      await tester.pumpAndSettle();

      // Exactly one player route is opened
      expect(find.text('Player: Test Video'), findsOneWidget);
      expect(playerBuildCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PBUX-010: BatchDownloadSheet retains in-flight submitting state until downstream async work completes',
    (tester) async {
      final downstreamCompleter = Completer<void>();
      var submissionCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            home: Scaffold(
              body: BatchDownloadSheet(
                items: const [
                  MediaItem(url: 'https://example.com/1.mp4', type: MediaType.video),
                  MediaItem(url: 'https://example.com/2.mp4', type: MediaType.video),
                ],
                onDownload: (selected) async {
                  submissionCount++;
                  await downstreamCompleter.future;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select all items
      await tester.tap(find.text('Select all'));
      await tester.pump();

      final downloadButton = find.widgetWithText(FilledButton, 'Download (2)');
      expect(downloadButton, findsOneWidget);

      // First tap starts submission
      await tester.tap(downloadButton);
      await tester.pump();

      expect(submissionCount, 1);
      // Button is disabled with progress indicator while downstream async work is pending
      final inFlightButton = tester.widget<FilledButton>(downloadButton);
      expect(inFlightButton.onPressed, isNull);

      // Second tap while downstream is pending is ignored
      await tester.tap(downloadButton, warnIfMissed: false);
      await tester.pump();
      expect(submissionCount, 1);

      // Complete downstream work
      downstreamCompleter.complete();
      await tester.pump();
      await tester.pumpAndSettle();
    },
  );

  test(
    'PBUX-010: Task identity invariant: duplicate task ID is rejected and original task survives unchanged',
    () async {
      final dao = _TrackingDao();
      final container = ProviderContainer(
        overrides: [
          downloadDaoProvider.overrideWithValue(dao),
          subscriptionProvider.overrideWith(_FreeSubscriptionNotifier.new),
          wifiOnlyDownloadProvider.overrideWith(_WifiOnlyDisabledNotifier.new),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(downloadsListProvider.notifier);
      final taskOriginal = DownloadTask(
        id: 'task_fixed_id',
        url: 'https://example.com/original.mp4',
        title: 'Original Title',
      );
      final taskColliding = DownloadTask(
        id: 'task_fixed_id',
        url: 'https://example.com/colliding.mp4',
        title: 'Colliding Title',
      );

      // Add first task
      await notifier.add(taskOriginal);
      expect(container.read(downloadsListProvider).length, 1);
      expect(container.read(downloadsListProvider).first.title, 'Original Title');
      expect(dao.insertedTasks.length, 1);
      expect(dao.insertedTasks.first.title, 'Original Title');

      // Attempting to add task with duplicate ID throws and rejects
      expect(() => notifier.add(taskColliding), throwsA(isA<StateError>()));

      // Invariant: original task in state and in DAO survives 100% unchanged
      expect(container.read(downloadsListProvider).length, 1);
      expect(container.read(downloadsListProvider).first.title, 'Original Title');
      expect(container.read(downloadsListProvider).first.url, 'https://example.com/original.mp4');
      expect(dao.insertedTasks.length, 1);
      expect(dao.insertedTasks.first.title, 'Original Title');
      expect(dao.insertedTasks.first.url, 'https://example.com/original.mp4');
    },
  );

  test(
    'PBUX-010: TaskIdGenerator generates unique, non-colliding IDs across rapid successive single and batch calls',
    () {
      final generatedIds = <String>{};
      const singleCount = 100;
      for (var i = 0; i < singleCount; i++) {
        final id = TaskIdGenerator.generateId();
        expect(generatedIds.add(id), isTrue, reason: 'Duplicate single ID: $id');
      }

      const batchCount = 50;
      final batchIds = TaskIdGenerator.generateBatchIds(batchCount);
      expect(batchIds.length, batchCount);
      for (final id in batchIds) {
        expect(generatedIds.add(id), isTrue, reason: 'Duplicate batch ID: $id');
      }
      expect(generatedIds.length, singleCount + batchCount);
    },
  );

  testWidgets(
    'PBUX-011: delayed asynchronous copyright consent read is properly awaited without premature download start',
    (tester) async {
      final dao = _TrackingDao();
      final consentCompleter = Completer<String>();

      SettingsService.testReadOverride = (filename) => consentCompleter.future;

      await pumpPickerModal(tester, dao: dao);

      final downloadButtonFinder = find.widgetWithText(FilledButton, 'Download');
      await tester.tap(downloadButtonFinder);
      await tester.pump();

      // Button is disabled in submitting state
      final inFlightButton = tester.widget<FilledButton>(downloadButtonFinder);
      expect(inFlightButton.onPressed, isNull);

      // Download has NOT started yet while consent read is pending
      expect(dao.insertedTasks, isEmpty);

      // Resolve consent read asynchronously
      consentCompleter.complete('true');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Download starts only after consent has resolved
      expect(dao.insertedTasks.length, 1);
      expect(dao.insertedTasks.first.url, 'https://cdn.example.com/video_720.mp4');
    },
  );

  testWidgets(
    'PBUX-011: consent read I/O failure surfaces error feedback with retry action and does not queue download',
    (tester) async {
      final dao = _TrackingDao();
      SettingsService.testReadOverride = (filename) async {
        throw const FileSystemException('Corrupted disk storage');
      };

      await pumpPickerModal(tester, dao: dao);

      final downloadButtonFinder = find.widgetWithText(FilledButton, 'Download');
      await tester.tap(downloadButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify operationFailed SnackBar is shown with Retry action
      expect(
        find.text('The operation could not be completed. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      // No download task was inserted
      expect(dao.insertedTasks, isEmpty);

      // Button is re-enabled so the user can retry
      final button = tester.widget<FilledButton>(downloadButtonFinder);
      expect(button.onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PBUX-011: missing or malformed stored consent prompts user for copyright consent dialog',
    (tester) async {
      final dao = _TrackingDao();

      // Case A: Missing consent file
      SettingsService.testReadOverride = (filename) async {
        throw const PathNotFoundException('file', OSError('Not found', 2));
      };

      await pumpPickerModal(tester, dao: dao);
      final downloadButtonFinder = find.widgetWithText(FilledButton, 'Download');
      await tester.tap(downloadButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Copyright confirmation dialog is shown
      expect(find.text('Copyright Confirmation'), findsOneWidget);
      expect(find.text('Agree'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);

      // Decline it
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(dao.insertedTasks, isEmpty);

      // Case B: Malformed consent content (not 'true')
      SettingsService.testReadOverride = (filename) async => 'unrecognized_content';

      await tester.tap(downloadButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Copyright confirmation dialog is shown again
      expect(find.text('Copyright Confirmation'), findsOneWidget);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(dao.insertedTasks, isEmpty);
    },
  );

  testWidgets(
    'PBUX-009: QualityPickerSheet waits for entitlement and pass hydration before gating and retries on load failure',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'subscription_state_v2': '{"videoProPasses":1}',
      });
      final dao = _TrackingDao();
      final failedFirst = Completer<CustomerInfo>();
      final gateway = _HydrationPurchaseGateway(failedFirst.future);
      final container = ProviderContainer(
        overrides: [
          downloadDaoProvider.overrideWithValue(dao),
          wifiOnlyDownloadProvider.overrideWith(_WifiOnlyDisabledNotifier.new),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
          purchaseServiceProvider.overrideWith(
            (ref) => PurchaseService(ref, gateway: gateway),
          ),
        ],
      );
      addTearDown(container.dispose);

      unawaited(
        container.read(purchaseServiceProvider).initialize().catchError((Object _) {}),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            home: Scaffold(
              body: QualityPickerSheet(
                formats: const [
                  ExtractFormat(
                    quality: '2160p',
                    ext: 'mp4',
                    url: 'https://cdn.example.com/video_4k.mp4',
                    isAuthoritative: true,
                    size: 120,
                  ),
                ],
                videoTitle: '4K Clip',
                siteName: 'Example',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('PRO'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Download'), findsNothing);

      gateway.customerInfoFuture = Future.value(_freeCustomerInfo());
      failedFirst.completeError(Exception('transient billing outage'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(OutlinedButton, 'Try again'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Try again'));
      await tester.pumpAndSettle();

      expect(gateway.getCustomerInfoCalls, 2);
      expect(find.widgetWithText(FilledButton, 'Download'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Download'));
      await tester.pumpAndSettle();

      expect(dao.insertedTasks, hasLength(1));
      expect(dao.insertedTasks.first.hasOneVideoProAccess, isTrue);
    },
  );
}
