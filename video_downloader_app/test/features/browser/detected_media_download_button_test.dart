import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets('detected-media action uses the selected locale and opens', (
    tester,
  ) async {
    var opens = 0;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          floatingActionButton: DetectedMediaDownloadButton(
            onPressed: () => opens++,
          ),
        ),
      ),
    );

    expect(find.byTooltip('Download detected video'), findsOneWidget);
    expect(find.bySemanticsLabel('Download detected video'), findsOneWidget);
    expect(find.byTooltip('Tải video đã phát hiện'), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    expect(opens, 1);
  });

  testWidgets('detected-media action expands to another supported locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          floatingActionButton: DetectedMediaDownloadButton(onPressed: () {}),
        ),
      ),
    );

    expect(find.byTooltip('Descargar video detectado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
