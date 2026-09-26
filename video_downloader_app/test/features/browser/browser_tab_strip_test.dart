import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/models/tab_instance.dart';

void main() {
  testWidgets('browser tab strip localizes actions and routes tab callbacks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 400);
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
            body: BrowserTabStripView(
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

    expect(find.text('Tab paused to save memory'), findsOneWidget);
    expect(find.byTooltip('Add new tab'), findsOneWidget);
    expect(find.byTooltip('Close tab'), findsNWidgets(2));
    expect(find.text('Tab đang tạm dừng'), findsNothing);
    expect(tester.takeException(), isNull);

    final strip = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(BrowserTabStripView),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(strip.color, scheme.surfaceContainer);
    expect(
      tester.getSize(find.byTooltip('Add new tab')).height,
      greaterThanOrEqualTo(48),
    );
    for (final closeButton in find.byTooltip('Close tab').evaluate()) {
      expect(
        tester.getSize(find.byWidget(closeButton.widget)).height,
        greaterThanOrEqualTo(48),
      );
    }
    final selectedCloseIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byTooltip('Close tab').first,
        matching: find.byIcon(Icons.close),
      ),
    );
    expect(selectedCloseIcon.color, scheme.onPrimaryContainer);

    await tester.tap(find.text('News'));
    expect(selectedTab, 'active');

    await tester.ensureVisible(find.byTooltip('Close tab').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Close tab').last);
    expect(closedTab, 'paused');

    await tester.tap(find.byTooltip('Add new tab'));
    expect(addedTabs, 1);
  });
}
