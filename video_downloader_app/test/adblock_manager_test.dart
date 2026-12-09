// =============================================================================
// adblock_manager_test.dart — VGV Standard
//
// Tests written from PRODUCT SPEC:
// - isBlocked(url) = true for known ad networks and their subdomains
// - isBlocked(url) = false for legitimate content sites
// - AdBlockRule.matches() follows standard AdBlock Plus syntax:
//     "||domain.com^" matches domain and all subdomains
//     "@@||domain.com^" is an exception (whitelist)
//     path patterns match url substrings
// =============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';

void main() {
  // ══════════════════════════════════════════════════════════════════════════
  // AdBlockRule — Unit tests for the rule parser and matcher
  // Spec: https://adblockplus.org/filter-cheatsheet
  // ══════════════════════════════════════════════════════════════════════════
  group('AdBlockRule', () {
    group('domain rules (||domain^)', () {
      test('matches exact domain', () {
        // Arrange: standard domain rule "||doubleclick.net^"
        final rule = AdBlockRule('||doubleclick.net^');

        // Assert
        expect(rule.isDomain, isTrue);
        expect(rule.isException, isFalse);
        expect(rule.pattern, 'doubleclick.net');
        expect(rule.matches('https://doubleclick.net/ads', 'doubleclick.net'), isTrue);
      });

      test('matches subdomains of the blocked domain', () {
        // Arrange
        final rule = AdBlockRule('||doubleclick.net^');

        // Act + Assert: subdomains must also be blocked
        expect(rule.matches('https://ad.doubleclick.net/xy', 'ad.doubleclick.net'), isTrue);
        expect(rule.matches('https://a.b.doubleclick.net/', 'a.b.doubleclick.net'), isTrue);
      });

      test('does NOT match a different domain that contains the pattern as substring', () {
        // CRITICAL: "notdoubleclick.net" must not be caught by "||doubleclick.net^"
        final rule = AdBlockRule('||doubleclick.net^');
        expect(rule.matches('https://notdoubleclick.net/page', 'notdoubleclick.net'), isFalse);
      });
    });

    group('exception rules (@@||domain^)', () {
      test('is flagged as an exception', () {
        final rule = AdBlockRule('@@||good-analytics.com^');
        expect(rule.isException, isTrue);
        expect(rule.isDomain, isTrue);
        expect(rule.pattern, 'good-analytics.com');
      });

      test('also matches subdomains when used for lookup', () {
        final rule = AdBlockRule('@@||good-analytics.com^');
        expect(rule.matches('https://data.good-analytics.com/', 'data.good-analytics.com'), isTrue);
      });
    });

    group('path-based rules (pattern without ||)', () {
      test('matches URL substring', () {
        // Arrange: rule for tracking pixel
        final rule = AdBlockRule('/tracking/pixel.gif');

        expect(rule.isDomain, isFalse);
        expect(rule.matches('https://example.com/tracking/pixel.gif?id=1', ''), isTrue);
      });

      test('does not match URL that does not contain the path', () {
        final rule = AdBlockRule('/ads/banner.js');
        expect(rule.matches('https://example.com/content/video.mp4', ''), isFalse);
      });
    });

    group('rule without || or @@', () {
      test('treated as path pattern when no domain prefix', () {
        final rule = AdBlockRule('popup-overlay');
        expect(rule.isDomain, isFalse);
        expect(rule.isException, isFalse);
        expect(rule.matches('https://site.com/popup-overlay?show=1', ''), isTrue);
      });
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // AdBlockManager.isBlocked — Static fast-path for hardcoded ad networks
  // These are baked into the binary (no filter-list download needed)
  // ══════════════════════════════════════════════════════════════════════════
  group('AdBlockManager.isBlocked', () {
    group('hardcoded ad networks — must always be blocked', () {
      test('blocks doubleclick.net (Google Display Network)', () {
        expect(AdBlockManager.isBlocked('https://doubleclick.net/ads/request'), isTrue);
      });

      test('blocks googleadservices.com', () {
        expect(AdBlockManager.isBlocked('https://googleadservices.com/pagead/ads'), isTrue);
      });

      test('blocks googlesyndication.com', () {
        expect(AdBlockManager.isBlocked('https://googlesyndication.com/safeframe/'), isTrue);
      });

      test('blocks amazon-adsystem.com', () {
        expect(AdBlockManager.isBlocked('https://amazon-adsystem.com/e/dtb'), isTrue);
      });
    });

    group('subdomains of ad networks — must be blocked too', () {
      test('blocks ads.doubleclick.net (subdomain)', () {
        expect(AdBlockManager.isBlocked('https://ads.doubleclick.net/xyz'), isTrue);
      });

      test('blocks stats.doubleclick.net (subdomain)', () {
        expect(AdBlockManager.isBlocked('https://stats.doubleclick.net/r/collect'), isTrue);
      });
    });

    group('legitimate content sites — must NOT be blocked', () {
      test('does not block youtube.com', () {
        expect(AdBlockManager.isBlocked('https://youtube.com/watch?v=abc'), isFalse);
      });

      test('does not block google.com', () {
        // google.com is different from googleadservices.com
        expect(AdBlockManager.isBlocked('https://google.com/search?q=test'), isFalse);
      });

      test('does not block example.com', () {
        expect(AdBlockManager.isBlocked('https://example.com'), isFalse);
      });

      test('does not block analytics.google.com', () {
        // google.com host, not an ad domain
        expect(AdBlockManager.isBlocked('https://analytics.google.com/g/collect'), isFalse);
      });

      test('does not block vimeo.com', () {
        expect(AdBlockManager.isBlocked('https://vimeo.com/123456'), isFalse);
      });

      test('does not block tiktok.com', () {
        expect(AdBlockManager.isBlocked('https://tiktok.com/@user/video/1'), isFalse);
      });
    });

    group('malformed / edge-case URLs', () {
      test('returns false for empty string', () {
        expect(AdBlockManager.isBlocked(''), isFalse);
      });

      test('returns false for plain text (no scheme)', () {
        expect(AdBlockManager.isBlocked('not-a-url'), isFalse);
      });

      test('returns false for URL with no host', () {
        expect(AdBlockManager.isBlocked('file:///local/path'), isFalse);
      });
    });

    group('domain containment — must not match by substring alone', () {
      test('does not block "notdoubleclick.net"', () {
        // "doubleclick.net" appears in the host but is NOT a subdomain
        expect(AdBlockManager.isBlocked('https://notdoubleclick.net/page'), isFalse);
      });

      test('does not block "doubleclick.net.example.com"', () {
        // The ad domain appears in the middle of a different host
        expect(AdBlockManager.isBlocked('https://doubleclick.net.example.com/'), isFalse);
      });
    });
  });

  group('AdBlockManager \$third-party, \$popup & exception options', () {
    late AdBlockManager manager;

    setUp(() {
      manager = AdBlockManager()..resetForTesting();
    });

    tearDown(() {
      manager.resetForTesting();
    });

    test('blocks \$third-party domains on cross-site pages and allows same-site', () {
      manager.loadRulesForTesting(r'''
||tracker-ads.net^$third-party
||cdn-stream.example.com.vn^$third-party
''');

      expect(
        manager.shouldBlockRequest(
          'https://sub.tracker-ads.net/banner.js',
          pageHost: 'movie-site.com',
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockRequest(
          'https://cdn.tracker-ads.net/banner.js',
          pageHost: 'www.tracker-ads.net',
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockRequest(
          'https://media.cdn-stream.example.com.vn/segment.m3u8',
          pageHost: 'www.example.com.vn',
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockRequest(
          'https://sub.tracker-ads.net/banner.js',
        ),
        isFalse,
      );
    });

    test('blocks \$~third-party / \$1p rules only on first-party context', () {
      manager.loadRulesForTesting(r'''
||local-promo.example^$~third-party
''');

      expect(
        manager.shouldBlockRequest(
          'https://img.local-promo.example/hero.jpg',
          pageHost: 'local-promo.example',
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockRequest(
          'https://img.local-promo.example/hero.jpg',
          pageHost: 'other-site.org',
        ),
        isFalse,
      );
    });

    test('blocks \$popup on popups and third-party redirects without blocking subresources or direct load', () {
      manager.loadRulesForTesting(r'''
||popcash.net^$popup
||popunder.example^$popup,third-party
''');

      expect(
        manager.shouldBlockRequest(
          'https://popcash.net/script.js',
          pageHost: 'movie-site.com',
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockNavigation(
          'https://popcash.net/landing',
          pageHost: '',
          isPopup: false,
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockNavigation(
          'https://popcash.net/landing',
          pageHost: 'movie-site.com',
          isPopup: true,
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockNavigation(
          'https://popcash.net/landing',
          pageHost: 'movie-site.com',
          isPopup: false,
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockNavigation(
          'https://popunder.example/go',
          pageHost: 'popunder.example',
          isPopup: true,
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockNavigation(
          'https://popunder.example/go',
          pageHost: 'stream.org',
          isPopup: true,
        ),
        isTrue,
      );
    });

    test('honors optioned exceptions over block rules and skips unsupported resource-type filters', () {
      manager.loadRulesForTesting(r'''
||partner-ad.net^$third-party
@@||safe.partner-ad.net^$third-party
||video-cdn.net^$image,third-party
||site-specific.net^$third-party,domain=onlyhere.com
''');

      expect(
        manager.shouldBlockRequest(
          'https://ad.partner-ad.net/a.js',
          pageHost: 'news.org',
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockRequest(
          'https://safe.partner-ad.net/widget.js',
          pageHost: 'news.org',
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockRequest(
          'https://video-cdn.net/stream.mp4',
          pageHost: 'news.org',
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockRequest(
          'https://site-specific.net/ad.js',
          pageHost: 'elsewhere.org',
        ),
        isFalse,
      );
    });
  });
}
