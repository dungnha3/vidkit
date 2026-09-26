import 'package:flutter/material.dart';
import 'package:video_downloader_app/config/monetization_config.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/models/extract_format.dart';

/// Central Free-vs-Pro gating rules (IMPROVED VERSION)
///
/// A rewarded ad grants one task-scoped Pro video pass. It never grants
/// global ad-free access, batch access, or a timed Pro entitlement.
class FeatureGate {
  /// Opens the paywall and reports whether it granted the requested entitlement.
  static Future<bool> requestPurchase(BuildContext context) async {
    final purchased = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
    return purchased == true;
  }

  /// Opens the paywall and also accepts one earned video pass as access.
  static Future<bool> requestVideoDownloadAccess(BuildContext context) async {
    final acquired = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const SubscriptionScreen(closeOnVideoPass: true),
      ),
    );
    return acquired == true;
  }

  // ==========================================
  // VAULT ACCESS
  // ==========================================

  static bool canUseVault(SubscriptionState s) {
    // Thư mục bảo mật hoàn toàn miễn phí vì đối thủ cũng cho miễn phí!
    return true;
  }

  // ==========================================
  // MULTI-TAB ACCESS
  // ==========================================

  static bool canUseMultiTab(SubscriptionState s) =>
      true; // Everyone can use multi-tab

  // ==========================================
  // BATCH GRABBER
  // ==========================================

  static bool canUseBatchGrab(SubscriptionState s) {
    if (s.isPro) return true;
    return false;
  }

  // ==========================================
  // DOWNLOAD QUALITY & SPEED
  // ==========================================

  static int maxDownloadChunks(
    SubscriptionState s, {
    bool hasOneVideoProAccess = false,
  }) {
    if (s.isPro || hasOneVideoProAccess) return 8;
    // Free uses one connection; Pro/pass tasks may use parallel chunks.
    // Actual throughput still depends on the source server and network.
    return 1;
  }

  static String maxQuality(
    SubscriptionState s, {
    bool hasOneVideoProAccess = false,
  }) {
    if (s.isPro || hasOneVideoProAccess) return '4K';
    return '1080p'; // FREE USERS GET 1080p NOW (improved from 720p)
  }

  /// Whether the video quality requires Pro entitlement (or rewarded video pass).
  ///
  /// Genuine 4K/2160p/UHD streams require Pro.
  /// If [isAuthoritative] is false, intercepted/unprobed sources whose maximum resolution
  /// cannot be authoritatively established are conservatively gated as Pro.
  static bool isProVideoQuality(
    String quality, {
    bool isAuthoritative = true,
  }) {
    if (!isAuthoritative) {
      return true;
    }

    final normalized = quality.trim().toLowerCase();
    if (normalized.isEmpty ||
        normalized == 'unknown' ||
        normalized == 'source') {
      return true;
    }
    if (normalized.contains('4k') || normalized.contains('uhd')) return true;

    final progressive = RegExp(r'(\d{3,4})p').firstMatch(normalized);
    final height = int.tryParse(progressive?.group(1) ?? '');
    if (height != null && height >= 2160) return true;

    final dimensions = RegExp(
      r'(\d{3,4})\s*[x×]\s*(\d{3,4})',
    ).firstMatch(normalized);
    final width = int.tryParse(dimensions?.group(1) ?? '');
    final dimensionHeight = int.tryParse(dimensions?.group(2) ?? '');
    return (width != null && width >= 3840) ||
        (dimensionHeight != null && dimensionHeight >= 2160);
  }

  /// Whether a specific [ExtractFormat] requires Pro video access.
  ///
  /// Evaluates authoritative stream metadata and conservatively gates unverified/unprobed streams.
  static bool isProVideoFormat(ExtractFormat format) {
    return isProVideoQuality(
      format.quality,
      isAuthoritative: format.isAuthoritative,
    );
  }

  /// Resolves video quality indicators from URL, path, or query parameters.
  /// If recognized as 4K, 1440p, 1080p, 720p, 480p, or 360p, returns the normalized quality string.
  /// If unresolved, returns 'unknown'.
  static String inferQualityFromUrl(String url) {
    final lower = url.toLowerCase();

    // 1. Check for 4K / UHD / 2160p
    if (RegExp(r'(?:^|[\W_])(?:4k|uhd|2160p?|3840\s*[x×_]\s*2160)(?:[\W_]|$)').hasMatch(lower) ||
        lower.contains('itag=313') ||
        lower.contains('itag=401') ||
        lower.contains('itag=272') ||
        lower.contains('itag=337')) {
      return '2160p';
    }

    // 2. Check for 1440p / 2K
    if (RegExp(r'(?:^|[\W_])(?:1440p?|2560\s*[x×_]\s*1440|2k)(?:[\W_]|$)').hasMatch(lower) ||
        lower.contains('itag=271') ||
        lower.contains('itag=308') ||
        lower.contains('itag=400')) {
      return '1440p';
    }

    // 3. Check for 1080p / FHD
    if (RegExp(r'(?:^|[\W_])(?:1080p?|1920\s*[x×_]\s*1080|fhd)(?:[\W_]|$)').hasMatch(lower) ||
        lower.contains('itag=137') ||
        lower.contains('itag=248') ||
        lower.contains('itag=299') ||
        lower.contains('itag=399')) {
      return '1080p';
    }

    // 4. Check for 720p / HD
    if (RegExp(r'(?:^|[\W_])(?:720p?|1280\s*[x×_]\s*720)(?:[\W_]|$)').hasMatch(lower) ||
        lower.contains('itag=136') ||
        lower.contains('itag=247') ||
        lower.contains('itag=298') ||
        lower.contains('itag=398') ||
        lower.contains('itag=22')) {
      return '720p';
    }

    // 5. Check for 480p / SD
    if (RegExp(r'(?:^|[\W_])(?:480p?|854\s*[x×_]\s*480|640\s*[x×_]\s*480)(?:[\W_]|$)').hasMatch(lower) ||
        lower.contains('itag=135') ||
        lower.contains('itag=246') ||
        lower.contains('itag=245') ||
        lower.contains('itag=244')) {
      return '480p';
    }

    // 6. Check for 360p
    if (RegExp(r'(?:^|[\W_])(?:360p?|640\s*[x×_]\s*360)(?:[\W_]|$)').hasMatch(lower) ||
        lower.contains('itag=134') ||
        lower.contains('itag=243') ||
        lower.contains('itag=18')) {
      return '360p';
    }

    // 7. Check query parameters
    final uri = Uri.tryParse(url);
    if (uri != null && uri.hasQuery) {
      final heightParam = uri.queryParameters['height'] ??
          uri.queryParameters['h'] ??
          uri.queryParameters['res'] ??
          uri.queryParameters['quality'] ??
          uri.queryParameters['resolution'];
      if (heightParam != null) {
        final paramLower = heightParam.toLowerCase();
        if (paramLower.contains('2160') || paramLower.contains('4k') || paramLower.contains('uhd')) {
          return '2160p';
        }
        if (paramLower.contains('1440') || paramLower.contains('2k')) return '1440p';
        if (paramLower.contains('1080')) return '1080p';
        if (paramLower.contains('720')) return '720p';
        if (paramLower.contains('480')) return '480p';
        if (paramLower.contains('360')) return '360p';
      }
    }

    return 'unknown';
  }

  static bool isPremiumAudioQuality(String quality) {
    final bitrate = int.tryParse(
      RegExp(r'\d+').firstMatch(quality)?.group(0) ?? '',
    );
    return bitrate != null && bitrate >= 256;
  }

  static bool canUseVideoQuality(
    SubscriptionState s,
    String quality, {
    bool hasOneVideoProAccess = false,
    bool isAuthoritative = true,
  }) {
    return !isProVideoQuality(quality, isAuthoritative: isAuthoritative) ||
        s.isPro ||
        hasOneVideoProAccess;
  }

  static bool canUseVideoFormat(
    SubscriptionState s,
    ExtractFormat format, {
    bool hasOneVideoProAccess = false,
  }) {
    return !isProVideoFormat(format) || s.isPro || hasOneVideoProAccess;
  }

  static bool canUseAudioQuality(
    SubscriptionState s,
    String quality, {
    bool hasOneVideoProAccess = false,
  }) {
    return !isPremiumAudioQuality(quality) || s.isPro || hasOneVideoProAccess;
  }

  static List<String> getAvailableQualities(SubscriptionState s) {
    final maxQual = maxQuality(s);
    switch (maxQual) {
      case '4K':
        return ['4K', '1080p', '720p', '480p', '360p'];
      case '1080p':
        return ['1080p', '720p', '480p', '360p'];
      case '720p':
        return ['720p', '480p', '360p'];
      default:
        return ['480p', '360p'];
    }
  }

  // ==========================================
  // ADBLOCK
  // ==========================================

  static bool canUseFullAdBlock(SubscriptionState s) {
    if (s.isPro) return true;
    return false;
  }

  static bool canUseBasicAdBlock(SubscriptionState s) =>
      true; // Everyone gets basic adblock

  // ==========================================
  // ADS DISPLAY
  // ==========================================

  static bool showAds(SubscriptionState s) {
    if (s.isPro) return false;
    return true;
  }

  static bool showBannerAds(SubscriptionState s) => showAds(s);

  static bool canShowInterstitialAd(SubscriptionState s, DateTime? lastShown) {
    if (!showAds(s)) return false;

    if (lastShown == null) return true;

    final timeSinceLastAd = DateTime.now().difference(lastShown);
    return timeSinceLastAd.inMilliseconds >=
        MonetizationConfig.minInterstitialGapMs;
  }

  // ==========================================
  // HISTORY & BOOKMARKS
  // ==========================================

  static int maxHistoryItems(SubscriptionState s) {
    if (s.isPro) return 999999; // Unlimited
    return 50; // Limited for Free
  }

  static int maxBookmarks(SubscriptionState s) {
    if (s.isPro) return 999999;
    return 20; // Limited for Free
  }

  // ==========================================
  // UI HELPERS
  // ==========================================

  static String getFeatureDescription(String feature, SubscriptionState s) {
    switch (feature) {
      case 'vault':
        return canUseVault(s) ? 'Unlocked' : 'Pro only';
      case 'quality':
        return 'Up to ${maxQuality(s)}';
      case 'tabs':
        return 'Unlimited';
      case 'speed':
        final chunks = maxDownloadChunks(s);
        if (chunks >= 8) return 'Fast';
        if (chunks >= 4) return 'Medium';
        return 'Normal';
      case 'batch':
        return canUseBatchGrab(s) ? 'Unlocked' : 'Pro only';
      default:
        return 'Unknown';
    }
  }

  static bool shouldShowUpgradePrompt(String feature, SubscriptionState s) {
    if (s.isPro) return false;

    switch (feature) {
      case 'vault':
        return !canUseVault(s);
      case 'batch':
        return !canUseBatchGrab(s);
      case '4k':
        return !s.hasVideoProPass;
      case 'unlimited_tabs':
        return false;
      default:
        return false;
    }
  }
}
