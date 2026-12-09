import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/features/browser/history_screen.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/downloads/downloads_screen.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/services/review_service.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

import '../helpers/pump_app.dart';

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

class _TestDownloadsNotifier extends DownloadsListNotifier {
  _TestDownloadsNotifier(this.initialTasks);
  final List<DownloadTask> initialTasks;
  final List<String> pausedIds = [];
  final List<String> resumedIds = [];

  @override
  List<DownloadTask> build() => initialTasks;

  @override
  Future<DownloadActionResult> pause(String id) async {
    pausedIds.add(id);
    return const DownloadActionResult.success();
  }

  @override
  Future<DownloadActionResult> resume(String id) async {
    resumedIds.add(id);
    return const DownloadActionResult.success();
  }

  @override
  Future<ClearCompletedDownloadsResult> clearCompleted() async {
    final completed = state
        .where((t) => t.status.value == DownloadStatus.completed)
        .length;
    state = state
        .where((t) => t.status.value != DownloadStatus.completed)
        .toList();
    return ClearCompletedDownloadsResult(clearedCount: completed);
  }
}

class _EmptyHistoryNotifier extends HistoryNotifier {
  @override
  Future<List<BrowserHistoryItem>> build() async => const [];
}

class _MemoryOnboardingNotifier extends OnboardingCompletedNotifier {
  @override
  FutureOr<bool> build() => false;
}

class _MemoryAnalyticsNotifier extends AnalyticsEnabledNotifier {
  @override
  bool build() => false;
}

class _FakeConnectivity extends ConnectivityPlatform {
  final _ctrl = StreamController<List<ConnectivityResult>>.broadcast();
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.mobile,
  ];
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _ctrl.stream;
  Future<void> dispose() => _ctrl.close();
}

class _FakeDao extends DownloadDao {
  @override
  Future<List<DownloadTask>> getAll() async => const [];
  @override
  Future<void> insert(DownloadTask task) async {}
  @override
  Future<void> update(
    String id,
    double progress,
    String status, {
    String? filePath,
    String? errorMessage,
  }) async {}
  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {}
  @override
  Future<void> delete(String id) async {}
}

class _FakeNotification implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _WifiOnlyOn extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => true;
}

class _FixedEnglishLocale extends LocaleNotifier {
  @override
  Locale build() => const Locale('en');
}

class _FakeInAppReview implements InAppReview {
  bool available = false;
  int requestCalls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> requestReview() async {
    requestCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MemoryVaultCreds implements VaultCredentialStorage {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ClipboardService.hasVideoUrl accepts only http/https URLs with host', () {
    expect(ClipboardService.hasVideoUrl('https://example.com/v.mp4'), isTrue);
    expect(ClipboardService.hasVideoUrl('http://cdn.example.com/v.mp4'), isTrue);
    expect(ClipboardService.hasVideoUrl('ftp://example.com/v.mp4'), isFalse);
    expect(ClipboardService.hasVideoUrl('file:///storage/emulated/0/v.mp4'), isFalse);
    expect(ClipboardService.hasVideoUrl('mailto:test@example.com'), isFalse);
    expect(ClipboardService.hasVideoUrl('javascript:alert(1)'), isFalse);
  });

  testWidgets('Dark Mode BrowserAddressBarView uses onSurface text and >=48dp clear target', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'https://example.com/watch');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrowserAddressBarView(
            isStartPage: false,
            isEditingUrl: true,
            isAdBlockActiveForPage: true,
            blockedCount: 2,
            tabCount: 1,
            displayTitle: 'Example Video',
            isLoading: false,
            urlController: controller,
            onBack: () {},
            onHome: () {},
            onAddressTap: () {},
            onUrlChanged: (_) {},
            onSubmitted: (_) {},
            onEditingComplete: () {},
            onShowTabs: () {},
            onShowMenu: () {},
          ),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.color, AppTheme.dark.colorScheme.onSurface);
    final clearSize = tester.getSize(
      find.byKey(const ValueKey('browser-address-clear')),
    );
    expect(clearSize.width, greaterThanOrEqualTo(48));
    expect(clearSize.height, greaterThanOrEqualTo(48));
  });

  testWidgets('Dark Mode OnboardingScreen renders readable onSurface typography', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(
            _MemoryOnboardingNotifier.new,
          ),
          analyticsEnabledProvider.overrideWith(_MemoryAnalyticsNotifier.new),
          downloadsListProvider.overrideWith(() => _TestDownloadsNotifier([])),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pump();

    final titleWidget = tester.widget<Text>(find.text('Smart Web Browsing'));
    expect(titleWidget.style?.color, AppTheme.dark.colorScheme.onSurface);
  });

  testWidgets('DownloadItem menu offers Pause/Resume/Retry and Clear completed works', (
    tester,
  ) async {
    final running = DownloadTask(
      id: 'run-1',
      url: 'https://example.com/1.mp4',
      title: 'Running Clip',
      progress: 45,
      status: DownloadStatus.running,
    );
    final paused = DownloadTask(
      id: 'pause-1',
      url: 'https://example.com/2.mp4',
      title: 'Paused Clip',
      progress: 40,
      status: DownloadStatus.paused,
    );
    final failed = DownloadTask(
      id: 'fail-1',
      url: 'https://example.com/3.mp4',
      title: 'Failed Clip',
      status: DownloadStatus.failed,
      errorMessage: 'Network lost',
    );
    final completed = DownloadTask(
      id: 'done-1',
      url: 'https://example.com/4.mp4',
      title: 'Completed Clip',
      progress: 100,
      status: DownloadStatus.completed,
    );
    final notifier = _TestDownloadsNotifier([running, paused, failed, completed]);

    await tester.pumpApp(
      const DownloadsScreen(),
      locale: const Locale('en'),
      overrides: [
        downloadsListProvider.overrideWith(() => notifier),
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();

    expect(find.text('Paused (40%)'), findsOneWidget);
    expect(find.text('Error: Network lost'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('download-pause-run-1')));
    await tester.pump();
    expect(notifier.pausedIds, ['run-1']);

    await tester.tap(find.byKey(const ValueKey('download-menu-pause-1')));
    await tester.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(notifier.resumedIds, ['pause-1']);

    await tester.tap(find.byKey(const ValueKey('download-retry-fail-1')));
    await tester.pump();
    expect(notifier.resumedIds, ['pause-1', 'fail-1']);

    final clearBtn = find.byKey(
      const ValueKey('downloads-clear-completed-button'),
    );
    await tester.scrollUntilVisible(
      clearBtn,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();
    expect(find.text('Completed Clip'), findsNothing);
    expect(find.text('Running Clip'), findsOneWidget);
  });

  testWidgets('Completed image DownloadTask opens image preview dialog instead of PlayerScreen', (
    tester,
  ) async {
    final tmp = Directory.systemTemp.createTempSync('audit-img-task-');
    addTearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tmp.path,
        );
    final imgFile = File('${tmp.path}${Platform.pathSeparator}photo.png')
      ..writeAsBytesSync([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ]);
    final imageTask = DownloadTask(
      id: 'img-1',
      url: 'https://example.com/photo.png',
      title: 'Sample Image',
      progress: 100,
      status: DownloadStatus.completed,
      mediaType: DownloadMediaType.image,
      filePath: imgFile.path,
    );
    final notifier = _TestDownloadsNotifier([imageTask]);

    await tester.pumpApp(
      const DownloadsScreen(),
      locale: const Locale('en'),
      overrides: [
        downloadsListProvider.overrideWith(() => notifier),
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();

    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('download-menu-img-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('View image'), findsOneWidget);
    await tester.tap(find.text('View image'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('FilesScreen renders local FileImage thumbnail, search/sort/multiselect, and empty CTA switches tab', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('audit-files-');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => root.path,
        );

    final emptyContainer = ProviderContainer(
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    addTearDown(emptyContainer.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: emptyContainer,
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    emptyContainer.read(tabIndexProvider.notifier).setIndex(2);
    await tester.tap(find.byKey(const ValueKey('library-empty-browse')));
    await tester.pump();
    expect(emptyContainer.read(tabIndexProvider), 0);

    // Non-empty with local PNG thumbnail + Search + Multi-select
    final pngBytes = <int>[
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ];
    final thumbFile = File('${root.path}${Platform.pathSeparator}thumb.png')
      ..writeAsBytesSync(pngBytes);
    File('${root.path}${Platform.pathSeparator}alpha.mp4').writeAsBytesSync([
      1,
      2,
      3,
    ]);
    File('${root.path}${Platform.pathSeparator}beta.mp4').writeAsBytesSync([
      1,
      2,
      3,
      4,
    ]);

    await tester.pumpApp(
      FilesScreen(
        key: const ValueKey('files-non-empty-test'),
        loadDirectories: () async => [root],
        thumbnailPathFor: (path) async =>
            path.endsWith('alpha.mp4') ? thumbFile.path : null,
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final fileImages = tester
        .widgetList<Image>(find.byType(Image))
        .where((img) {
          final provider = img.image is ResizeImage
              ? (img.image as ResizeImage).imageProvider
              : img.image;
          return provider is FileImage;
        })
        .toList();
    expect(fileImages, isNotEmpty);

    await tester.tap(find.byKey(const ValueKey('library-search-toggle')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('library-search-field')),
      'beta',
    );
    await tester.pump();
    expect(find.text('beta.mp4'), findsOneWidget);
    expect(find.text('alpha.mp4'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('library-search-toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('library-select-button')));
    await tester.pump();
    expect(find.byKey(const ValueKey('library-bulk-delete')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-bulk-vault')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-bulk-playlist')), findsOneWidget);
  });

  testWidgets('BookmarksScreenView search filters items and HistoryScreen empty CTA switches tab', (
    tester,
  ) async {
    final now = DateTime(2026);
    await tester.pumpApp(
      BookmarksScreenView(
        bookmarks: AsyncData([
          BookmarkItem(
            id: '1',
            title: 'Flutter Docs',
            url: 'https://flutter.dev',
            createdAt: now,
          ),
          BookmarkItem(
            id: '2',
            title: 'Dart Packages',
            url: 'https://pub.dev',
            createdAt: now,
          ),
        ]),
        currentFolderId: null,
        isNestedFolder: false,
        onBackFolder: () {},
        onCreateFolder: () {},
        onOpenItem: (_) {},
        onShowItemActions: (_) {},
      ),
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const ValueKey('bookmarks-search-toggle')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('bookmarks-search-field')),
      'Dart',
    );
    await tester.pump();
    expect(find.text('Dart Packages'), findsOneWidget);
    expect(find.text('Flutter Docs'), findsNothing);

    final historyContainer = ProviderContainer(
      overrides: [historyProvider.overrideWith(_EmptyHistoryNotifier.new)],
    );
    addTearDown(historyContainer.dispose);
    historyContainer.read(tabIndexProvider.notifier).setIndex(1);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: historyContainer,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history-empty-browse')));
    await tester.pump();
    expect(historyContainer.read(tabIndexProvider), 0);
  });

  testWidgets('VaultScreen hides .enc extension in list tiles', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final security = VaultSecurityService.instance..resetForTesting();
    final access = VaultAccessController.instance..lock();
    VaultService.credentialStorageOverride = _MemoryVaultCreds();
    addTearDown(() {
      security.resetForTesting();
      access.lock();
      VaultService.resetCredentialStorageForTesting();
    });
    await VaultService.initializePin('1234');
    await access.authenticatePin('1234');

    final tmpDir = Directory.systemTemp.createTempSync('vault-enc-test-');
    addTearDown(() {
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    });
    final encFile = File('${tmpDir.path}${Platform.pathSeparator}secret.mp4.enc')
      ..writeAsBytesSync([1, 2, 3]);

    await tester.pumpApp(
      VaultScreen(loadVaultFilesOverride: () async => [encFile]),
      locale: const Locale('en'),
    );
    await tester.pump();
    expect(find.text('secret.mp4'), findsOneWidget);
    expect(find.text('secret.mp4.enc'), findsNothing);
  });

  testWidgets('VaultScreen empty state shows Library CTA', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final security = VaultSecurityService.instance..resetForTesting();
    final access = VaultAccessController.instance..lock();
    VaultService.credentialStorageOverride = _MemoryVaultCreds();
    addTearDown(() {
      security.resetForTesting();
      access.lock();
      VaultService.resetCredentialStorageForTesting();
    });
    await VaultService.initializePin('1234');
    await access.authenticatePin('1234');

    await tester.pumpApp(
      VaultScreen(loadVaultFilesOverride: () async => const []),
      locale: const Locale('en'),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('vault-empty-library')), findsOneWidget);
  });

  test('ReviewService retries review request when available on >= 2nd download', () async {
    SharedPreferences.setMockInitialValues({});
    final fakeReview = _FakeInAppReview();
    ReviewService.setInAppReviewForTesting(fakeReview);

    await ReviewService.requestReviewIfNeeded();
    await ReviewService.requestReviewIfNeeded();
    expect(fakeReview.requestCalls, 0);

    fakeReview.available = true;
    await ReviewService.requestReviewIfNeeded();
    expect(fakeReview.requestCalls, 1);

    await ReviewService.requestReviewIfNeeded();
    expect(fakeReview.requestCalls, 1);
  });

  test('DownloadsListNotifier localizes waiting-for-wifi status in English locale', () async {
    SharedPreferences.setMockInitialValues({});
    final connectivity = _FakeConnectivity();
    ConnectivityPlatform.instance = connectivity;
    addTearDown(connectivity.dispose);

    final container = ProviderContainer(
      overrides: [
        downloadDaoProvider.overrideWithValue(_FakeDao()),
        notificationServiceProvider.overrideWithValue(_FakeNotification()),
        wifiOnlyDownloadProvider.overrideWith(_WifiOnlyOn.new),
        persistentNotificationEnabledProvider.overrideWith(
          () => PersistentNotificationNotifier(),
        ),
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
        localeProvider.overrideWith(_FixedEnglishLocale.new),
      ],
    );
    addTearDown(container.dispose);

    await container.read(wifiOnlyDownloadProvider.future);
    await Future<void>.delayed(Duration.zero);
    await container
        .read(downloadsListProvider.notifier)
        .add(
          DownloadTask(
            id: 'en-wifi-1',
            url: 'https://example.com/v.mp4',
            title: 'English Wifi Test',
          ),
        );
    await Future<void>.delayed(Duration.zero);

    final task = container.read(downloadsListProvider).single;
    expect(task.isWaitingForWifi, isTrue);
    expect(task.speed.value, 'Waiting for Wi-Fi');
  });
}
