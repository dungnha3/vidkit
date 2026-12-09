import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/config/env_config.dart';
import 'package:video_downloader_app/config/monetization_config.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';

enum RewardedAdResult { earned, unavailable, dismissed, failedToShow }

enum PrivacyOptionsFormResult { completed, unavailable, failed }

/// IMPROVED Ad Service with Better Frequency Control
///
/// CHANGES:
/// - Interstitial frequency: 3 min → 10 min
/// - Show ads after download completion (less intrusive)
/// - Max 3 interstitials per session
/// - Better timing logic
class AdService {
  AdService._();
  @visibleForTesting
  static bool? testPrivacyOptionsRequiredOverride;

  static AdService? _instance;
  static AdService get instance {
    _instance ??= AdService._();
    return _instance!;
  }

  // ==========================================
  // STATE MANAGEMENT
  // ==========================================

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  final Set<BannerAd> _bannerAds = <BannerAd>{};
  final Map<Object, BannerAd> _bannerLoadsInFlight = <Object, BannerAd>{};
  final Set<VoidCallback> _authorizationListeners = <VoidCallback>{};

  DateTime? _lastInterstitialShown;
  int _interstitialsShownThisSession = 0;
  int _consentGeneration = 0;
  bool _isInitialized = false;
  bool _mobileAdsInitialized = false;
  bool _canRequestAds = false;
  bool _isInterstitialLoading = false;
  bool _isRewardedLoading = false;
  Future<void>? _initializationFuture;

  bool get adsMayBeRequested => _mobileAdsInitialized && _canRequestAds;
  int get consentGeneration => _consentGeneration;

  bool isAdGenerationAuthorized(int generation) {
    return generation == _consentGeneration && adsMayBeRequested;
  }

  void addAdAuthorizationListener(VoidCallback listener) {
    _authorizationListeners.add(listener);
  }

  void removeAdAuthorizationListener(VoidCallback listener) {
    _authorizationListeners.remove(listener);
  }

  // Ad Unit IDs from environment config (default to AdMob test IDs)
  String _bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  String _interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  String _rewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';

  // ==========================================
  // INITIALIZATION
  // ==========================================

  Future<void> initialize() async {
    if (_isInitialized) return;

    final initializationInProgress = _initializationFuture;
    if (initializationInProgress != null) {
      await initializationInProgress;
      return;
    }

    final initialization = _initializeConsentAndAds();
    _initializationFuture = initialization;
    try {
      await initialization;
    } finally {
      if (identical(_initializationFuture, initialization)) {
        _initializationFuture = null;
      }
    }
  }

  Future<void> _initializeConsentAndAds() async {
    await _loadLastInterstitialTime();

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

    try {
      await _requestConsentInfoUpdate();

      FormError? consentFormError;
      await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
        consentFormError = formError;
      });
      if (consentFormError != null) {
        throw StateError('Consent form failed: ${consentFormError!.message}');
      }

      await _refreshAdsAuthorization();
      _isInitialized = true;
      if (!_canRequestAds) {
        debugPrint('AdService: UMP has not authorized ad requests');
        return;
      }

      await Future.wait([loadInterstitialAd(), loadRewardedAd()]);
      debugPrint('✅ AdService initialized with UMP authorization');
    } catch (error) {
      _invalidateAllAds('Consent initialization failed: $error');
    }
  }

  Future<void> _requestConsentInfoUpdate() {
    final result = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        if (!result.isCompleted) result.complete();
      },
      (formError) {
        if (!result.isCompleted) {
          result.completeError(
            StateError('Consent info update failed: ${formError.message}'),
          );
        }
      },
    );
    return result.future;
  }

  Future<void> _refreshAdsAuthorization() async {
    final refreshGeneration = _consentGeneration;
    final canRequestAds = await ConsentInformation.instance.canRequestAds();
    if (refreshGeneration != _consentGeneration) return;
    if (!canRequestAds) {
      _invalidateAllAds('UMP has not authorized ad requests');
      return;
    }

    if (!_mobileAdsInitialized) {
      await MobileAds.instance.initialize();
      if (refreshGeneration != _consentGeneration) return;
      _mobileAdsInitialized = true;
    }
    _canRequestAds = true;
    _notifyAdAuthorizationListeners();
  }

  Future<bool> _ensureAdsMayBeRequested() async {
    if (!adsMayBeRequested && !_isInitialized) await initialize();
    return adsMayBeRequested;
  }

  Future<bool> arePrivacyOptionsRequired() async {
    if (testPrivacyOptionsRequiredOverride != null) {
      return testPrivacyOptionsRequiredOverride!;
    }
    try {
      await initialize();
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (error) {
      debugPrint('Privacy options status unavailable: $error');
      return false;
    }
  }

  Future<PrivacyOptionsFormResult> showPrivacyOptionsForm() async {
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      if (status != PrivacyOptionsRequirementStatus.required) {
        return PrivacyOptionsFormResult.unavailable;
      }

      _invalidateAllAds('Opening privacy options form');

      FormError? privacyOptionsError;
      await ConsentForm.showPrivacyOptionsForm((formError) {
        privacyOptionsError = formError;
      });
      if (privacyOptionsError != null) {
        _invalidateAllAds(
          'Privacy options form failed: ${privacyOptionsError!.message}',
        );
        return PrivacyOptionsFormResult.failed;
      }

      _invalidateAllAds('Privacy options changed');
      await _refreshAdsAuthorization();
      if (_canRequestAds) {
        await Future.wait([loadInterstitialAd(), loadRewardedAd()]);
      }
      return PrivacyOptionsFormResult.completed;
    } catch (error) {
      _invalidateAllAds('Privacy options failed: $error');
      return PrivacyOptionsFormResult.failed;
    }
  }

  void _invalidateAllAds(String reason) {
    _canRequestAds = false;
    _consentGeneration++;
    _isInterstitialLoading = false;
    _isRewardedLoading = false;

    final banners = Set<BannerAd>.of(_bannerAds);
    _bannerAds.clear();
    _bannerLoadsInFlight.clear();
    for (final banner in banners) {
      banner.dispose();
    }

    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _interstitialAd = null;
    _rewardedAd = null;
    _notifyAdAuthorizationListeners();
    debugPrint('AdService: ads disabled — $reason');
  }

  void _notifyAdAuthorizationListeners() {
    for (final listener in List<VoidCallback>.of(_authorizationListeners)) {
      try {
        listener();
      } catch (error) {
        debugPrint('Ad authorization listener failed: $error');
      }
    }
  }

  // ==========================================
  // BANNER ADS
  // ==========================================

  Future<bool> loadBannerAd({
    required Object owner,
    required AdSize adSize,
    required void Function(BannerAd ad, int generation) onAdLoaded,
    required void Function(BannerAd ad, LoadAdError error) onAdFailedToLoad,
  }) async {
    if (!await _ensureAdsMayBeRequested()) return false;
    if (_bannerLoadsInFlight.containsKey(owner)) return false;

    final loadGeneration = _consentGeneration;
    late final BannerAd bannerAd;
    bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (identical(_bannerLoadsInFlight[owner], bannerAd)) {
            _bannerLoadsInFlight.remove(owner);
          }
          if (!isAdGenerationAuthorized(loadGeneration)) {
            _bannerAds.remove(bannerAd);
            bannerAd.dispose();
            return;
          }
          onAdLoaded(bannerAd, loadGeneration);
        },
        onAdFailedToLoad: (ad, error) {
          if (identical(_bannerLoadsInFlight[owner], bannerAd)) {
            _bannerLoadsInFlight.remove(owner);
          }
          _bannerAds.remove(bannerAd);
          bannerAd.dispose();
          if (isAdGenerationAuthorized(loadGeneration)) {
            onAdFailedToLoad(bannerAd, error);
          }
        },
        onAdOpened: (ad) => debugPrint('Banner ad opened'),
        onAdClosed: (ad) => debugPrint('Banner ad closed'),
      ),
    );
    _bannerAds.add(bannerAd);
    _bannerLoadsInFlight[owner] = bannerAd;

    try {
      await bannerAd.load();
      return true;
    } catch (error) {
      if (identical(_bannerLoadsInFlight[owner], bannerAd)) {
        _bannerLoadsInFlight.remove(owner);
      }
      _bannerAds.remove(bannerAd);
      bannerAd.dispose();
      debugPrint('Banner ad failed to start loading: $error');
      return false;
    }
  }

  void releaseBannerAd(BannerAd ad) {
    _bannerLoadsInFlight.removeWhere((_, banner) => identical(banner, ad));
    _bannerAds.remove(ad);
    ad.dispose();
  }

  // ==========================================
  // INTERSTITIAL ADS (IMPROVED LOGIC)
  // ==========================================

  /// Check the centralized interval and session-cap policy.
  bool canShowInterstitial() {
    if (!_canRequestAds || !_mobileAdsInitialized) return false;

    // Check session limit
    if (_interstitialsShownThisSession >=
        MonetizationConfig.maxInterstitialsPerSession) {
      debugPrint('Max interstitials per session reached');
      return false;
    }

    // Check time since last shown.
    if (_lastInterstitialShown != null) {
      final timeSinceLastAd = DateTime.now().difference(
        _lastInterstitialShown!,
      );
      if (timeSinceLastAd.inMilliseconds <
          MonetizationConfig.minInterstitialGapMs) {
        final remainingMinutes =
            MonetizationConfig.interstitialFrequencyMinutes -
            timeSinceLastAd.inMinutes;
        debugPrint(
          'Too soon to show interstitial '
          '($remainingMinutes minutes remaining)',
        );
        return false;
      }
    }

    return true;
  }

  Future<void> loadInterstitialAd() async {
    if (!await _ensureAdsMayBeRequested() ||
        _interstitialAd != null ||
        _isInterstitialLoading) {
      return;
    }

    final loadGeneration = _consentGeneration;
    _isInterstitialLoading = true;

    try {
      await InterstitialAd.load(
        adUnitId: _interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (loadGeneration == _consentGeneration) {
              _isInterstitialLoading = false;
            }
            if (!isAdGenerationAuthorized(loadGeneration)) {
              ad.dispose();
              return;
            }
            _interstitialAd = ad;
            _setupInterstitialCallbacks(ad, loadGeneration);
            debugPrint('Interstitial ad loaded');
          },
          onAdFailedToLoad: (error) {
            if (loadGeneration != _consentGeneration) return;
            _isInterstitialLoading = false;
            debugPrint('Interstitial ad failed to load: $error');
            _interstitialAd = null;
          },
        ),
      );
    } catch (error) {
      if (loadGeneration == _consentGeneration) {
        _isInterstitialLoading = false;
      }
      debugPrint('Interstitial ad failed to start loading: $error');
    }
  }

  void _setupInterstitialCallbacks(InterstitialAd ad, int generation) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        if (!isAdGenerationAuthorized(generation)) return;
        debugPrint('Interstitial ad showed');
        _lastInterstitialShown = DateTime.now();
        _interstitialsShownThisSession++;
        _saveLastInterstitialTime();
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Interstitial ad dismissed');
        ad.dispose();
        if (identical(_interstitialAd, ad)) {
          _interstitialAd = null;
        }
        if (isAdGenerationAuthorized(generation)) {
          loadInterstitialAd();
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: $error');
        ad.dispose();
        if (identical(_interstitialAd, ad)) {
          _interstitialAd = null;
        }
      },
    );
  }

  /// Show interstitial ad if conditions are met.
  /// [subscription] is required so paid Pro access remains ad-free.
  Future<bool> showInterstitialAd({
    required SubscriptionState subscription,
  }) async {
    // A one-video rewarded pass does not change global ad eligibility.
    if (!FeatureGate.showAds(subscription)) {
      debugPrint('AdService: skipping ad — user has ad-free access');
      return false;
    }

    if (!await _ensureAdsMayBeRequested()) return false;

    if (!canShowInterstitial()) {
      return false;
    }

    final generation = _consentGeneration;
    final ad = _interstitialAd;
    if (ad == null) {
      debugPrint('Interstitial ad not ready');
      await loadInterstitialAd();
      return false;
    }

    if (!isAdGenerationAuthorized(generation)) return false;
    await ad.show();
    return true;
  }

  /// Consider an interstitial after completion feedback has finished.
  /// [subscription] is required so paid Pro access remains ad-free.
  Future<void> showInterstitialAfterDownload({
    required SubscriptionState subscription,
  }) async {
    if (MonetizationConfig.showInterstitialAfterDownload) {
      await showInterstitialAd(subscription: subscription);
    }
  }

  // ==========================================
  // REWARDED ADS
  // ==========================================

  Future<void> loadRewardedAd() async {
    if (!await _ensureAdsMayBeRequested() ||
        _rewardedAd != null ||
        _isRewardedLoading) {
      return;
    }

    final loadGeneration = _consentGeneration;
    _isRewardedLoading = true;

    try {
      await RewardedAd.load(
        adUnitId: _rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (loadGeneration == _consentGeneration) {
              _isRewardedLoading = false;
            }
            if (!isAdGenerationAuthorized(loadGeneration)) {
              ad.dispose();
              return;
            }
            _rewardedAd = ad;
            debugPrint('Rewarded ad loaded');
          },
          onAdFailedToLoad: (error) {
            if (loadGeneration != _consentGeneration) return;
            _isRewardedLoading = false;
            debugPrint('Rewarded ad failed to load: $error');
            _rewardedAd = null;
          },
        ),
      );
    } catch (error) {
      if (loadGeneration == _consentGeneration) {
        _isRewardedLoading = false;
      }
      debugPrint('Rewarded ad failed to start loading: $error');
    }
  }

  /// Shows a rewarded ad and resolves only from its SDK lifecycle callbacks.
  Future<RewardedAdResult> showRewardedAd({
    required Future<void> Function(RewardItem reward) onRewarded,
  }) async {
    if (!await _ensureAdsMayBeRequested()) {
      return RewardedAdResult.unavailable;
    }

    final generation = _consentGeneration;
    final ad = _rewardedAd;
    if (ad == null) {
      debugPrint('Rewarded ad not ready');
      await loadRewardedAd();
      return RewardedAdResult.unavailable;
    }

    final result = Completer<RewardedAdResult>();
    var rewardEarned = false;

    void disposeAndReload(Ad ad) {
      ad.dispose();
      if (identical(_rewardedAd, ad)) {
        _rewardedAd = null;
      }
      if (isAdGenerationAuthorized(generation)) {
        loadRewardedAd();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) => debugPrint('Rewarded ad showed'),
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Rewarded ad dismissed');
        disposeAndReload(ad);
        if (!rewardEarned && !result.isCompleted) {
          result.complete(RewardedAdResult.dismissed);
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad failed to show: $error');
        disposeAndReload(ad);
        if (!result.isCompleted) {
          result.complete(RewardedAdResult.failedToShow);
        }
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (ad, reward) async {
          if (!isAdGenerationAuthorized(generation)) {
            if (!result.isCompleted) {
              result.complete(RewardedAdResult.failedToShow);
            }
            return;
          }
          rewardEarned = true;
          debugPrint('User earned reward: ${reward.type} ${reward.amount}');
          try {
            await onRewarded(reward);
            if (!result.isCompleted) {
              result.complete(RewardedAdResult.earned);
            }
          } catch (error) {
            debugPrint('Rewarded ad grant failed: $error');
            if (!result.isCompleted) {
              result.complete(RewardedAdResult.failedToShow);
            }
          }
        },
      );
    } catch (error) {
      debugPrint('Rewarded ad failed to start: $error');
      disposeAndReload(ad);
      if (!result.isCompleted) {
        result.complete(RewardedAdResult.failedToShow);
      }
    }

    return result.future;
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
    _invalidateAllAds('Ad service disposed');
    _authorizationListeners.clear();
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
    return MonetizationConfig.maxInterstitialsPerSession -
        _interstitialsShownThisSession;
  }
}
