import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';

// Test ClipboardService.hasVideoUrl — hàm pure function, không cần mock.
// Logic: trả về true nếu chuỗi là URL hợp lệ có host, false nếu không.
void main() {
  group('ClipboardService.hasVideoUrl', () {
    group('valid video URLs', () {
      test('accepts standard TikTok URL', () {
        expect(
          ClipboardService.hasVideoUrl('https://tiktok.com/@user/video/123'),
          isTrue,
        );
      });

      test('accepts YouTube watch URL', () {
        expect(
          ClipboardService.hasVideoUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
          isTrue,
        );
      });

      test('accepts YouTube shortened URL', () {
        expect(
          ClipboardService.hasVideoUrl('https://youtu.be/dQw4w9WgXcQ'),
          isTrue,
        );
      });

      test('accepts Instagram post URL', () {
        expect(
          ClipboardService.hasVideoUrl('https://www.instagram.com/p/abc123/'),
          isTrue,
        );
      });

      test('accepts Facebook video URL', () {
        expect(
          ClipboardService.hasVideoUrl('https://www.facebook.com/video/123456'),
          isTrue,
        );
      });

      test('accepts Twitter/X URL', () {
        expect(
          ClipboardService.hasVideoUrl('https://x.com/user/status/123456'),
          isTrue,
        );
      });

      test('accepts URL with extra whitespace (trimmed)', () {
        expect(
          ClipboardService.hasVideoUrl('  https://tiktok.com/@user/video/123  '),
          isTrue,
        );
      });

      test('accepts HTTP (non-HTTPS) URL', () {
        expect(
          ClipboardService.hasVideoUrl('http://example.com/video.mp4'),
          isTrue,
        );
      });

      test('accepts direct MP4 link', () {
        expect(
          ClipboardService.hasVideoUrl('https://cdn.server.com/video.mp4'),
          isTrue,
        );
      });
    });

    group('invalid inputs that should return false', () {
      test('rejects empty string', () {
        expect(ClipboardService.hasVideoUrl(''), isFalse);
      });

      test('rejects plain text', () {
        expect(ClipboardService.hasVideoUrl('hello world'), isFalse);
      });

      test('rejects whitespace-only string', () {
        expect(ClipboardService.hasVideoUrl('   '), isFalse);
      });

      test('rejects partial domain without scheme', () {
        // "tiktok.com" without https:// – Uri.tryParse may or may not detect host
        // This is a boundary case: current impl returns true for bare domains
        // because Uri.parse('tiktok.com') has empty host but path='tiktok.com'.
        // We test what the implementation actually does (document, not fix here).
        final result = ClipboardService.hasVideoUrl('tiktok.com');
        // Bare domain without scheme has no host in Dart's Uri – returns false
        expect(result, isFalse);
      });

      test('rejects arbitrary file path', () {
        expect(ClipboardService.hasVideoUrl('/data/user/0/video.mp4'), isFalse);
      });

      test('rejects text with "http" but not a valid URL', () {
        expect(ClipboardService.hasVideoUrl('please go to http this site'), isFalse);
      });
    });
  });
}
