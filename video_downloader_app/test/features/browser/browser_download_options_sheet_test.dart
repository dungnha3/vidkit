import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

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
}
