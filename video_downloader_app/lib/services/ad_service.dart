import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Service to manage AdMob ads.
/// Follows Task 7.5 spec.
class AdService {
  // Ad Unit IDs are read from the .env file so secrets are never hardcoded.
  // In debug mode, falls back to AdMob's official test IDs if .env is missing
  // or unset, so development keeps working out of the box.
  static const String _androidTestBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _androidTestInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _androidTestRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String _iosTestBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String _iosTestInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const String _iosTestRewarded = 'ca-app-pub-3940256099942544/1712485313';

  static String _resolve(String androidKey, String iosKey, String androidTest, String iosTest) {
    final envKey = Platform.isAndroid ? androidKey : iosKey;
    final testKey = Platform.isAndroid ? androidTest : iosTest;
    final value = dotenv.maybeGet(envKey);
    if (value != null && value.isNotEmpty) {
      return value;
    }
    // Production builds MUST ship a real ad unit ID; fall back to test IDs only
    // in debug so a missing .env never silently disables monetization in prod.
    if (kReleaseMode) {
      throw StateError(
        'Missing $envKey in .env â€” real AdMob ad unit ID required for release builds.',
      );
    }
    debugPrint('AdService: $envKey not set in .env, falling back to test ID.');
    return testKey;
  }

  static String get bannerAdUnitId {
    return _resolve(
      'ADMOB_BANNER_AD_UNIT_ID_ANDROID',
      'ADMOB_BANNER_AD_UNIT_ID_IOS',
      _androidTestBanner,
      _iosTestBanner,
    );
  }

  static String get interstitialAdUnitId {
    return _resolve(
      'ADMOB_INTERSTITIAL_AD_UNIT_ID_ANDROID',
      'ADMOB_INTERSTITIAL_AD_UNIT_ID_IOS',
      _androidTestInterstitial,
      _iosTestInterstitial,
    );
  }

  static String get rewardedAdUnitId {
    return _resolve(
      'ADMOB_REWARDED_AD_UNIT_ID_ANDROID',
      'ADMOB_REWARDED_AD_UNIT_ID_IOS',
      _androidTestRewarded,
      _iosTestRewarded,
    );
  }

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  /// Loads an interstitial ad.
  void loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Shows the interstitial ad if it's ready.
  void showInterstitialAd() {
    if (_interstitialAd == null) {
      debugPrint('Warning: Interstitial ad is not loaded yet.');
      loadInterstitialAd(); // Pre-load for next time
      return;
    }
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitialAd(); // Pre-load for next time
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('InterstitialAd failed to show: $error');
        ad.dispose();
        loadInterstitialAd();
      },
    );
    _interstitialAd!.show();
    _interstitialAd = null;
  }

  /// Loads a rewarded ad.
  void loadRewardedAd() {
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('RewardedAd failed to load: $error');
           _rewardedAd = null;
        },
      ),
    );
  }

  /// Shows the rewarded ad if it's ready.
  ///
  /// Returns `true` if the ad was shown, `false` if no ad was ready (the
  /// caller should surface this to the user so the "watch ad" button isn't a
  /// silent dead-end). A fresh ad is pre-loaded in either case. [onUserEarnedReward]
  /// is invoked only when the user actually earns the reward.
  Future<bool> showRewardedAd({required void Function() onUserEarnedReward}) async {
    if (_rewardedAd == null) {
      debugPrint('Warning: Rewarded ad is not loaded yet.');
      loadRewardedAd(); // Pre-load for next time
      return false;
    }
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewardedAd(); // Pre-load for next time
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('RewardedAd failed to show: $error');
        ad.dispose();
        loadRewardedAd();
      },
    );
    _rewardedAd!.show(onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
      onUserEarnedReward();
    });
    _rewardedAd = null;
    return true;
  }
}

