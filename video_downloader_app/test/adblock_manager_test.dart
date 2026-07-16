import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';

void main() {
  group('AdBlockManager', () {
    test('blocks known ad domains', () {
      expect(AdBlockManager.isBlocked('https://doubleclick.net/ads'), isTrue);
      expect(AdBlockManager.isBlocked('https://googleadservices.com/page'), isTrue);
      expect(AdBlockManager.isBlocked('https://googlesyndication.com/ad'), isTrue);
      expect(AdBlockManager.isBlocked('https://amazon-adsystem.com/x'), isTrue);
    });

    test('does not block normal sites', () {
      expect(AdBlockManager.isBlocked('https://example.com'), isFalse);
      expect(AdBlockManager.isBlocked('https://google.com'), isFalse);
      expect(AdBlockManager.isBlocked('https://youtube.com'), isFalse);
      expect(AdBlockManager.isBlocked('https://vimeo.com'), isFalse);
    });

    test('handles invalid URLs gracefully', () {
      expect(AdBlockManager.isBlocked('not-a-url'), isFalse);
      expect(AdBlockManager.isBlocked(''), isFalse);
    });

    test('blocks subdomains of known ad domains', () {
      expect(AdBlockManager.isBlocked('https://ads.doubleclick.net/xyz'), isTrue);
      expect(AdBlockManager.isBlocked('https://analytics.google.com'), isFalse);
    });
  });
}
