import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';

ProviderContainer _makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('PBUX-005 Multi-Tab Retention & Controller Resolution', () {
    test('addTab sets activeTabId and resets webViewControllerProvider to null', () {
      final container = _makeContainer();
      final tabsNotifier = container.read(tabsProvider.notifier);

      // Add first tab
      tabsNotifier.addTab('https://site1.com');
      final firstTabId = container.read(tabsProvider).first.id;
      expect(container.read(activeTabIdProvider), firstTabId);

      // Add blank new tab
      tabsNotifier.addTab('about:blank');
      final secondTabId = container.read(tabsProvider).last.id;
      expect(container.read(activeTabIdProvider), secondTabId);
      // Ensure webViewControllerProvider is null for the new tab
      expect(container.read(webViewControllerProvider), isNull);
    });

    test('closeTab synchronizes webViewControllerProvider to remaining tab', () {
      final container = _makeContainer();
      final tabsNotifier = container.read(tabsProvider.notifier);

      tabsNotifier.addTab('https://site1.com');
      final tab1 = container.read(tabsProvider).first.id;

      tabsNotifier.addTab('https://site2.com');
      final tab2 = container.read(tabsProvider).last.id;
      expect(container.read(activeTabIdProvider), tab2);

      // Close active tab2 -> tab1 becomes active
      tabsNotifier.closeTab(tab2);
      expect(container.read(activeTabIdProvider), tab1);

      // Close last remaining tab -> activeTab and controller become null
      tabsNotifier.closeTab(tab1);
      expect(container.read(activeTabIdProvider), isNull);
      expect(container.read(webViewControllerProvider), isNull);
    });

    test('setActiveTab switches active tab and synchronizes controller', () {
      final container = _makeContainer();
      final tabsNotifier = container.read(tabsProvider.notifier);

      tabsNotifier.addTab('https://site1.com');
      final tab1 = container.read(tabsProvider).first.id;

      tabsNotifier.addTab('https://site2.com');
      final tab2 = container.read(tabsProvider).last.id;
      expect(container.read(activeTabIdProvider), tab2);

      // Switch back to tab 1
      tabsNotifier.setActiveTab(tab1);
      expect(container.read(activeTabIdProvider), tab1);
      expect(container.read(webViewControllerProvider), isNull);
    });

    test('clearController clears controller reference on tab disposal', () {
      final container = _makeContainer();
      final tabsNotifier = container.read(tabsProvider.notifier);

      tabsNotifier.addTab('https://site1.com');
      final tab1 = container.read(tabsProvider).first.id;

      tabsNotifier.clearController(tab1);
      expect(tabsNotifier.getController(tab1), isNull);
    });

    testWidgets('IndexedStack renders independent children with ValueKeys for multiple tabs', (
      tester,
    ) async {
      final container = _makeContainer();
      final tabsNotifier = container.read(tabsProvider.notifier);

      tabsNotifier.addTab('https://flutter.dev');
      tabsNotifier.addTab('https://dart.dev');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, child) {
                  final tabs = ref.watch(tabsProvider);
                  final activeTabId = ref.watch(activeTabIdProvider);
                  return IndexedStack(
                    index: tabs
                        .indexWhere((t) => t.id == activeTabId)
                        .clamp(0, tabs.length - 1),
                    children: [
                      for (final tab in tabs)
                        KeyedSubtree(
                          key: ValueKey(tab.id),
                          child: Text('Content for ${tab.url}'),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      final tabs = container.read(tabsProvider);
      expect(tabs.length, 2);
      // Active tab (tab 2) is onstage and visible
      expect(find.byKey(ValueKey(tabs[1].id)), findsOneWidget);
      expect(find.text('Content for https://dart.dev'), findsOneWidget);

      // Inactive tab (tab 1) is retained in the element tree offstage
      expect(find.byKey(ValueKey(tabs[0].id), skipOffstage: false), findsOneWidget);

      // Switch active tab to tab 1
      tabsNotifier.setActiveTab(tabs[0].id);
      await tester.pump();

      // Tab 1 is now onstage and visible
      expect(find.byKey(ValueKey(tabs[0].id)), findsOneWidget);
      expect(find.text('Content for https://flutter.dev'), findsOneWidget);

      // Tab 2 is still retained in the element tree offstage
      expect(find.byKey(ValueKey(tabs[1].id), skipOffstage: false), findsOneWidget);
    });

    test('Reopening URL updates active tab URL in tabsProvider', () {
      final container = _makeContainer();
      final tabsNotifier = container.read(tabsProvider.notifier);

      // Tab 1 is active on about:blank
      tabsNotifier.addTab('about:blank');
      final activeTabId = container.read(activeTabIdProvider);
      expect(activeTabId, isNotNull);

      // Simulate history/bookmark reopening into active tab
      const targetUrl = 'https://example.org/reopened';
      tabsNotifier.updateUrl(activeTabId!, targetUrl);

      final tab = container.read(tabsProvider).firstWhere((t) => t.id == activeTabId);
      expect(tab.url, targetUrl);
    });
  });
}
