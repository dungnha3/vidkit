import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/help_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  testWidgets('presents the localized guide as a progressive walkthrough', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routes: {
            '/paste-download': (_) => const Scaffold(body: Text('paste-route')),
          },
          home: const HelpScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open the video page'), findsOneWidget);
    expect(find.text('Let VidKit detect media'), findsNothing);
    expect(find.byKey(const Key('guide-artwork')), findsOneWidget);
    final artwork = tester.widget<Material>(
      find.byKey(const Key('guide-artwork')),
    );
    final shape = artwork.shape! as RoundedRectangleBorder;
    expect(
      shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      UiRadius.large,
    );
    expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (var step = 1; step < 5; step++) {
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Preview, then download'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Done'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Paste link'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Paste link'));
    await tester.pumpAndSettle();
    expect(find.text('paste-route'), findsOneWidget);
  });
}
