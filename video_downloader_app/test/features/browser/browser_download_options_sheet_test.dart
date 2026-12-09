import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/browser_cookie_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class _LoadedProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(
    isPro: true,
    proAccessType: ProAccessType.recurring,
    isEntitlementLoaded: true,
  );
}

void main() {
  testWidgets(
    'download options localize, scale, and route every available action',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? selectedMedia;
      var pasteOpens = 0;
      var batchOpens = 0;
      final scheme = ColorScheme.fromSeed(seedColor: Colors.teal);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: scheme),
            home: Scaffold(
              body: BrowserDownloadOptionsSheet(
                currentUrl: 'https://example.com/watch',
                detectedMedia: const ['https://cdn.example.com/video.mp4'],
                onDetectedMedia: (url) => selectedMedia = url,
                onPasteLink: () => pasteOpens++,
                onBatchGrabber: () => batchOpens++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Choose quality'), findsNWidgets(2));
      expect(find.text('1 video detected'), findsOneWidget);
      expect(find.text('Batch Grabber'), findsOneWidget);
      expect(find.text('Grab all media on this page'), findsOneWidget);
      expect(find.text('Chọn chất lượng'), findsNothing);
      expect(tester.takeException(), isNull);
      final sheetMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(BrowserDownloadOptionsSheet),
              matching: find.byType(Material),
            )
            .first,
      );
      final sheetShape = sheetMaterial.shape! as RoundedRectangleBorder;
      final sheetRadius = sheetShape.borderRadius as BorderRadius;
      expect(sheetRadius.topLeft.x, UiRadius.overlay);

      await tester.tap(find.widgetWithText(FilledButton, 'Choose quality'));
      expect(selectedMedia, 'https://cdn.example.com/video.mp4');

      await tester.ensureVisible(find.bySemanticsLabel('Paste link'));
      await tester.tap(find.bySemanticsLabel('Paste link'));
      expect(pasteOpens, 1);

      await tester.ensureVisible(find.bySemanticsLabel('Batch Grabber'));
      await tester.tap(find.bySemanticsLabel('Batch Grabber'));
      expect(batchOpens, 1);
    },
  );

  testWidgets(
    'PBUX-007: selecting detected media dismisses download options before quality picker and returns directly to Browser',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(400, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          subscriptionProvider.overrideWith(_LoadedProSubscriptionNotifier.new),
          browserCookieServiceProvider.overrideWithValue(
            BrowserCookieService(loadCookiesForUrl: (_) async => const []),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(tabsProvider.notifier).addTab('about:blank');
      final tabId = container.read(tabsProvider).first.id;
      final added = container.read(detectedMediaProvider.notifier).add(
        tabId: tabId,
        url: 'https://cdn.example.com/video.mp4',
      );
      expect(added, isTrue);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            home: const BrowserScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DetectedMediaDownloadButton));
      await tester.pumpAndSettle();
      expect(find.byType(BrowserDownloadOptionsSheet), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Choose quality'));
      await tester.pumpAndSettle();

      expect(find.byType(BrowserDownloadOptionsSheet), findsNothing);
      expect(find.byType(QualityPickerSheet), findsOneWidget);

      Navigator.of(tester.element(find.byType(QualityPickerSheet))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(QualityPickerSheet), findsNothing);
      expect(find.byType(BrowserDownloadOptionsSheet), findsNothing);
      expect(find.byType(BrowserScreen), findsOneWidget);
    },
  );
}
