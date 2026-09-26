import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/models/tab_instance.dart';

void main() {
  testWidgets('tab manager localizes state and routes management actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? selectedTab;
    String? closedTab;
    var addedTabs = 0;
    final scheme = ColorScheme.fromSeed(seedColor: Colors.orange);
    final tabs = [
      TabInstance(id: 'active', title: 'News'),
      TabInstance(id: 'paused', title: 'Video', isSuspended: true),
    ];

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: Scaffold(
            body: BrowserTabManagerSheetView(
              tabs: tabs,
              activeTabId: 'active',
              onSelectTab: (id) => selectedTab = id,
              onCloseTab: (id) => closedTab = id,
              onAddTab: () => addedTabs++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Tabs'), findsOneWidget);
    expect(find.text('Tab paused to save memory'), findsOneWidget);
    expect(find.byTooltip('Add new tab'), findsOneWidget);
    expect(find.byTooltip('Close tab'), findsNWidgets(2));
    expect(find.text('Tab Manager UI'), findsNothing);
    expect(tester.takeException(), isNull);

    final surface = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(BrowserTabManagerSheetView),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(surface.color, scheme.surface);
    expect(tester.widget<Text>(find.text('Tabs')).maxLines, isNull);
    final selectedCloseIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byTooltip('Close tab').first,
        matching: find.byIcon(Icons.close),
      ),
    );
    expect(selectedCloseIcon.color, scheme.onPrimaryContainer);

    await tester.tap(find.text('News'));
    expect(selectedTab, 'active');

    await tester.tap(find.byTooltip('Close tab').last);
    expect(closedTab, 'paused');

    await tester.tap(find.byTooltip('Add new tab'));
    expect(addedTabs, 1);
  });

  testWidgets('tab manager gives an add action when no tabs are open', (
    tester,
  ) async {
    var addedTabs = 0;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrowserTabManagerSheetView(
            tabs: const [],
            activeTabId: null,
            onSelectTab: (_) {},
            onCloseTab: (_) {},
            onAddTab: () => addedTabs++,
          ),
        ),
      ),
    );

    expect(find.text('No open tabs'), findsOneWidget);
    expect(find.byTooltip('Close tab'), findsNothing);
    expect(find.byTooltip('Add new tab'), findsOneWidget);

    await tester.tap(find.byTooltip('Add new tab'));
    expect(addedTabs, 1);
  });
}
