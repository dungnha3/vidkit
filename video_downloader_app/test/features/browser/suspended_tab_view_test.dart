import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets('suspended tab recovery uses theme and survives 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var reloads = 0;
    final scheme = ColorScheme.fromSeed(seedColor: Colors.orange);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: SuspendedTabView(onReload: () => reloads++),
        ),
      ),
    );

    expect(find.text('Tab paused to save memory'), findsOneWidget);
    expect(find.text('Tap to automatically reload page'), findsOneWidget);
    expect(find.bySemanticsLabel('Reload page'), findsOneWidget);
    final recoverySurface = find.descendant(
      of: find.byType(SuspendedTabView),
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(recoverySurface).color, scheme.surface);
    expect(find.widgetWithText(FilledButton, 'Reload page'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Reload page'));
    expect(reloads, 1);
  });

  testWidgets('suspended tab recovery uses the selected locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SuspendedTabView(onReload: () {}),
      ),
    );

    expect(find.text('Pestaña en pausa para ahorrar memoria'), findsOneWidget);
    expect(
      find.text('Toca para recargar la página automáticamente'),
      findsOneWidget,
    );
    expect(find.text('Recargar la página'), findsOneWidget);
    expect(find.text('Tab paused to save memory'), findsNothing);
  });
}
