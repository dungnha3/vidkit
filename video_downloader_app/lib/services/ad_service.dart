import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Service to manage AdMob ads.
/// Follows Task 7.5 spec.
class AdService {
  // Use test ad units for development. Replace with real ones for production.
  static String get bannerAdUnitId {
    if (kReleaseMode) {
      // return 'YOUR_REAL_BANNER_AD_UNIT_ID'; // TODO: Replace before prod
      return 'ca-app-pub-3940256099942544/6300978111'; // Test ID
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get interstitialAdUnitId {
    if (kReleaseMode) {
      // return 'YOUR_REAL_INTERSTITIAL_AD_UNIT_ID'; // TODO: Replace before prod
      return 'ca-app-pub-3940256099942544/1033173712'; // Test ID
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910';
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get rewardedAdUnitId {
    if (kReleaseMode) {
      // return 'YOUR_REAL_REWARDED_AD_UNIT_ID'; // TODO: Replace before prod
      return 'ca-app-pub-3940256099942544/5224354917'; // Test ID
    }
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/5224354917';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/1712485313';
    }
    throw UnsupportedError('Unsupported platform');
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
  void showRewardedAd({required Function onUserEarnedReward}) {
    if (_rewardedAd == null) {
      debugPrint('Warning: Rewarded ad is not loaded yet.');
      loadRewardedAd(); // Pre-load for next time
      return;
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
    _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
      onUserEarnedReward();
    });
    _rewardedAd = null;
  }
}
