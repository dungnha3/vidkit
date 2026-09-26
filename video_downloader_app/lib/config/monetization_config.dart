class MonetizationConfig {
  const MonetizationConfig._();

  // ==========================================
  // AD FREQUENCY CONFIGURATION (IMPROVED)
  // ==========================================

  /// Interstitial ad frequency - REDUCED from 3 minutes to 10 minutes
  /// Reason: 3 minutes is too aggressive, causes user churn
  static const int interstitialFrequencyMinutes = 10;

  /// Minimum time between interstitials, derived from the canonical frequency.
  static const int minInterstitialGapMs =
      interstitialFrequencyMinutes * 60 * 1000;

  /// Show interstitial after download completion (instead of during browsing)
  /// This is less intrusive
  static const bool showInterstitialAfterDownload = true;

  /// Max interstitials per session
  static const int maxInterstitialsPerSession = 3;

  // ==========================================
  // PRICING (ADJUSTED)
  // ==========================================

  /// Monthly subscription price (VND)
  static const int monthlyPriceVND = 49000; // ~\

  /// Yearly subscription price (VND)
  static const int yearlyPriceVND = 399000; // ~\ (33% discount)

  /// Lifetime purchase price (VND) - REDUCED from 999k to 599k
  static const int lifetimePriceVND = 599000; // ~\

  /// Student discount percentage
  static const double studentDiscountPercent = 30;

  // ==========================================
  // REWARDED AD CONFIGURATION
  // ==========================================

  /// A rewarded ad grants one task-scoped Pro video download.
  static const List<String> rewardedAdUnlocks = ['one_video_pro'];
}
