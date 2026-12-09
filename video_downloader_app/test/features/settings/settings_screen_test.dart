import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_settings_provider.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/main.dart' show registerBundledFontLicenses;
import 'package:video_downloader_app/services/browser_cache_service.dart';
import 'package:video_downloader_app/services/browser_cookie_service.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import 'package:video_downloader_app/widgets/app_logo.dart';
import 'package:video_downloader_app/widgets/flat_ui.dart';

import '../../helpers/pump_app.dart';

class _AnalyticsDisabledNotifier extends AnalyticsEnabledNotifier {
  var toggleCalls = 0;
  bool? lastValue;

  @override
  bool build() => false;

  @override
  Future<void> toggle(bool value) async {
    toggleCalls++;
    lastValue = value;
    state = value;
  }
}

class _FixedLocaleNotifier extends LocaleNotifier {
  @override
  Locale build() => const Locale('vi');
}

class _FixedEnglishLocaleNotifier extends LocaleNotifier {
  @override
  Locale build() => const Locale('en');
}

class _MemoryClipboardSniffingNotifier extends ClipboardSniffingNotifier {
  @override
  bool build() => true;

  @override
  Future<void> toggle(bool value) async => state = value;
}

class _MemoryAdBlockerEnabledNotifier extends AdBlockerEnabledNotifier {
  @override
  bool build() => true;

  @override
  Future<void> toggle(bool value) async => state = value;
}

class _FakeBrowserCacheService extends BrowserCacheService {
  int calls = 0;
  bool shouldFail = false;

  @override
  Future<void> clear() async {
    calls++;
    if (shouldFail) throw StateError('Cache unavailable');
  }
}

class _SettingsHistoryNotifier extends HistoryNotifier {
  var clearCalls = 0;
  var failNextClear = false;

  @override
  Future<List<BrowserHistoryItem>> build() async => [
    BrowserHistoryItem(
      id: 'visited-page',
      title: 'Visited page',
      url: 'https://example.com/visited',
    ),
  ];

  @override
  Future<void> clear() async {
    clearCalls++;
    if (failNextClear) {
      failNextClear = false;
      throw StateError('Storage unavailable');
    }
    state = const AsyncData([]);
  }
}

class _FakeBrowserCookieService extends BrowserCookieService {
  int calls = 0;
  bool failNextClear = false;

  @override
  Future<void> clear() async {
    calls++;
    if (failNextClear) {
      failNextClear = false;
      throw StateError('Cookie store unavailable');
    }
  }
}

class _FakeBatteryOptimizationService extends BatteryOptimizationService {
  _FakeBatteryOptimizationService(this.result)
    : super(
        isPlatformSupported: () => true,
        readIsIgnoringOptimizations: () async => false,
        openBatterySettings: () async {},
      );

  final BatteryOptimizationAction result;
  var calls = 0;

  @override
  Future<BatteryOptimizationAction> openSettingsIfNeeded() async {
    calls++;
    return result;
  }
}

class _NoFailedDownloadsNotifier extends DownloadsListNotifier {
  var clearCompletedCalls = 0;

  @override
  List<DownloadTask> build() => const [];

  @override
  Future<RetryFailedDownloadsResult> retryAllFailed() async {
    return const RetryFailedDownloadsResult();
  }

  @override
  Future<ClearCompletedDownloadsResult> clearCompleted() async {
    clearCompletedCalls++;
    return const ClearCompletedDownloadsResult();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'VidKit',
      packageName: 'com.example.vidkit',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => '.',
        );
  });

  testWidgets(
    'settings chrome localizes and follows the active theme at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const onSurfaceColor = Color(0xFF231F20);
      final colorScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF315E9C),
      ).copyWith(onSurface: onSurfaceColor);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(
              _AnalyticsDisabledNotifier.new,
            ),
            localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: colorScheme),
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.byKey(const Key('settings-surface-list')), findsOneWidget);
      expect(
        find.byKey(const Key('settings-subscription-card')),
        findsOneWidget,
      );
      expect(find.text('THEME'), findsOneWidget);
      expect(find.byType(AppLogo), findsNothing);
      expect(find.text('Cài đặt'), findsNothing);
      expect(find.text('Trợ giúp & giới thiệu'), findsNothing);

      final backIconContext = tester.element(find.byIcon(Icons.arrow_back));
      expect(IconTheme.of(backIconContext).color, onSurfaceColor);
      expect(
        tester.getSize(find.byTooltip('Back')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('settings rows preserve their user-facing descriptions', (
    tester,
  ) async {
    await tester.pumpApp(
      const SettingsScreen(),
      locale: const Locale('en'),
      overrides: [
        analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
        localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
      ],
    );
    await tester.pump();

    for (var i = 0; i < 8; i++) {
      if (find
          .text('Detect media on a page, then choose what to save')
          .evaluate()
          .isNotEmpty) {
        break;
      }
      await tester.drag(find.byType(Scrollable), const Offset(0, -300));
      await tester.pump();
    }

    expect(
      find.text('Detect media on a page, then choose what to save'),
      findsOneWidget,
    );
  });

  testWidgets(
    'app information localizes at 200% text and opens the license page',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(
              _AnalyticsDisabledNotifier.new,
            ),
            localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 12; i++) {
        if (find.byIcon(Icons.code).evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('App version'), findsOneWidget);
      expect(find.text('1.0.0 (1)'), findsOneWidget);
      expect(find.text('Open-source licenses'), findsOneWidget);
      expect(find.text('View third-party libraries'), findsOneWidget);
      expect(find.text('Phiên bản ứng dụng'), findsNothing);
      expect(find.text('Giấy phép mã nguồn mở'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Open-source licenses'));
      await tester.pump();
      await tester.tap(find.text('Open-source licenses'));
      await tester.pumpAndSettle();

      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('VidKit - Video Downloader & Tool'), findsWidgets);
      expect(find.textContaining('1.0.0 (1)'), findsWidgets);
    },
  );

  testWidgets(
    'Vault and audio guides localize and remain operable at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const surfaceColor = Color(0xFF10141C);
      final darkScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF4D67CA),
        brightness: Brightness.dark,
      ).copyWith(surface: surfaceColor);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(
              _AnalyticsDisabledNotifier.new,
            ),
            localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: darkScheme),
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 10; i++) {
        if (find.text('Use the secure Vault').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Use the secure Vault'), findsOneWidget);
      expect(
        find.text('Protect private files with a PIN and encryption'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Use the secure Vault'));
      await tester.pump();
      await tester.tap(find.text('Use the secure Vault'));
      await tester.pumpAndSettle();

      expect(find.text('Set a Vault PIN'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      final guideSurface = tester.widget<SizedBox>(
        find.byKey(const Key('feature-guide-surface')),
      );
      expect(guideSurface.width, 380);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 6; i++) {
        if (find.text('Audio and playlists').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -220));
        await tester.pump();
      }

      expect(find.text('Audio and playlists'), findsOneWidget);
      expect(
        find.text(
          'Extract audio, play in the background, and organize playlists',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Audio and playlists'));
      await tester.pump();
      await tester.tap(find.text('Audio and playlists'));
      await tester.pumpAndSettle();

      expect(find.text('Extract audio from a video'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('feedback entry localizes and opens the real email-draft flow', (
    tester,
  ) async {
    await tester.pumpApp(
      const SettingsScreen(),
      locale: const Locale('en'),
      overrides: [
        analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
        localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
      ],
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 12; i++) {
      if (find.text('Send feedback').evaluate().isNotEmpty) break;
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump();
    }

    expect(find.text('Send feedback'), findsOneWidget);
    expect(find.text('Tell us about your experience'), findsOneWidget);
    expect(find.text('Gửi phản hồi'), findsNothing);

    await tester.ensureVisible(find.text('Send feedback'));
    await tester.tap(find.text('Send feedback'));
    await tester.pumpAndSettle();

    expect(find.text('Feedback'), findsOneWidget);
    expect(find.text('Continue in email'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'browser switches explain their behavior and stay wired at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(
              _AnalyticsDisabledNotifier.new,
            ),
            localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
            clipboardSniffingProvider.overrideWith(
              _MemoryClipboardSniffingNotifier.new,
            ),
            adBlockerEnabledProvider.overrideWith(
              _MemoryAdBlockerEnabledNotifier.new,
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 14; i++) {
        if (find.text('Clipboard link detection').evaluate().isNotEmpty) {
          break;
        }
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('BROWSER'), findsOneWidget);
      expect(find.text('Clipboard link detection'), findsOneWidget);
      expect(
        find.text('Check copied links locally when you return to VidKit'),
        findsOneWidget,
      );
      expect(find.text('Phát hiện từ bộ nhớ tạm'), findsNothing);
      expect(tester.takeException(), isNull);

      final clipboardRow = find.ancestor(
        of: find.text('Clipboard link detection'),
        matching: find.byType(FlatSetting),
      );
      final clipboardToggle = find.descendant(
        of: clipboardRow,
        matching: find.byType(FlatToggle),
      );

      await tester.ensureVisible(clipboardToggle);
      await tester.pump();
      await tester.tap(clipboardToggle);
      await tester.pump();
      expect(tester.widget<FlatToggle>(clipboardToggle).value, isFalse);

      for (var i = 0; i < 4; i++) {
        if (find.text('Adblocker').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
        await tester.pump();
      }

      expect(find.text('Adblocker'), findsOneWidget);
      expect(find.text('Block ads and trackers on websites'), findsOneWidget);
      final adBlockRow = find.ancestor(
        of: find.text('Adblocker'),
        matching: find.byType(FlatSetting),
      );
      final adBlockToggle = find.descendant(
        of: adBlockRow,
        matching: find.byType(FlatToggle),
      );
      await tester.ensureVisible(adBlockToggle);
      await tester.pump();
      await tester.tap(adBlockToggle);
      await tester.pump();

      expect(tester.widget<FlatToggle>(adBlockToggle).value, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'browser cache flow states its scope and reports success or failure',
    (tester) async {
      final cacheService = _FakeBrowserCacheService();
      await tester.pumpApp(
        const SettingsScreen(),
        locale: const Locale('en'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          browserCacheServiceProvider.overrideWithValue(cacheService),
        ],
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 14; i++) {
        if (find.text('Clear browser cache').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Clear browser cache'), findsOneWidget);
      expect(
        find.text('Remove temporary website and app data'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Clear browser cache'));
      await tester.tap(find.text('Clear browser cache'));
      await tester.pumpAndSettle();

      expect(find.text('Clear browser cache?'), findsOneWidget);
      expect(
        find.text(
          'This removes temporary website and app data. Cookies, history, bookmarks, and downloaded files are kept.',
        ),
        findsOneWidget,
      );
      expect(find.text('Dọn dẹp cache'), findsNothing);
      await tester.tap(find.text('Clear cache'));
      await tester.pumpAndSettle();

      expect(cacheService.calls, 1);
      expect(find.text('Browser cache cleared.'), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(SettingsScreen)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      cacheService.shouldFail = true;
      await tester.tap(find.text('Clear browser cache'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear cache'));
      await tester.pumpAndSettle();

      expect(cacheService.calls, 2);
      expect(find.text('The cache could not be cleared.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'history cleanup preserves other data and remains retryable at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final history = _SettingsHistoryNotifier();

      await tester.pumpApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SettingsScreen(),
        ),
        locale: const Locale('en'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          historyProvider.overrideWith(() => history),
        ],
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 24; i++) {
        if (find.text('Clear history').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Clear history'), findsOneWidget);
      expect(
        find.text('Permanently remove visited pages from this device'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Clear history'));
      await tester.tap(find.text('Clear history'));
      await tester.pumpAndSettle();

      expect(find.text('Clear all history?'), findsOneWidget);
      expect(
        find.text(
          'This permanently removes every browsing history entry from this device. Bookmarks and downloaded files are kept.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(history.clearCalls, 0);

      await tester.tap(find.text('Clear history'));
      await tester.pumpAndSettle();
      history.failNextClear = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Clear history'));
      await tester.pump();

      expect(history.clearCalls, 1);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text('The operation could not be completed. Please try again.'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Clear history'));
      await tester.pumpAndSettle();

      expect(history.clearCalls, 2);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('History cleared'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cookie cleanup warns about sign-out and remains retryable at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final cookies = _FakeBrowserCookieService();

      await tester.pumpApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SettingsScreen(),
        ),
        locale: const Locale('en'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          browserCookieServiceProvider.overrideWithValue(cookies),
        ],
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 18; i++) {
        if (find.text('Clear cookies').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Clear cookies'), findsOneWidget);
      expect(
        find.text('You may need to sign in to websites again'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Clear cookies'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear cookies'));
      await tester.pumpAndSettle();

      expect(find.text('Clear all browser cookies?'), findsOneWidget);
      expect(
        find.text(
          'This signs you out of websites in VidKit. History, bookmarks, and downloaded files are kept.',
        ),
        findsOneWidget,
      );
      expect(find.text('Xóa cookie'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(cookies.calls, 0);

      await tester.tap(find.text('Clear cookies'));
      await tester.pumpAndSettle();
      cookies.failNextClear = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Clear cookies'));
      await tester.pump();

      expect(cookies.calls, 1);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text('Cookies could not be cleared. Please try again.'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Clear cookies'));
      await tester.pumpAndSettle();

      expect(cookies.calls, 2);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Browser cookies cleared.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'download notification setting explains persisted progress and result alerts at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SettingsScreen(),
        ),
        locale: const Locale('en'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
        ],
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 22; i++) {
        if (find.text('Download notifications').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Download notifications'), findsOneWidget);
      expect(
        find.text('Show download progress and completion or failure alerts'),
        findsOneWidget,
      );
      expect(find.text('Thông báo tải xuống'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'common settings rows follow the active English locale at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SettingsScreen(),
        ),
        locale: const Locale('en'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
        ],
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 18; i++) {
        if (find.text('Set as default browser').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Set as default browser'), findsOneWidget);
      expect(find.text('Đặt làm trình duyệt mặc định'), findsNothing);

      for (var i = 0; i < 18; i++) {
        if (find.text('File save location').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('File save location'), findsOneWidget);
      expect(find.text('Vị trí lưu tệp'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'background download setting accurately opens optional Android battery settings',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final battery = _FakeBatteryOptimizationService(
        BatteryOptimizationAction.settingsOpened,
      );

      await tester.pumpApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SettingsScreen(),
        ),
        locale: const Locale('en'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          batteryOptimizationServiceProvider.overrideWithValue(battery),
        ],
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 24; i++) {
        if (find
            .text('Background download reliability')
            .evaluate()
            .isNotEmpty) {
          break;
        }
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }

      expect(find.text('Background download reliability'), findsOneWidget);
      expect(
        find.text('Review Android battery settings for long downloads'),
        findsOneWidget,
      );
      expect(find.text('Tải nền'), findsNothing);
      await tester.ensureVisible(find.text('Background download reliability'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Background download reliability'));
      await tester.pumpAndSettle();

      expect(battery.calls, 1);
      expect(
        find.text(
          'Battery settings opened. Choose VidKit if you want to allow background activity.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'does not expose a recent-sites toggle without product behavior',
    (tester) async {
      await tester.pumpApp(
        const SettingsScreen(),
        locale: const Locale('vi'),
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedLocaleNotifier.new),
        ],
      );
      await tester.pump();

      for (var i = 0; i < 8; i++) {
        if (find.text('Đặt làm trình duyệt mặc định').evaluate().isNotEmpty) {
          break;
        }
        await tester.drag(find.byType(Scrollable), const Offset(0, -400));
        await tester.pump();
      }

      expect(find.text('Đặt làm trình duyệt mặc định'), findsOneWidget);
      expect(find.text('Trang web gần đây'), findsNothing);
    },
  );

  testWidgets('does not expose a chameleon toggle without product behavior', (
    tester,
  ) async {
    await tester.pumpApp(
      const SettingsScreen(),
      locale: const Locale('vi'),
      overrides: [
        analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
        localeProvider.overrideWith(_FixedLocaleNotifier.new),
      ],
    );
    await tester.pump();

    for (var i = 0; i < 20; i++) {
      if (find.text('Chia sẻ dữ liệu chẩn đoán').evaluate().isNotEmpty) {
        break;
      }
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pump();
    }

    expect(find.text('Chia sẻ dữ liệu chẩn đoán'), findsOneWidget);
    expect(find.text('Chế độ ngụy trang'), findsNothing);
  });

  testWidgets('exposes Wi-Fi-only after download enforcement is approved', (
    tester,
  ) async {
    await tester.pumpApp(
      const SettingsScreen(),
      locale: const Locale('vi'),
      overrides: [
        analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
        localeProvider.overrideWith(_FixedLocaleNotifier.new),
      ],
    );
    await tester.pump();

    for (var i = 0; i < 10; i++) {
      if (find.text('Chỉ tải bằng Wi‑Fi').evaluate().isNotEmpty) {
        break;
      }
      await tester.drag(find.byType(Scrollable), const Offset(0, -400));
      await tester.pump();
    }

    expect(find.text('Chỉ tải bằng Wi‑Fi'), findsOneWidget);
    expect(find.text('Lưu vào thư viện thiết bị'), findsNothing);
  });

  testWidgets(
    'retry-failed row localizes and reports when there is nothing to retry',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(
              _AnalyticsDisabledNotifier.new,
            ),
            localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
            downloadsListProvider.overrideWith(_NoFailedDownloadsNotifier.new),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      for (var i = 0; i < 28; i++) {
        if (find.text('Retry failed downloads').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pump();
      }

      expect(find.text('Retry failed downloads'), findsOneWidget);
      expect(
        find.text('Put failed downloads back in the queue'),
        findsOneWidget,
      );
      expect(find.text('Tải lại tất cả tác vụ lỗi'), findsNothing);

      await tester.ensureVisible(find.text('Retry failed downloads'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry failed downloads'));
      await tester.pumpAndSettle();

      expect(
        find.text('There are no failed downloads to retry.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('clear-completed confirms record-only scope and reports no work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final downloads = _NoFailedDownloadsNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsEnabledProvider.overrideWith(_AnalyticsDisabledNotifier.new),
          localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          downloadsListProvider.overrideWith(() => downloads),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pump();

    for (var i = 0; i < 30; i++) {
      if (find.text('Clear completed download records').evaluate().isNotEmpty) {
        break;
      }
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pump();
    }

    expect(find.text('Clear completed download records'), findsOneWidget);
    expect(find.text('Downloaded files stay on this device'), findsOneWidget);
    await tester.ensureVisible(find.text('Clear completed download records'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear completed download records'));
    await tester.pumpAndSettle();

    expect(find.text('Clear completed records?'), findsOneWidget);
    expect(
      find.text(
        'This removes only completed download records from the list. Downloaded files stay on this device.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(downloads.clearCompletedCalls, 0);

    await tester.ensureVisible(find.text('Clear completed download records'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear completed download records'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear records'));
    await tester.pumpAndSettle();

    expect(downloads.clearCompletedCalls, 1);
    expect(
      find.text('There are no completed download records to clear.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'diagnostic sharing explains privacy scope and stays opt-in at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final analytics = _AnalyticsDisabledNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(() => analytics),
            localeProvider.overrideWith(_FixedEnglishLocaleNotifier.new),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      for (var i = 0; i < 34; i++) {
        if (find.text('Share diagnostic data').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pump();
      }

      expect(find.text('PRIVACY & SECURITY'), findsOneWidget);
      expect(find.text('Share diagnostic data'), findsOneWidget);
      expect(
        find.text(
          'Optional. Shares app and device information, usage events, and crash details with Google Firebase.',
        ),
        findsOneWidget,
      );
      expect(analytics.lastValue, isNull);

      await tester.ensureVisible(find.byType(FlatToggle));
      await tester.pump();
      await tester.tap(find.byType(FlatToggle));
      await tester.pump();

      expect(analytics.toggleCalls, 1);
      expect(analytics.lastValue, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  test('bundled font OFL licenses are registered in LicenseRegistry', () async {
    registerBundledFontLicenses();
    final packages = <String>{};
    await for (final entry in LicenseRegistry.licenses) {
      packages.addAll(entry.packages);
    }
    expect(packages, containsAll(['Inter', 'JetBrains Mono', 'Sora']));
  });
}
