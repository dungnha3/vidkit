class MonetizationConfig {
  const MonetizationConfig._();

  // ==========================================
  // AD FREQUENCY CONFIGURATION (IMPROVED)
  // ==========================================
  
  /// Interstitial ad frequency - REDUCED from 3 minutes to 10 minutes
  /// Reason: 3 minutes is too aggressive, causes user churn
  static const int interstitialFrequencyMinutes = 10;
  
  /// Minimum time between interstitials in milliseconds
  static const int minInterstitialGapMs = 10 * 60 * 1000; // 10 minutes
  
  /// Show interstitial after download completion (instead of during browsing)
  /// This is less intrusive
  static const bool showInterstitialAfterDownload = true;
  
  /// Max interstitials per session
  static const int maxInterstitialsPerSession = 3;
  
  // ==========================================
  // FREE TRIAL CONFIGURATION (NEW)
  // ==========================================
  
  /// Free trial duration in days
  static const int freeTrialDays = 7;
  
  /// Enable free trial for new users
  static const bool enableFreeTrial = true;
  
  // ==========================================
  // REFERRAL PROGRAM (NEW)
  // ==========================================
  
  /// Days of Pro given when user successfully refers a friend
  static const int referralRewardDays = 30;
  
  /// Enable referral program
  static const bool enableReferralProgram = true;
  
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
  static const double studentDiscountPercent = 30.0;
  
  // ==========================================
  // REWARDED AD CONFIGURATION
  // ==========================================
  
  /// Reward duration in hours after watching rewarded ad
  static const int rewardedAdUnlockHours = 24;
  
  /// Features unlocked by rewarded ad
  static const List<String> rewardedAdUnlocks = [
    'vault',
    '4k_quality',
    'batch_grabber',
  ];
}
