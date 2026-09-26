import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/feature_gate.dart';

const _free = SubscriptionState();
const _passReady = SubscriptionState(videoProPasses: 1);
const _pro = SubscriptionState(isPro: true);

void main() {
  group('approved entitlement matrix', () {
    test('browser tabs are unlimited for Free and Pro', () {
      expect(FeatureGate.canUseMultiTab(_free), isTrue);
      expect(FeatureGate.canUseMultiTab(_passReady), isTrue);
      expect(FeatureGate.canUseMultiTab(_pro), isTrue);
      expect(
        FeatureGate.shouldShowUpgradePrompt('unlimited_tabs', _free),
        isFalse,
      );
    });

    test('a video pass does not disable ads or unlock batch', () {
      expect(FeatureGate.showAds(_passReady), isTrue);
      expect(FeatureGate.canUseBatchGrab(_passReady), isFalse);
      expect(FeatureGate.showAds(_pro), isFalse);
      expect(FeatureGate.canUseBatchGrab(_pro), isTrue);
    });

    test('one claimed video gets Pro download speed', () {
      expect(FeatureGate.maxDownloadChunks(_free), 1);
      expect(
        FeatureGate.maxDownloadChunks(_free, hasOneVideoProAccess: true),
        8,
      );
      expect(FeatureGate.maxDownloadChunks(_pro), 8);
    });

    test('detects 4K-class labels and unknown/unconstrained as requiring Pro video access', () {
      for (final quality in ['4K', '2160p', '3840x2160', 'unknown', 'source', '']) {
        expect(FeatureGate.isProVideoQuality(quality), isTrue, reason: quality);
      }
      for (final quality in ['1080p', '720p', '480p', '360p']) {
        expect(
          FeatureGate.isProVideoQuality(quality),
          isFalse,
          reason: quality,
        );
      }
    });

    test('4K requires paid Pro or one-video Pro access', () {
      expect(FeatureGate.canUseVideoQuality(_free, '2160p'), isFalse);
      expect(
        FeatureGate.canUseVideoQuality(
          _free,
          '2160p',
          hasOneVideoProAccess: true,
        ),
        isTrue,
      );
      expect(FeatureGate.canUseVideoQuality(_pro, '2160p'), isTrue);
      expect(FeatureGate.canUseVideoQuality(_free, '1080p'), isTrue);
    });

    test('unknown quality cannot silently bypass 4K Pro gating', () {
      expect(FeatureGate.canUseVideoQuality(_free, 'unknown'), isFalse);
      expect(
        FeatureGate.canUseVideoQuality(
          _free,
          'unknown',
          hasOneVideoProAccess: true,
        ),
        isTrue,
      );
      expect(FeatureGate.canUseVideoQuality(_pro, 'unknown'), isTrue);
    });

    test('inferQualityFromUrl extracts resolution from URL hints and query parameters', () {
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/video_4k.mp4'),
        '2160p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/stream?res=2160'),
        '2160p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/video_1080p.mp4'),
        '1080p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/watch?itag=137'),
        '1080p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/clip_720p.webm'),
        '720p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/stream?height=480'),
        '480p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/sample_360p.mp4'),
        '360p',
      );
      expect(
        FeatureGate.inferQualityFromUrl('https://example.com/stream.mp4'),
        'unknown',
      );
    });

    test('premium audio requires paid Pro or one-video Pro access', () {
      expect(FeatureGate.isPremiumAudioQuality('128k'), isFalse);
      expect(FeatureGate.isPremiumAudioQuality('256k'), isTrue);
      expect(FeatureGate.isPremiumAudioQuality('320k'), isTrue);
      expect(
        FeatureGate.canUseAudioQuality(
          _free,
          '320k',
          hasOneVideoProAccess: true,
        ),
        isTrue,
      );
      expect(FeatureGate.canUseAudioQuality(_free, '320k'), isFalse);
    });

    test('regression: URL text suggesting Free tier requires Pro when authoritative stream metadata is 4K', () {
      const deceptiveUrl = 'https://example.com/video_1080p.mp4';
      final urlHint = FeatureGate.inferQualityFromUrl(deceptiveUrl);
      expect(urlHint, '1080p'); // URL text suggests Free tier

      // Authoritative stream probing established that actual stream is 4K (2160p)
      final format = ExtractFormat(
        quality: '2160p',
        isAuthoritative: true,
        displayHint: urlHint,
        ext: 'mp4',
        url: deceptiveUrl,
      );

      // Entitlement check is authoritative and must require Pro despite the 1080p URL hint
      expect(FeatureGate.isProVideoFormat(format), isTrue);
      expect(FeatureGate.canUseVideoFormat(_free, format), isFalse);
      expect(
        FeatureGate.canUseVideoFormat(
          _free,
          format,
          hasOneVideoProAccess: true,
        ),
        isTrue,
      );
      expect(FeatureGate.canUseVideoFormat(_pro, format), isTrue);
    });

    test('unprobed stream is conservatively gated as Pro even when URL suggests Free tier', () {
      final unprobedFormat = ExtractFormat(
        quality: '1080p',
        isAuthoritative: false,
        displayHint: '1080p',
        ext: 'mp4',
        url: 'https://example.com/stream_1080p.mp4',
      );

      // Intercepted/unprobed stream cannot grant Free access without trustworthy metadata
      expect(FeatureGate.isProVideoFormat(unprobedFormat), isTrue);
      expect(FeatureGate.canUseVideoFormat(_free, unprobedFormat), isFalse);
      expect(FeatureGate.canUseVideoFormat(_pro, unprobedFormat), isTrue);
    });

    test('trustworthy authoritative Free stream grants Free access', () {
      final probedFormat = const ExtractFormat(
        quality: '1080p',
        isAuthoritative: true,
        ext: 'mp4',
        url: 'https://example.com/stream.mp4',
      );

      expect(FeatureGate.isProVideoFormat(probedFormat), isFalse);
      expect(FeatureGate.canUseVideoFormat(_free, probedFormat), isTrue);
    });
  });
}
