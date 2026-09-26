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
    expect(find.text('TikTok'), findsOneWidget);
    expect(tester.takeException(), isNull);
    
    for (final name in const [
      'Facebook',
      'Instagram',
      'Threads',
      'TikTok',
      'X (Twitter)',
      'Dailymotion',
      'Vimeo',
      'Tubidy',
    ]) {
      expect(find.text(name), findsOneWidget);
    }
    
    final facebookGesture = find.ancestor(
      of: find.text('Facebook'),
      matching: find.byType(GestureDetector),
    ).first;

    expect(
      tester.getSize(facebookGesture).height,
      greaterThanOrEqualTo(48),
    );
    
    final longestLabel = tester.widget<Text>(find.text('Dailymotion'));
    expect(longestLabel.maxLines, 1);
    expect(longestLabel.overflow, TextOverflow.ellipsis);

    await tester.tap(facebookGesture);
    expect(openedUrl, 'https://facebook.com');
  });
}

