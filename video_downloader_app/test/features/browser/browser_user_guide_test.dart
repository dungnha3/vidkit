import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';

void main() {
  testWidgets(
    'browser user guide is localized, themed, and scrolls at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const surfaceColor = Color(0xFFFAF0E6);
      final colorScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF315C8C),
      ).copyWith(surface: surfaceColor);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: colorScheme),
          home: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(body: BrowserUserGuideSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('User guide'), findsOneWidget);
      expect(
        find.text('Learn the browser, privacy, and download essentials'),
        findsOneWidget,
      );
      expect(find.text('Adblocker'), findsOneWidget);
      expect(find.text('Vault'), findsOneWidget);
      expect(find.text('Browse and download'), findsOneWidget);
      expect(find.textContaining('Chặn quảng cáo'), findsNothing);
      expect(find.textContaining('Kho bảo mật'), findsNothing);

      final surface = tester.widget<Material>(
        find.byKey(const Key('browser-user-guide-surface')),
      );
      expect(surface.color, surfaceColor);
      final shape = surface.shape! as RoundedRectangleBorder;
      expect(
        shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
        UiRadius.overlay,
      );

      await tester.tap(find.text('Adblocker'));
      await tester.pumpAndSettle();
      expect(find.text('Turn protection on or off'), findsOneWidget);
      expect(find.text('Check protection on a page'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Vault'), 150);
      await tester.tap(find.text('Vault'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Move private files to Vault'),
        150,
      );
      expect(find.text('Move private files to Vault'), findsOneWidget);
      expect(find.text('Set up a decoy PIN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('browser user guide teaches the real browser-first flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(child: BrowserDownloadGuideSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Browse and download'));
    await tester.pumpAndSettle();

    expect(find.text('Open the video page'), findsOneWidget);
    expect(find.text('Let VidKit detect media'), findsOneWidget);
    expect(find.text('Choose and download'), findsOneWidget);
    expect(find.text('Paste a shared link'), findsOneWidget);
    expect(find.text('Preview, then download'), findsOneWidget);
    expect(find.text('Download queue'), findsOneWidget);
    expect(find.textContaining('up to 3 files at once'), findsOneWidget);
    expect(find.textContaining('red "Download"'), findsNothing);
    expect(find.textContaining('Dán link và bấm Tải về'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Paste Link guide no longer promises instant download', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FeatureGuideDialog(
              guideSet: FeatureGuidesData.pasteLinkGuide(
                AppLocalizations.of(context)!,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dán liên kết đã chia sẻ'), findsOneWidget);
    expect(find.textContaining('tải tức thì'), findsNothing);

    await tester.tap(find.text('Tiếp theo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('chờ trang xem trước'), findsOneWidget);
  });
}
