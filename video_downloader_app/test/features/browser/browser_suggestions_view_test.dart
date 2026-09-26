import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'browser suggestions localize, scale, and select the exact item',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? selected;
      final scheme = ColorScheme.fromSeed(seedColor: Colors.orange);

      Widget buildView(List<String> suggestions) {
        return MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: scheme),
            home: Scaffold(
              body: BrowserSuggestionsView(
                suggestions: suggestions,
                onSelected: (value) => selected = value,
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildView(const ['cats', 'long search phrase']));

      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == scheme.surface,
        ),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('Search for or open cats'));
      expect(selected, 'cats');

      await tester.pumpWidget(buildView(const []));
      expect(find.text('Type to search…'), findsOneWidget);
      expect(find.text('Nhập để tìm kiếm...'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
