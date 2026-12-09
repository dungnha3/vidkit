import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';

void main() {
  group('evaluateCreateWindowPolicy', () {
    test('blocks scripted popups and dialog windows when popup blocking is enabled', () {
      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://example.com/promo',
          pageHost: 'example.com',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: true,
          hasGesture: false,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.block,
      );

      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://example.com/login',
          pageHost: 'example.com',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: true,
          hasGesture: true,
          isDialog: true,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.block,
      );
    });

    test('blocks third-party popup hijack even with user gesture when popup blocking is active', () {
      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://casino-redirect.example/offer',
          pageHost: 'movie-host.example',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: true,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.block,
      );
    });

    test('allows same-site and search-engine user link clicks to open in a new tab', () {
      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://cdn.movie-host.example/watch/2',
          pageHost: 'www.movie-host.example',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: true,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.openInNewTab,
      );

      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://vimeo.com/12345',
          pageHost: 'www.google.com',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: true,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.openInNewTab,
      );
    });

    test('blocks ad-blocked and legal-blocked destinations even when popups are allowed', () {
      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://popads.net/ad',
          pageHost: 'trusted-site.example',
          isLegalBlocked: false,
          isAdBlocked: true,
          isPopupBlockActive: false,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.OTHER,
        ),
        CreateWindowOutcome.blockAd,
      );

      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://youtube.com/watch?v=abc',
          pageHost: 'trusted-site.example',
          isLegalBlocked: true,
          isAdBlocked: false,
          isPopupBlockActive: false,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.block,
      );
    });

    test('opens valid HTTPS target in new tab when popup blocking is disabled for host', () {
      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'https://accounts.partner.example/oauth',
          pageHost: 'trusted-site.example',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: false,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.openInNewTab,
      );

      expect(
        evaluateCreateWindowPolicy(
          targetUrl: 'http://insecure.example/page',
          pageHost: 'trusted-site.example',
          isLegalBlocked: false,
          isAdBlocked: false,
          isPopupBlockActive: false,
          hasGesture: true,
          isDialog: false,
          navigationType: NavigationType.LINK_ACTIVATED,
        ),
        CreateWindowOutcome.block,
      );
    });
  });
}
