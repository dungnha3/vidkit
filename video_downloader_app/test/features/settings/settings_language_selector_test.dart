import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'language selector localizes, scrolls at 200% text, and returns selection',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const surfaceColor = Color(0xFFF6F0E9);
      final colorScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF385F9D),
      ).copyWith(surface: surfaceColor);
      Locale? selectedLocale;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: colorScheme),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: SettingsLanguageSelectorSheet(
                currentLocale: const Locale('en'),
                onSelected: (locale) => selectedLocale = locale,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choose language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Tiếng Việt'), findsOneWidget);
      expect(find.text('Español'), findsOneWidget);
      expect(find.text('Chọn ngôn ngữ'), findsNothing);
      expect(find.byIcon(Icons.check), findsOneWidget);

      final surface = tester.widget<Material>(
        find.byKey(const Key('settings-language-selector-surface')),
      );
      expect(surface.color, surfaceColor);

      await tester.tap(find.text('Español'));
      await tester.pump();

      expect(selectedLocale, const Locale('es'));
      expect(tester.takeException(), isNull);
    },
  );
}
