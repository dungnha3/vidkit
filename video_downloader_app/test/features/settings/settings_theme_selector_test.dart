import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'theme selector localizes, adapts at 200% text, and changes theme mode',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const surfaceColor = Color(0xFFF4EEE8);
      final colorScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF345D9D),
      ).copyWith(surface: surfaceColor);
      var selectedMode = ThemeMode.system;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: colorScheme),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => SettingsThemeSelector(
                  themeMode: selectedMode,
                  onChanged: (mode) => setState(() => selectedMode = mode),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Theme'), findsOneWidget);
      expect(
        find.text('Follow your device appearance automatically'),
        findsOneWidget,
      );
      expect(find.text('System'), findsNWidgets(2));
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Giao diện'), findsNothing);

      final selector = tester.widget<Container>(
        find.byKey(const Key('settings-theme-selector')),
      );
      final decoration = selector.decoration! as BoxDecoration;
      expect(decoration.color, surfaceColor);
      expect(
        tester.getSize(find.byKey(const Key('theme-option-dark'))).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(selectedMode, ThemeMode.dark);
      expect(tester.takeException(), isNull);
    },
  );
}
