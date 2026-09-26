// =============================================================================
// tabs_provider_test.dart — VGV Standard
//
// Tests written from PRODUCT SPEC for TabsNotifier:
// - addTab creates tab with unique auto-incremented ID
// - closeTab removes tab and auto-assigns active tab
// - closing the active tab transfers focus to the LAST remaining tab
// - closing a non-active tab does not change active tab
// - closing the only tab leaves activeTab null
// - suspendBackgroundTabs suspends oldest inactive tab
// - restoreTab un-suspends a tab
// =============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';

ProviderContainer _makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose); // VGV: always teardown
  return container;
}

void main() {
  group('TabsNotifier', () {
    // ────────────────────────────────────────────
    // Initial state
    // ────────────────────────────────────────────
    group('initial state', () {
      test('starts with an empty tab list', () {
        // Arrange
        final container = _makeContainer();
        // Act + Assert
        expect(container.read(tabsProvider), isEmpty);
      });

      test('starts with no active tab', () {
        final container = _makeContainer();
        expect(container.read(activeTabIdProvider), isNull);
      });
    });

    // ────────────────────────────────────────────
    // addTab()
    // ────────────────────────────────────────────
    group('addTab()', () {
      test('adds one tab to an empty list', () {
        // Arrange
        final container = _makeContainer();

        // Act
        container.read(tabsProvider.notifier).addTab();

        // Assert
        expect(container.read(tabsProvider), hasLength(1));
      });

      test('new tab automatically becomes the active tab', () {
        // Arrange
        final container = _makeContainer();

        // Act
        container.read(tabsProvider.notifier).addTab();
        final newId = container.read(tabsProvider).first.id;

        // Assert — spec: new tab is focused immediately
        expect(container.read(activeTabIdProvider), newId);
      });

      test('generates unique IDs for each new tab', () {
        // Arrange
        final container = _makeContainer();

        // Act
        container.read(tabsProvider.notifier).addTab();
        container.read(tabsProvider.notifier).addTab();
        container.read(tabsProvider.notifier).addTab();

        // Assert — no duplicate IDs
        final ids = container.read(tabsProvider).map((t) => t.id).toList();
        expect(ids.toSet().length, 3);
      });

      test('adds tab with provided URL', () {
        // Arrange
        final container = _makeContainer();
        const url = 'https://example.com/video';

        // Act
        container.read(tabsProvider.notifier).addTab(url);

        // Assert
        expect(container.read(tabsProvider).first.url, url);
      });

      test('preserves existing tabs when adding a new one', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://first.com');

        // Act
        container.read(tabsProvider.notifier).addTab('https://second.com');

        // Assert
        expect(container.read(tabsProvider), hasLength(2));
        expect(container.read(tabsProvider).first.url, 'https://first.com');
      });
    });

    // ────────────────────────────────────────────
    // closeTab()
    // ────────────────────────────────────────────
    group('closeTab()', () {
      test('removes the specified tab from the list', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab();
        container.read(tabsProvider.notifier).addTab();
        final idToClose = container.read(tabsProvider).first.id;

        // Act
        container.read(tabsProvider.notifier).closeTab(idToClose);

        // Assert
        final ids = container.read(tabsProvider).map((t) => t.id).toList();
        expect(ids, isNot(contains(idToClose)));
        expect(container.read(tabsProvider), hasLength(1));
      });

      test(
        'closing the active tab transfers focus to the last remaining tab',
        () {
          // Arrange — add two tabs, second is active
          final container = _makeContainer();
          container.read(tabsProvider.notifier).addTab('https://first.com');
          container.read(tabsProvider.notifier).addTab('https://second.com');
          final activeId = container.read(activeTabIdProvider);

          // Act — close the active (second) tab
          container.read(tabsProvider.notifier).closeTab(activeId!);

          // Assert — focus moves to the remaining tab
          final remainingId = container.read(tabsProvider).last.id;
          expect(container.read(activeTabIdProvider), remainingId);
        },
      );

      test('closing a non-active tab does NOT change the active tab', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://first.com');
        container.read(tabsProvider.notifier).addTab('https://second.com');
        final activeId = container.read(activeTabIdProvider);
        final firstId = container.read(tabsProvider).first.id;

        // Act — close the non-active (first) tab
        container.read(tabsProvider.notifier).closeTab(firstId);

        // Assert — active stays unchanged
        expect(container.read(activeTabIdProvider), activeId);
      });

      test('closing the only tab leaves activeTab null', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab();
        final id = container.read(tabsProvider).first.id;

        // Act
        container.read(tabsProvider.notifier).closeTab(id);

        // Assert — spec: no tabs left, no active tab
        expect(container.read(tabsProvider), isEmpty);
        expect(container.read(activeTabIdProvider), isNull);
      });

      test('closing a tab discards media detected for that tab', () {
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://first.com');
        container.read(tabsProvider.notifier).addTab('https://second.com');
        final firstId = container.read(tabsProvider).first.id;
        container
            .read(detectedMediaProvider.notifier)
            .add(tabId: firstId, url: 'https://cdn.example.com/video.mp4');

        container.read(tabsProvider.notifier).closeTab(firstId);

        expect(container.read(detectedMediaProvider), isNot(contains(firstId)));
      });
    });

    // ────────────────────────────────────────────
    // updateUrl() / updateTitle()
    // ────────────────────────────────────────────
    group('updateUrl()', () {
      test('updates the URL of the specified tab without affecting others', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://old.com');
        container.read(tabsProvider.notifier).addTab('https://other.com');
        final id = container.read(tabsProvider).first.id;

        // Act
        container.read(tabsProvider.notifier).updateUrl(id, 'https://new.com');

        // Assert
        final tab = container.read(tabsProvider).firstWhere((t) => t.id == id);
        final other = container.read(tabsProvider).last;
        expect(tab.url, 'https://new.com');
        expect(other.url, 'https://other.com'); // untouched
      });
    });

    group('updateTitle()', () {
      test('sets the title of the specified tab', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab();
        final id = container.read(tabsProvider).first.id;

        // Act
        container.read(tabsProvider.notifier).updateTitle(id, 'My Page Title');

        // Assert
        final tab = container.read(tabsProvider).first;
        expect(tab.title, 'My Page Title');
      });
    });

    // ────────────────────────────────────────────
    // setActiveTab()
    // ────────────────────────────────────────────
    group('setActiveTab()', () {
      test('changes the active tab to the specified ID', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://first.com');
        container.read(tabsProvider.notifier).addTab('https://second.com');
        final firstId = container.read(tabsProvider).first.id;

        // Act — switch back to the first tab
        container.read(tabsProvider.notifier).setActiveTab(firstId);

        // Assert
        expect(container.read(activeTabIdProvider), firstId);
      });

      test('activating a suspended tab un-suspends it', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://a.com');
        container.read(tabsProvider.notifier).addTab('https://b.com');
        final firstId = container.read(tabsProvider).first.id;

        // Manually suspend the first tab
        container.read(tabsProvider.notifier).suspendBackgroundTabs();

        // Act — activate the suspended tab
        container.read(tabsProvider.notifier).setActiveTab(firstId);

        // Assert — isSuspended must be false after activation
        final tab = container
            .read(tabsProvider)
            .firstWhere((t) => t.id == firstId);
        expect(tab.isSuspended, isFalse);
      });
    });

    // ────────────────────────────────────────────
    // suspendBackgroundTabs()
    // ────────────────────────────────────────────
    group('suspendBackgroundTabs()', () {
      test('suspends the oldest inactive tab', () {
        // Arrange — add 3 tabs; the last is active
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://oldest.com');
        container.read(tabsProvider.notifier).addTab('https://middle.com');
        container
            .read(tabsProvider.notifier)
            .addTab('https://newest.com'); // active

        // Act
        container.read(tabsProvider.notifier).suspendBackgroundTabs();

        // Assert — oldest inactive tab should be suspended
        final oldest = container.read(tabsProvider).first;
        expect(oldest.isSuspended, isTrue);
      });

      test('never suspends the currently active tab', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://bg.com');
        container.read(tabsProvider.notifier).addTab('https://active.com');
        final activeId = container.read(activeTabIdProvider)!;

        // Act
        container.read(tabsProvider.notifier).suspendBackgroundTabs();

        // Assert — active tab must NOT be suspended
        final activeTab = container
            .read(tabsProvider)
            .firstWhere((t) => t.id == activeId);
        expect(activeTab.isSuspended, isFalse);
      });

      test('does nothing when there is only one tab', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://only.com');

        // Act
        container.read(tabsProvider.notifier).suspendBackgroundTabs();

        // Assert — no tabs should be suspended
        final allSuspended = container
            .read(tabsProvider)
            .where((t) => t.isSuspended);
        expect(allSuspended, isEmpty);
      });
    });

    // ────────────────────────────────────────────
    // restoreTab()
    // ────────────────────────────────────────────
    group('restoreTab()', () {
      test('marks a suspended tab as active and updates lastUsed', () {
        // Arrange
        final container = _makeContainer();
        container.read(tabsProvider.notifier).addTab('https://bg.com');
        container.read(tabsProvider.notifier).addTab('https://fg.com');
        container.read(tabsProvider.notifier).suspendBackgroundTabs();
        final suspendedId = container
            .read(tabsProvider)
            .firstWhere((t) => t.isSuspended)
            .id;
        final before = DateTime.now();

        // Act
        container.read(tabsProvider.notifier).restoreTab(suspendedId);

        // Assert
        final tab = container
            .read(tabsProvider)
            .firstWhere((t) => t.id == suspendedId);
        expect(tab.isSuspended, isFalse);
        expect(tab.lastUsed.isAfter(before) || tab.lastUsed == before, isTrue);
      });
    });
  });
}
