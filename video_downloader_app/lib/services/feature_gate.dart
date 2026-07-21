import 'package:video_downloader_app/config/monetization_config.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

/// Central Free-vs-Pro gating rules (IMPROVED VERSION)
///
/// CHANGES FROM ORIGINAL:
/// - Free users now get 1080p (was 720p)
/// - Free users now get 3 tabs (was 1 tab)
/// - Free users get 2 download chunks (was 1)
/// - Free trial for 7 days
/// - Rewarded ad unlocks vault + 4K for 24h
///
/// | Feature          | Free (NEW) | Rewarded | Pro |
/// |------------------|------------|----------|-----|
/// | Multi-tab        | 3 tabs     | 3 tabs   | Unlimited |
/// | Quality          | 1080p      | 4K       | 4K  |
/// | Download chunks  | 2          | 4        | 8   |
/// | Secure Vault     | âŒ         | âœ… 24h   | âœ…  |
/// | Batch Grabber    | âŒ         | âœ… 24h   | âœ…  |
/// | AdBlocker        | Basic      | Full     | Full |
/// | Ads              | âœ…         | âœ…       | âŒ  |
/// | History/Bookmarks| 50 items   | 200 items| Unlimited |
class FeatureGate {
  // ==========================================
  // VAULT ACCESS
  // ==========================================
  
  static bool canUseVault(SubscriptionState s) {
    // Pro users get permanent access
    if (s.isPro) return true;
    
    // Free trial users get access
    if (s.isInFreeTrial) return true;
    
    // Rewarded ad users get 24h access
    if (s.hasRewardedUnlock && !s.isRewardedUnlockExpired) return true;
    
    return false;
  }

  // ==========================================
  // MULTI-TAB ACCESS
  // ==========================================
  
  static bool canUseMultiTab(SubscriptionState s) => true; // Everyone can use multi-tab
  
  static int maxTabs(SubscriptionState s) {
    if (s.isPro) return 999; // Unlimited for Pro
    if (s.isInFreeTrial) return 999; // Unlimited during trial
    return 3; // 3 tabs for Free (improved from 1)
  }

  // ==========================================
  // BATCH GRABBER
  // ==========================================
  
  static bool canUseBatchGrab(SubscriptionState s) {
    if (s.isPro) return true;
    if (s.isInFreeTrial) return true;
    if (s.hasRewardedUnlock && !s.isRewardedUnlockExpired) return true;
    return false;
  }

  // ==========================================
  // DOWNLOAD QUALITY & SPEED
  // ==========================================
  
  static int maxDownloadChunks(SubscriptionState s) {
    if (s.isPro) return 8; // Fast download
    if (s.isInFreeTrial) return 8; // Fast during trial
    if (s.hasRewardedUnlock && !s.isRewardedUnlockExpired) return 4; // Medium with rewarded
    return 2; // Slow but acceptable for Free (improved from 1)
  }

  static String maxQuality(SubscriptionState s) {
    if (s.isPro) return '4K';
    if (s.isInFreeTrial) return '4K';
    if (s.hasRewardedUnlock && !s.isRewardedUnlockExpired) return '4K';
    return '1080p'; // FREE USERS GET 1080p NOW (improved from 720p)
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
    if (s.isInFreeTrial) return true;
    return false;
  }
  
  static bool canUseBasicAdBlock(SubscriptionState s) => true; // Everyone gets basic adblock

  // ==========================================
  // ADS DISPLAY
  // ==========================================
  
  static bool showAds(SubscriptionState s) {
    if (s.isPro) return false;
    if (s.isInFreeTrial) return false;
    if (s.hasRewardedUnlock && !s.isRewardedUnlockExpired) return false;
    return true;
  }
  
  static bool showBannerAds(SubscriptionState s) => showAds(s);
  
  static bool canShowInterstitialAd(SubscriptionState s, DateTime? lastShown) {
    if (!showAds(s)) return false;
    
    if (lastShown == null) return true;
    
    final timeSinceLastAd = DateTime.now().difference(lastShown);
    return timeSinceLastAd.inMilliseconds >= MonetizationConfig.minInterstitialGapMs;
  }

  // ==========================================
  // HISTORY & BOOKMARKS
  // ==========================================
  
  static int maxHistoryItems(SubscriptionState s) {
    if (s.isPro) return 999999; // Unlimited
    if (s.isInFreeTrial) return 999999;
    return 50; // Limited for Free
  }
  
  static int maxBookmarks(SubscriptionState s) {
    if (s.isPro) return 999999;
    if (s.isInFreeTrial) return 999999;
    return 20; // Limited for Free
  }

  // ==========================================
  // FREE TRIAL
  // ==========================================
  
  static bool canStartFreeTrial(SubscriptionState s) {
    return MonetizationConfig.enableFreeTrial && 
           !s.hasUsedFreeTrial && 
           !s.isPro;
  }
  
  static int getRemainingTrialDays(SubscriptionState s) {
    if (!s.isInFreeTrial) return 0;
    
    final endDate = s.freeTrialStartDate?.add(
      const Duration(days: MonetizationConfig.freeTrialDays)
    );
    
    if (endDate == null) return 0;
    
    final remaining = endDate.difference(DateTime.now()).inDays;
    return remaining > 0 ? remaining : 0;
  }

  // ==========================================
  // REFERRAL PROGRAM
  // ==========================================
  
  static bool canUseReferralProgram(SubscriptionState s) {
    return MonetizationConfig.enableReferralProgram;
  }
  
  static int getReferralRewardDays() {
    return MonetizationConfig.referralRewardDays;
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
        final max = maxTabs(s);
        return max > 100 ? 'Unlimited' : '$max tabs';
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
      case 'batch':
        return !canUseVault(s) || !canUseBatchGrab(s);
      case '4k':
        return maxQuality(s) != '4K';
      case 'unlimited_tabs':
        return maxTabs(s) < 100;
      default:
        return false;
    }
  }
}
