import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  testWidgets('browser tools localize, scale, and route available actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var browseOpens = 0;
    var pasteOpens = 0;
    var audioOpens = 0;
    final scheme = ColorScheme.fromSeed(seedColor: Colors.orange);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: Scaffold(
            body: SingleChildScrollView(
              child: BrowserToolsSection(
                onBrowse: () => browseOpens++,
                onPasteLink: () => pasteOpens++,
                onDownloadAudio: () => audioOpens++,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Tools'), findsOneWidget);
    expect(find.text('Download audio'), findsOneWidget);
    expect(find.text('Extract MP3'), findsOneWidget);
    expect(find.text('Compress video'), findsOneWidget);
    expect(find.text('Reduce file size'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Công cụ'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Material && widget.color == VidKitColors.navy,
      ),
      findsNWidgets(4),
    );
    for (final label in [
      'Browse and download',
      'Paste link',
      'Download audio',
      'Compress video',
    ]) {
      final text = tester.widget<Text>(find.text(label));
      expect(text.maxLines, isNull, reason: '$label should be allowed to wrap');
      expect(text.overflow, isNull, reason: '$label should not be clipped');
    }

    await tester.tap(find.bySemanticsLabel('Browse and download'));
    await tester.tap(find.bySemanticsLabel('Paste link'));
    final audioAction = find.bySemanticsLabel('Download audio');
    await tester.ensureVisible(audioAction);
    await tester.tap(audioAction);
    expect(browseOpens, 1);
    expect(pasteOpens, 1);
    expect(audioOpens, 1);
  });
}
