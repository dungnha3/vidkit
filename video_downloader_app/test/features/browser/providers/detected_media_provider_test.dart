import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';

ProviderContainer _makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('DetectedMediaNotifier', () {
    test('keeps detected media isolated by browser tab', () {
      final container = _makeContainer();
      final notifier = container.read(detectedMediaProvider.notifier);

      notifier
        ..add(tabId: 'tab-a', url: 'https://cdn.example.com/a.mp4')
        ..add(tabId: 'tab-b', url: 'https://cdn.example.com/b.mp4');

      expect(container.read(detectedMediaProvider)['tab-a'], [
        'https://cdn.example.com/a.mp4',
      ]);
      expect(container.read(detectedMediaProvider)['tab-b'], [
        'https://cdn.example.com/b.mp4',
      ]);
    });

    test('starting navigation clears only the navigating tab', () {
      final container = _makeContainer();
      final notifier = container.read(detectedMediaProvider.notifier);
      notifier
        ..add(tabId: 'tab-a', url: 'https://cdn.example.com/a.mp4')
        ..add(tabId: 'tab-b', url: 'https://cdn.example.com/b.mp4');

      notifier.beginNavigation('tab-a');

      expect(container.read(detectedMediaProvider)['tab-a'], isEmpty);
      expect(container.read(detectedMediaProvider)['tab-b'], [
        'https://cdn.example.com/b.mp4',
      ]);
    });

    test('rejects HLS manifests and segmented media chunks', () {
      final container = _makeContainer();
      final notifier = container.read(detectedMediaProvider.notifier);

      notifier
        ..add(tabId: 'tab-a', url: 'https://cdn.example.com/master.m3u8')
        ..add(
          tabId: 'tab-a',
          url: 'https://cdn.example.com/manifest?id=1',
          contentType: 'application/vnd.apple.mpegurl',
        )
        ..add(tabId: 'tab-a', url: 'https://cdn.example.com/chunk.m4s')
        ..add(tabId: 'tab-a', url: 'https://cdn.example.com/segment.ts?x=1');

      expect(container.read(detectedMediaProvider)['tab-a'], isNull);
    });

    test('deduplicates valid direct video candidates within a tab', () {
      final container = _makeContainer();
      final notifier = container.read(detectedMediaProvider.notifier);
      const url = 'https://cdn.example.com/video?id=1';

      notifier
        ..add(tabId: 'tab-a', url: url, contentType: 'video/mp4')
        ..add(tabId: 'tab-a', url: url, resourceType: 'media');

      expect(container.read(detectedMediaProvider)['tab-a'], [url]);
    });
  });
}
