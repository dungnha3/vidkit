import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';

void main() {
  group('BatchGrabber.parseResults', () {
    test('parses video, audio and image entries', () {
      final result = BatchGrabber.parseResults([
        {'url': 'https://example.com/a.mp4', 'type': 'video'},
        {'url': 'https://example.com/b.mp3', 'type': 'audio'},
        {'url': 'https://example.com/c.jpg', 'type': 'image'},
      ]);
      expect(result.length, 3);
      expect(result[0].url, 'https://example.com/a.mp4');
      expect(result[0].type, MediaType.video);
      expect(result[1].type, MediaType.audio);
      expect(result[2].type, MediaType.image);
    });

    test('deduplicates identical urls', () {
      final result = BatchGrabber.parseResults([
        {'url': 'https://example.com/a.mp4', 'type': 'video'},
        {'url': 'https://example.com/a.mp4', 'type': 'video'},
      ]);
      expect(result.length, 1);
    });

    test('filters out blob, data and empty urls', () {
      final result = BatchGrabber.parseResults([
        {'url': 'blob:https://example.com/uuid', 'type': 'video'},
        {'url': 'data:image/png;base64,AAA', 'type': 'image'},
        {'url': '', 'type': 'video'},
        {'url': 'https://example.com/ok.mp4', 'type': 'video'},
      ]);
      expect(result.length, 1);
      expect(result.first.url, 'https://example.com/ok.mp4');
    });

    test('throws BatchScanException for null or non-list input', () {
      expect(() => BatchGrabber.parseResults(null), throwsA(isA<BatchScanException>()));
      expect(() => BatchGrabber.parseResults('not a list'), throwsA(isA<BatchScanException>()));
      expect(BatchGrabber.parseResults([1, 'x', null]), isEmpty);
    });

    test('unknown type defaults to image for img-like extensions, else video', () {
      final result = BatchGrabber.parseResults([
        {'url': 'https://example.com/pic.png', 'type': 'weird'},
        {'url': 'https://example.com/clip.webm', 'type': ''},
      ]);
      expect(result[0].type, MediaType.image);
      expect(result[1].type, MediaType.video);
    });
  });

  group('MediaItem', () {
    test('fileName extracts decoded last path segment without query', () {
      const item = MediaItem(
        url: 'https://example.com/videos/My%20Clip.mp4?token=abc',
        type: MediaType.video,
      );
      expect(item.fileName, 'My Clip.mp4');
    });

    test('fileName falls back to host when path is empty', () {
      const item = MediaItem(url: 'https://example.com', type: MediaType.video);
      expect(item.fileName, 'example.com');
    });
  });
}
