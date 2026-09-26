import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/paste_link_controller.dart';

void main() {
  group('PasteLinkController', () {
    test('starts a fresh resolving session for a pasted page URL', () {
      final controller = PasteLinkController();

      controller.start('https://www.tiktok.com/@creator/video/123');

      expect(controller.value.status, PasteLinkStatus.resolving);
      expect(
        controller.value.pageUrl,
        'https://www.tiktok.com/@creator/video/123',
      );
      expect(controller.value.mediaUrls, isEmpty);
      expect(controller.value.errorMessage, isNull);
    });

    test('keeps page metadata while waiting for the user to play media', () {
      final controller = PasteLinkController()
        ..start('https://www.facebook.com/watch/?v=123')
        ..pageLoaded(
          title: 'A shared video',
          thumbnailUrl: 'https://cdn.example.com/poster.jpg',
        );

      expect(controller.value.status, PasteLinkStatus.previewReady);
      expect(controller.value.title, 'A shared video');
      expect(
        controller.value.thumbnailUrl,
        'https://cdn.example.com/poster.jpg',
      );
    });

    test('accepts downloadable media once and exposes a truthful format', () {
      final controller = PasteLinkController()
        ..start('https://www.facebook.com/watch/?v=123')
        ..pageLoaded(title: 'A shared video');

      controller.addMediaUrl(
        'https://video.xx.fbcdn.net/clip/video.mp4?token=x',
      );
      controller.addMediaUrl(
        'https://video.xx.fbcdn.net/clip/video.mp4?token=x',
      );

      expect(controller.value.status, PasteLinkStatus.mediaReady);
      expect(controller.value.mediaUrls, hasLength(1));
      expect(controller.formats, hasLength(1));
      expect(controller.formats.single.ext, 'mp4');
      expect(controller.formats.single.quality, 'unknown');
      expect(controller.formats.single.size, isNull);
      expect(controller.formats.single.replayHeaders, {
        'Referer': 'https://www.facebook.com',
      });
    });

    test('ignores streams, segmented chunks, and unrelated page resources', () {
      final controller = PasteLinkController()
        ..start('https://www.tiktok.com/@creator/video/123');

      controller
        ..addMediaUrl('https://cdn.example.com/master.m3u8')
        ..addMediaUrl(
          'https://cdn.example.com/playlist?id=123',
          contentType: 'application/vnd.apple.mpegurl',
        )
        ..addMediaUrl('https://cdn.example.com/chunk-1.m4s')
        ..addMediaUrl('https://cdn.example.com/segment.ts?part=2')
        ..addMediaUrl('https://cdn.example.com/styles.css');

      expect(controller.value.mediaUrls, isEmpty);
      expect(controller.value.status, PasteLinkStatus.resolving);
    });

    test(
      'preserves the page URL when resolution fails so retry is possible',
      () {
        final controller = PasteLinkController()
          ..start('https://www.tiktok.com/@creator/video/123')
          ..fail('Không thể mở liên kết.');

        expect(controller.value.status, PasteLinkStatus.error);
        expect(controller.value.errorMessage, 'Không thể mở liên kết.');
        expect(
          controller.value.pageUrl,
          'https://www.tiktok.com/@creator/video/123',
        );
      },
    );

    test('does not erase an error when a late page callback arrives', () {
      final controller = PasteLinkController()
        ..start('https://example.com/post/123')
        ..fail('Network error')
        ..pageLoaded(title: 'Late title');

      expect(controller.value.status, PasteLinkStatus.error);
      expect(controller.value.errorMessage, 'Network error');
    });

    test(
      'marks an inspected preview with no detected media as unsupported',
      () {
        final controller = PasteLinkController()
          ..start('https://example.com/post/123')
          ..pageLoaded(title: 'A post');

        controller.markNoMedia();

        expect(controller.value.status, PasteLinkStatus.noMedia);
        expect(controller.value.pageUrl, 'https://example.com/post/123');
        expect(controller.value.title, 'A post');
        expect(controller.value.mediaUrls, isEmpty);
      },
    );

    test('does not replace detected media with a no-media result', () {
      final controller = PasteLinkController()
        ..start('https://example.com/post/123')
        ..addMediaUrl(
          'https://cdn.example.com/video.mp4',
          contentType: 'video/mp4',
        );

      controller.markNoMedia();

      expect(controller.value.status, PasteLinkStatus.mediaReady);
      expect(controller.value.mediaUrls, hasLength(1));
    });

    test('records a successfully started download without losing context', () {
      final controller = PasteLinkController()
        ..start('https://example.com/post/123')
        ..pageLoaded(title: 'A post')
        ..addMediaUrl(
          'https://cdn.example.com/video.mp4',
          contentType: 'video/mp4',
        );

      controller.downloadStarted();

      expect(controller.value.status, PasteLinkStatus.downloadStarted);
      expect(controller.value.title, 'A post');
      expect(controller.value.mediaUrls, hasLength(1));
    });
  });
}
