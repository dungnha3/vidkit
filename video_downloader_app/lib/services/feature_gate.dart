import '../providers/subscription_provider.dart';

/// Central Free-vs-Pro gating rules (Task 7.7).
///
/// | Feature          | Free  | Rewarded | Pro |
/// |------------------|-------|----------|-----|
/// | Multi-tab        | ❌    | ❌       | ✅  |
/// | Quality          | 720p  | 4K       | 4K  |
/// | Download chunks  | 1     | 1        | 8   |
/// | Secure Vault     | ❌    | ✅       | ✅  |
/// | Batch Grabber    | ❌    | ❌       | ✅  |
/// | Ads              | ✅    | ✅       | ❌  |
class FeatureGate {
  static bool canUseVault(SubscriptionState s) => s.isPro || s.hasRewardedUnlock;

  static bool canUseMultiTab(SubscriptionState s) => s.isPro;

  static bool canUseBatchGrab(SubscriptionState s) => s.isPro;

  static int maxDownloadChunks(SubscriptionState s) => s.isPro ? 8 : 1;

  static String maxQuality(SubscriptionState s) =>
      (s.isPro || s.hasRewardedUnlock) ? '4K' : '720p';

  static bool showAds(SubscriptionState s) => !s.isPro;
}
