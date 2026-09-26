import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets('quick links localize, scale, and open the selected site', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? openedUrl;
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
              child: BrowserQuickLinksSection(
                onOpenUrl: (url) => openedUrl = url,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Quick links'), findsOneWidget);
    expect(find.text('Lối tắt'), findsNothing);
    expect(find.bySemanticsLabel('Facebook'), findsOneWidget);
    expect(find.text('TikTok'), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (final name in const [
      'Facebook',
      'Instagram',
      'WhatsApp',
      'TikTok',
      'Twitter',
      'Dailymotion',
      'Vimeo',
      'Tubidy',
    ]) {
      final tile = tester.widget<Material>(
        find.byKey(ValueKey('browser-quick-link-$name')),
      );
      expect(tile.color, scheme.surface);
    }
    expect(
      tester.getSize(find.bySemanticsLabel('Facebook')).height,
      greaterThanOrEqualTo(48),
    );
    final longestLabel = tester.widget<Text>(find.text('Dailymotion'));
    expect(longestLabel.maxLines, 2);
    expect(longestLabel.overflow, TextOverflow.ellipsis);

    await tester.tap(find.bySemanticsLabel('Facebook'));
    expect(openedUrl, 'https://facebook.com');
  });
}
