import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';

void main() {
  group('ClipboardService', () {
    test('hasVideoUrl returns true for valid URLs', () {
      expect(ClipboardService.hasVideoUrl('https://tiktok.com/@user/video/123'), isTrue);
      expect(ClipboardService.hasVideoUrl('https://www.youtube.com/watch?v=abc'), isTrue);
      expect(ClipboardService.hasVideoUrl('https://instagram.com/p/xyz'), isTrue);
    });

    test('hasVideoUrl returns false for plain text', () {
      expect(ClipboardService.hasVideoUrl('hello world'), isFalse);
      expect(ClipboardService.hasVideoUrl(''), isFalse);
      expect(ClipboardService.hasVideoUrl('not a url at all'), isFalse);
    });

    test('hasVideoUrl returns false for invalid strings', () {
      expect(ClipboardService.hasVideoUrl('just some random text without url'), isFalse);
      expect(ClipboardService.hasVideoUrl('   '), isFalse);
    });
  });
}
