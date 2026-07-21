import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/config/env_config.dart';
import 'package:video_downloader_app/config/monetization_config.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';

/// IMPROVED Ad Service with Better Frequency Control
/// 
/// CHANGES:
/// - Interstitial frequency: 3 min → 10 min
/// - Show ads after download completion (less intrusive)
/// - Max 3 interstitials per session
/// - Better timing logic
class AdService {

  AdService._();
  static AdService? _instance;
  static AdService get instance {
    _instance ??= AdService._();
    return _instance!;
  }

  // ==========================================
  // STATE MANAGEMENT
  // ==========================================

  InterstitialAd? _interstitialAd;
  BannerAd? _bannerAd;
  RewardedAd? _rewardedAd;

  DateTime? _lastInterstitialShown;
  int _interstitialsShownThisSession = 0;
  bool _isInitialized = false;

  // Ad Unit IDs from environment config (default to AdMob test IDs)
  String _bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  String _interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  String _rewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';

  // ==========================================
  // INITIALIZATION
  // ==========================================

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Load ad unit IDs from environment
    final envConfig = EnvConfig.instance;
    
    if (envConfig.useTestAds) {
      // Use test IDs for development
      _bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
      _interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
      _rewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';
      debugPrint('📱 Using TEST AdMob IDs');
    } else {
      // Use production IDs
      _bannerAdUnitId = envConfig.getBannerAdUnitId();
      _interstitialAdUnitId = envConfig.getInterstitialAdUnitId();
      _rewardedAdUnitId = envConfig.getRewardedAdUnitId();
      debugPrint('🚀 Using PRODUCTION AdMob IDs');
    }

    // Request UMP Consent (Required for EEA users)
    final params = ConsentRequestParameters();
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        if (await ConsentInformation.instance.isConsentFormAvailable()) {
          ConsentForm.loadConsentForm(
            (ConsentForm consentForm) async {
              final status = await ConsentInformation.instance.getConsentStatus();
              if (status == ConsentStatus.required) {
                consentForm.show((formError) {
                  // Consent gathering completed.
                });
              }
            },
            (formError) {
              debugPrint('ConsentForm Error: $formError');
            },
          );
        }
      },
      (formError) {
        debugPrint('ConsentInfoUpdate Error: $formError');
      },
    );

    // Initialize Mobile Ads regardless of consent status (AdMob SDK handles it internally based on user's choice)
    await MobileAds.instance.initialize();
    await _loadLastInterstitialTime();
    _isInitialized = true;

    // Preload ads
    await loadInterstitialAd();
    await loadRewardedAd();
    
    debugPrint('✅ AdService initialized');
  }

  // ==========================================
  // BANNER ADS
  // ==========================================

  Future<BannerAd?> loadBannerAd({
    required AdSize adSize,
    required Function(Ad ad) onAdLoaded,
    required Function(Ad ad, LoadAdError error) onAdFailedToLoad,
  }) async {
    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: onAdFailedToLoad,
        onAdOpened: (ad) => debugPrint('Banner ad opened'),
        onAdClosed: (ad) => debugPrint('Banner ad closed'),
      ),
    );

    await _bannerAd!.load();
    return _bannerAd;
  }

  void disposeBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = null;
  }

  // ==========================================
  // INTERSTITIAL ADS (IMPROVED LOGIC)
  // ==========================================

  /// Check if enough time has passed since last interstitial
  bool canShowInterstitial() {
    // Check session limit
    if (_interstitialsShownThisSession >= MonetizationConfig.maxInterstitialsPerSession) {
      debugPrint('Max interstitials per session reached');
      return false;
    }

    // Check time since last shown
    if (_lastInterstitialShown != null) {
      final timeSinceLastAd = DateTime.now().difference(_lastInterstitialShown!);
      if (timeSinceLastAd.inMilliseconds < MonetizationConfig.minInterstitialGapMs) {
        debugPrint('Too soon to show interstitial (${timeSinceLastAd.inMinutes} minutes since last)');
        return false;
      }
    }

    return true;
  }

  Future<void> loadInterstitialAd() async {
    await InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _setupInterstitialCallbacks(ad);
          debugPrint('Interstitial ad loaded');
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial ad failed to load: $error');
          _interstitialAd = null;
        },
      ),
    );
  }

  void _setupInterstitialCallbacks(InterstitialAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('Interstitial ad showed');
        _lastInterstitialShown = DateTime.now();
        _interstitialsShownThisSession++;
        _saveLastInterstitialTime();
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Interstitial ad dismissed');
        ad.dispose();
        _interstitialAd = null;
        // Preload next ad
        loadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: $error');
        ad.dispose();
        _interstitialAd = null;
      },
    );
  }

  /// Show interstitial ad if conditions are met.
  /// [subscription] is required — ads are never shown to Pro or trial users.
  Future<bool> showInterstitialAd({required SubscriptionState subscription}) async {
    // EntitlementService gate: never show ads to Pro/trial users
    if (!FeatureGate.showAds(subscription)) {
      debugPrint('AdService: skipping ad — user has Pro/trial access');
      return false;
    }

    if (!canShowInterstitial()) {
      return false;
    }

    if (_interstitialAd == null) {
      debugPrint('Interstitial ad not ready');
      await loadInterstitialAd();
      return false;
    }

    await _interstitialAd!.show();
    return true;
  }

  /// Show interstitial after download completion.
  /// [subscription] is required — ads are never shown to Pro or trial users.
  Future<void> showInterstitialAfterDownload({required SubscriptionState subscription}) async {
    if (MonetizationConfig.showInterstitialAfterDownload) {
      await Future.delayed(const Duration(seconds: 2));
      await showInterstitialAd(subscription: subscription);
    }
  }

  // ==========================================
  // REWARDED ADS
  // ==========================================

  Future<void> loadRewardedAd() async {
    await RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _setupRewardedCallbacks(ad);
          debugPrint('Rewarded ad loaded');
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded ad failed to load: $error');
          _rewardedAd = null;
        },
      ),
    );
  }

  void _setupRewardedCallbacks(RewardedAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) => debugPrint('Rewarded ad showed'),
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Rewarded ad dismissed');
        ad.dispose();
        _rewardedAd = null;
        // Preload next ad
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad failed to show: $error');
        ad.dispose();
        _rewardedAd = null;
      },
    );
  }

  /// Show rewarded ad and return reward
  Future<bool> showRewardedAd({
    required Function(RewardItem reward) onRewarded,
  }) async {
    if (_rewardedAd == null) {
      debugPrint('Rewarded ad not ready');
      return false;
    }

    var rewarded = false;

    await _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        debugPrint('User earned reward: ${reward.type} ${reward.amount}');
        onRewarded(reward);
        rewarded = true;
      },
    );

    return rewarded;
  }

  // ==========================================
  // PERSISTENCE
  // ==========================================

  Future<void> _saveLastInterstitialTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'last_interstitial_shown',
        _lastInterstitialShown?.toIso8601String() ?? '',
      );
    } catch (e) {
      debugPrint('Failed to save last interstitial time: $e');
    }
  }

  Future<void> _loadLastInterstitialTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timeString = prefs.getString('last_interstitial_shown');
      if (timeString != null && timeString.isNotEmpty) {
        _lastInterstitialShown = DateTime.parse(timeString);
      }
    } catch (e) {
      debugPrint('Failed to load last interstitial time: $e');
    }
  }

  // ==========================================
  // SESSION MANAGEMENT
  // ==========================================

  void resetSession() {
    _interstitialsShownThisSession = 0;
    debugPrint('Ad session reset');
  }

  // ==========================================
  // CLEANUP
  // ==========================================

  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
  }

  // ==========================================
  // HELPER METHODS
  // ==========================================

  String getTimeSinceLastInterstitial() {
    if (_lastInterstitialShown == null) {
      return 'Never shown';
    }

    final timeSince = DateTime.now().difference(_lastInterstitialShown!);
    if (timeSince.inMinutes < 1) {
      return 'Just now';
    } else if (timeSince.inMinutes < 60) {
      return '${timeSince.inMinutes} minutes ago';
    } else {
      return '${timeSince.inHours} hours ago';
    }
  }

  int getInterstitialsRemainingThisSession() {
    return MonetizationConfig.maxInterstitialsPerSession - _interstitialsShownThisSession;
  }
}

/// Provider for Ad Service
class AdServiceProvider {
  static AdService get instance => AdService.instance;
}
