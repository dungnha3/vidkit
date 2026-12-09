import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/downloads/downloads_screen.dart';
import 'package:video_downloader_app/features/downloads/paste_and_download_screen.dart';
import 'package:video_downloader_app/features/downloads/paste_link_controller.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';

class _FixedDownloadsNotifier extends DownloadsListNotifier {
  _FixedDownloadsNotifier(this.tasks);
  final List<DownloadTask> tasks;

  @override
  List<DownloadTask> build() => tasks;
}

class _LoadedFreeSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(
    isPro: false,
    isEntitlementLoaded: true,
  );
}

class _NoopAnalyticsEnabledNotifier extends AnalyticsEnabledNotifier {
  @override
  bool build() => false;

  @override
  Future<void> toggle(bool value) async => state = value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Authoritative DOM video dimensions', () {
    test('maps landscape and portrait dimensions to standard quality labels', () {
      expect(DetectedMediaReplayContext.qualityFromDimensions(3840, 2160), '2160p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(2560, 1440), '1440p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(1920, 1080), '1080p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(1080, 1920), '1080p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(720, 1280), '720p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(854, 480), '480p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(640, 360), '360p');
      expect(DetectedMediaReplayContext.qualityFromDimensions(0, 0), isNull);
      expect(DetectedMediaReplayContext.qualityFromDimensions(null, 720), isNull);
    });

    test('PasteLinkController upgrades intercepted URL to authoritative once DOM dims arrive', () {
      final controller = PasteLinkController()
        ..beginPage('https://example.com/watch');
      const url = 'https://cdn.example.com/video.mp4';

      controller.addMediaUrl(url);
      expect(controller.formats.single.isAuthoritative, isFalse);
      expect(FeatureGate.isProVideoFormat(controller.formats.single), isTrue);

      controller.addMediaUrl(url, videoWidth: 1280, videoHeight: 720);
      final updated = controller.formats.single;
      expect(updated.quality, '720p');
      expect(updated.isAuthoritative, isTrue);
      expect(FeatureGate.isProVideoFormat(updated), isFalse);

      // Genuine 4K remains gated for Pro even with authoritative metadata.
      controller.addMediaUrl(url, videoWidth: 3840, videoHeight: 2160);
      final ultraHd = controller.formats.single;
      expect(ultraHd.quality, '2160p');
      expect(ultraHd.isAuthoritative, isTrue);
      expect(FeatureGate.isProVideoFormat(ultraHd), isTrue);
      controller.dispose();
    });
  });

  group('PasteAndDownload clipboard privacy & guide ordering', () {
    void mockClipboard(String text) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.getData') {
              return <String, dynamic>{'text': text};
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });
    }

    testWidgets('never auto-pastes non-URL secrets or blocked YouTube links', (
      tester,
    ) async {
      final docs = Directory.systemTemp.createTempSync('paste-privacy-');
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
      // Mark guide already shown so test isolates clipboard behavior cleanly.
      File('${docs.path}/.feature_guide_paste_link_v2').writeAsStringSync('true');

      mockClipboard('OTP 928174');
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PasteAndDownloadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );

      mockClipboard('https://www.youtube.com/watch?v=dQw4w9WgXcQ');
      await tester.pumpWidget(
        const ProviderScope(
          key: ValueKey('yt-paste-test'),
          child: MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PasteAndDownloadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );
    });

    testWidgets('auto-pastes valid HTTP URL without overlapping first-time guide', (
      tester,
    ) async {
      final docs = Directory.systemTemp.createTempSync('paste-auto-');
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

      mockClipboard('https://cdn.example.com/clip.mp4');
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PasteAndDownloadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'https://cdn.example.com/clip.mp4',
      );
      expect(find.byType(FeatureGuideDialog), findsNothing);
    });
  });

  group('Audio route mode & QualityPickerSheet root player', () {
    test('onGenerateAppRoute passes String and Map preferAudio arguments cleanly', () {
      final routeA =
          onGenerateAppRoute(
                const RouteSettings(
                  name: '/paste-download',
                  arguments: 'https://example.com/v',
                ),
              )
              as MaterialPageRoute<dynamic>;
      final routeB =
          onGenerateAppRoute(
                const RouteSettings(
                  name: '/paste-download',
                  arguments: {'url': 'https://example.com/a', 'preferAudio': true},
                ),
              )
              as MaterialPageRoute<dynamic>;

      expect(routeA.settings.name, '/paste-download');
      expect(routeB.settings.name, '/paste-download');
    });

    testWidgets('initialTabIndex opens Audio tab and playDirectly uses rootNavigator', (
      tester,
    ) async {
      final nestedNavKey = GlobalKey<NavigatorState>();
      var pushedToRoot = false;
      final format = const ExtractFormat(
        quality: '720p',
        isAuthoritative: true,
        ext: 'mp4',
        url: 'https://cdn.example.com/clip.mp4',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(
              _LoadedFreeSubscriptionNotifier.new,
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Navigator(
                key: nestedNavKey,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (innerContext) => Builder(
                    builder: (_) => Center(
                      child: FilledButton(
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: innerContext,
                            useRootNavigator: false,
                            builder: (_) => QualityPickerSheet(
                              formats: [format],
                              siteName: 'example.com',
                              initialTabIndex: 1,
                              playerBuilder: (_, url, title, headers) {
                                pushedToRoot = true;
                                return const Scaffold(
                                  body: Text('Root Player Surface'),
                                );
                              },
                            ),
                          );
                        },
                        child: const Text('Open Picker'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();

      // Audio tab is active immediately: audio option card is rendered.
      expect(find.byKey(const ValueKey('quality-option-audio-0')), findsOneWidget);

      final state = tester.state<QualityPickerSheetState>(
        find.byType(QualityPickerSheet),
      );
      final playFuture = state.playDirectlyForTesting(format);
      await tester.pumpAndSettle();

      expect(pushedToRoot, isTrue);
      expect(find.text('Root Player Surface'), findsOneWidget);
      expect(nestedNavKey.currentState?.canPop(), isFalse);

      Navigator.of(tester.element(find.text('Root Player Surface'))).pop();
      await tester.pumpAndSettle();
      await playFuture;
    });
  });

  group('Downloads filters & Settings save-location reset', () {
    testWidgets('filters Image tasks and jumps to Files Library tab', (
      tester,
    ) async {
      final imageTask = DownloadTask(
        id: 'img-1',
        url: 'https://example.com/photo.jpg',
        title: 'Photo Cover',
        status: DownloadStatus.completed,
        mediaType: DownloadMediaType.image,
      );
      final videoTask = DownloadTask(
        id: 'vid-1',
        url: 'https://example.com/video.mp4',
        title: 'Clip Video',
        status: DownloadStatus.completed,
        mediaType: DownloadMediaType.video,
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsListProvider.overrideWith(
              () => _FixedDownloadsNotifier([imageTask, videoTask]),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(
                locale: Locale('en'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: DownloadsScreen(),
              );
            },
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('downloads-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('downloads-filter-image')));
      await tester.pumpAndSettle();

      expect(find.text('Photo Cover'), findsOneWidget);
      expect(find.text('Clip Video'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('downloads-open-library-action')));
      await tester.pump();
      expect(container.read(tabIndexProvider), 2);
    });

    testWidgets('SettingsScreen exposes and executes custom save-location reset', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      PackageInfo.setMockInitialValues(
        appName: 'VidKit',
        packageName: 'com.nltdstudio.vidkit',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );
      final docs = Directory.systemTemp.createTempSync('settings-reset-');
      addTearDown(() {
        try {
          if (docs.existsSync()) docs.deleteSync(recursive: true);
        } catch (_) {}
      });
      final prevReadOverride = SettingsService.testReadOverride;
      final prevWriteOverride = SettingsService.testWriteOverride;
      final prevStore = downloadFileStore;
      AdService.testPrivacyOptionsRequiredOverride = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async {
              if (call.method == 'getExternalStorageDirectories') {
                return <String>[docs.path];
              }
              return docs.path;
            },
          );
      var customDirValue = docs.path;
      SettingsService.testReadOverride = (filename) async {
        if (filename == '.custom_download_dir') return customDirValue;
        return '';
      };
      SettingsService.testWriteOverride = (filename, content) async {
        if (filename == '.custom_download_dir') {
          customDirValue = content;
        }
      };
      downloadFileStore = DownloadFileStore(
        isAndroid: false,
        loadCustomDirectory: SettingsService.getCustomDownloadDir,
        loadExternalDirectory: () async => docs,
        loadDocumentsDirectory: () async => docs,
        loadPublicDirectory: () async => docs,
        publishPublicFile: (File file, dynamic _) async => file,
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              null,
            );
        AdService.testPrivacyOptionsRequiredOverride = null;
        SettingsService.testReadOverride = prevReadOverride;
        SettingsService.testWriteOverride = prevWriteOverride;
        downloadFileStore = prevStore;
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsEnabledProvider.overrideWith(
              _NoopAnalyticsEnabledNotifier.new,
            ),
            downloadsListProvider.overrideWith(
              () => _FixedDownloadsNotifier(const []),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();

      final saveLocationTitle = find.text('File save location');
      for (var i = 0; i < 30 && saveLocationTitle.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      expect(saveLocationTitle, findsOneWidget);

      final resetFinder = find.byKey(
        const ValueKey('settings-save-location-reset'),
      );
      expect(resetFinder, findsOneWidget);
      await tester.ensureVisible(resetFinder);
      await tester.pump();

      await tester.tap(resetFinder);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();

      expect(await SettingsService.getCustomDownloadDir(), isNull);
      expect(resetFinder, findsNothing);
    });
  });
}
