import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/providers/tabs_provider.dart';

void main() {
  group('TabsNotifier', () {
    test('starts with empty list', () {
      final container = ProviderContainer();
      expect(container.read(tabsProvider), isEmpty);
      container.dispose();
    });

    test('addTab adds a new tab', () {
      final container = ProviderContainer();
      container.read(tabsProvider.notifier).addTab();
      expect(container.read(tabsProvider), hasLength(1));
      container.dispose();
    });

    test('closeTab removes the correct tab', () {
      final container = ProviderContainer();
      container.read(tabsProvider.notifier).addTab();
      container.read(tabsProvider.notifier).addTab();
      final id = container.read(tabsProvider).first.id;
      container.read(tabsProvider.notifier).closeTab(id);
      expect(container.read(tabsProvider), hasLength(1));
      container.dispose();
    });
  });
}
