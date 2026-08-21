import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AnalyticsConsent { unknown, granted, denied }

/// Analytics & Remote Config Service
///
/// Centralized analytics tracking with Remote Config for A/B testing
class AnalyticsService {
  AnalyticsService._();
  static AnalyticsService? _instance;
  static AnalyticsService get instance {
    _instance ??= AnalyticsService._();
    return _instance!;
  }

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  bool _initialized = false;
  AnalyticsConsent _consent = AnalyticsConsent.unknown;

  // ==========================================
  // INITIALIZATION
  // ==========================================

  bool get analyticsEnabled => _consent == AnalyticsConsent.granted;
  AnalyticsConsent get consent => _consent;

  Future<void> setAnalyticsEnabled(bool enabled) async {
    _consent = enabled ? AnalyticsConsent.granted : AnalyticsConsent.denied;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('analytics_consent', _consent.name);
      await _analytics.setAnalyticsCollectionEnabled(enabled);
      await _crashlytics.setCrashlyticsCollectionEnabled(enabled);
      if (enabled && _initialized) {
        await _remoteConfig.fetchAndActivate();
      }
      debugPrint(
        '📊 Analytics/Crashlytics collection collection status set to: $enabled',
      );
    } catch (e) {
      debugPrint('Failed to set analytics enabled: $e');
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Load preference
      try {
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getString('analytics_consent');
        _consent = AnalyticsConsent.values.firstWhere(
          (value) => value.name == saved,
          orElse: () => AnalyticsConsent.unknown,
        );
      } catch (_) {
        _consent = AnalyticsConsent.unknown;
      }

      // Configure Remote Config
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(hours: 1),
        ),
      );

      // Set defaults
      await _setDefaults();

      if (analyticsEnabled) {
        await _remoteConfig.fetchAndActivate();
      }

      // Enable analytics & crashlytics collection based on user pref
      await _analytics.setAnalyticsCollectionEnabled(analyticsEnabled);
      await _crashlytics.setCrashlyticsCollectionEnabled(analyticsEnabled);

      _initialized = true;
      debugPrint(
        '✅ Analytics & Remote Config initialized (Consent: ${_consent.name})',
      );
    } catch (e) {
      debugPrint('❌ Analytics init error: $e');
    }
  }

  Future<void> _setDefaults() async {
    final defaults = {
      // Ad configuration
      'ad_interstitial_interval_min': 10,
      'ad_max_per_session': 3,
      'ad_show_after_download': true,

      // Free trial
      'free_trial_days': 7,
      'free_trial_enabled': true,

      // Feature flags
      'enable_batch_grabber': true,
      'enable_cloud_sync': false,
      'enable_advanced_player': true,

      // Monetization
      'referral_reward_days': 30,
      'lifetime_price_vnd': 599000,

      // UI experiments
      'onboarding_version': 'v2',
      'show_quality_selector': true,

      // Legal
      'youtube_blocked': true,
      'copyright_notice_required': true,
    };

    await _remoteConfig.setDefaults(defaults);
  }

  // ==========================================
  // ANALYTICS EVENTS
  // ==========================================

  /// Track onboarding funnel
  Future<void> trackOnboardingStep(
    String step, {
    Map<String, dynamic>? parameters,
  }) async {
    await _logEvent('onboarding_step', {'step': step, ...?parameters});
  }

  Future<void> trackOnboardingCompleted({bool trialStarted = false}) async {
    await _logEvent('onboarding_completed', {'trial_started': trialStarted});
  }

  /// Track download events
  Future<void> trackDownloadStarted({
    required String url,
    required String quality,
    required String source, // browser, clipboard, share, batch
    String? referrer,
  }) async {
    await _logEvent('download_started', {
      'quality': quality,
      'source': source,
      'has_referrer': referrer != null,
    });
  }

  Future<void> trackDownloadCompleted({
    required String url,
    required String quality,
    required int fileSize,
    required int durationSec,
    required String source,
  }) async {
    await _logEvent('download_completed', {
      'quality': quality,
      'file_size_mb': (fileSize / 1024 / 1024).round(),
      'duration_sec': durationSec,
      'source': source,
    });
  }

  Future<void> trackDownloadFailed({
    required String url,
    required String error,
    required String
    errorCategory, // network, server, notfound, permission, unsupported
  }) async {
    await _logEvent('download_failed', {
      'error_category': errorCategory,
      'error_message': error.substring(0, error.length.clamp(0, 100)),
    });
  }

  /// Track upgrade/conversion events
  Future<void> trackUpgradePromptShown({
    required String trigger, // vault, quality, batch, ad_limit
    required String plan, // monthly, yearly, lifetime
  }) async {
    await _logEvent('upgrade_prompt_shown', {'trigger': trigger, 'plan': plan});
  }

  Future<void> trackUpgradeCompleted({
    required String plan,
    required String productId,
    required double price,
    String? referralCode,
  }) async {
    await _logEvent('upgrade_completed', {
      'plan': plan,
      'product_id': productId,
      'price_usd': price,
      'has_referral': referralCode != null,
    });
  }

  Future<void> trackTrialActivated({String? source}) async {
    await _logEvent('trial_activated', {'source': source ?? 'onboarding'});
  }

  Future<void> trackTrialExpired() async {
    await _logEvent('trial_expired');
  }

  /// Track feature usage
  Future<void> trackFeatureUsed(
    String feature, {
    Map<String, dynamic>? parameters,
  }) async {
    await _logEvent('feature_used', {'feature': feature, ...?parameters});
  }

  /// Track ad events
  Future<void> trackAdShown(String adType, {String? placement}) async {
    await _logEvent('ad_shown', {
      'ad_type': adType,
      'placement': placement ?? 'unknown',
    });
  }

  Future<void> trackAdClicked(String adType) async {
    await _logEvent('ad_clicked', {'ad_type': adType});
  }

  Future<void> trackAdRewarded(String feature) async {
    await _logEvent('ad_rewarded', {'feature': feature});
  }

  /// Track share events
  Future<void> trackShare({
    required String contentType,
    required String destination,
  }) async {
    await _logEvent('content_shared', {
      'content_type': contentType, // video, url, multiple
      'destination': destination, // whatsapp, telegram, system
    });
  }

  /// Track vault usage
  Future<void> trackVaultAction(String action) async {
    await _logEvent('vault_action', {'action': action});
  }

  /// Track settings changes
  Future<void> trackSettingChanged(String setting, dynamic value) async {
    await _logEvent('setting_changed', {
      'setting': setting,
      'value': value.toString(),
    });
  }

  /// Track errors
  Future<void> trackError(
    String error, {
    String? context,
    bool fatal = false,
  }) async {
    await _logEvent('app_error', {
      'error': error.substring(0, error.length.clamp(0, 100)),
      'context': context ?? 'unknown',
      'fatal': fatal,
    });

    if (fatal) {
      await _crashlytics.recordError(
        Exception(error),
        StackTrace.current,
        fatal: true,
        information: [context ?? 'Unknown context'],
      );
    }
  }

  // ==========================================
  // USER PROPERTIES
  // ==========================================

  Future<void> setUserProperties({
    String? subscriptionStatus, // free, trial, pro
    int? downloadCount,
    int? totalFileSizeMB,
    String? preferredQuality,
    bool? hasVault,
    int? daysSinceInstall,
  }) async {
    if (subscriptionStatus != null) {
      await _analytics.setUserProperty(
        name: 'subscription_status',
        value: subscriptionStatus,
      );
    }
    if (downloadCount != null) {
      await _analytics.setUserProperty(
        name: 'download_count',
        value: downloadCount.toString(),
      );
    }
    if (totalFileSizeMB != null) {
      await _analytics.setUserProperty(
        name: 'total_size_mb',
        value: totalFileSizeMB.toString(),
      );
    }
    if (preferredQuality != null) {
      await _analytics.setUserProperty(
        name: 'preferred_quality',
        value: preferredQuality,
      );
    }
    if (hasVault != null) {
      await _analytics.setUserProperty(
        name: 'has_vault',
        value: hasVault.toString(),
      );
    }
    if (daysSinceInstall != null) {
      await _analytics.setUserProperty(
        name: 'days_since_install',
        value: daysSinceInstall.toString(),
      );
    }
  }

  // ==========================================
  // REMOTE CONFIG
  // ==========================================

  /// Get Remote Config value with type safety
  T getValue<T>(String key, T defaultValue) {
    try {
      final value = _remoteConfig.getValue(key);
      switch (T) {
        case int:
          return value.asInt() as T;
        case double:
          return value.asDouble() as T;
        case bool:
          return value.asBool() as T;
        case String:
          return value.asString() as T;
        default:
          return defaultValue;
      }
    } catch (e) {
      return defaultValue;
    }
  }

  /// Force fetch latest config
  Future<void> fetchConfig() async {
    if (!analyticsEnabled) return;
    await _remoteConfig.fetchAndActivate();
  }

  // Ad config getters
  int get interstitialIntervalMin =>
      getValue('ad_interstitial_interval_min', 10);
  int get maxInterstitialsPerSession => getValue('ad_max_per_session', 3);
  bool get showInterstitialAfterDownload =>
      getValue('ad_show_after_download', true);

  // Trial config
  int get freeTrialDays => getValue('free_trial_days', 7);
  bool get freeTrialEnabled => getValue('free_trial_enabled', true);

  // Feature flags
  bool get enableBatchGrabber => getValue('enable_batch_grabber', true);
  bool get enableCloudSync => getValue('enable_cloud_sync', false);
  bool get enableAdvancedPlayer => getValue('enable_advanced_player', true);

  // Monetization
  int get referralRewardDays => getValue('referral_reward_days', 30);
  int get lifetimePriceVND => getValue('lifetime_price_vnd', 599000);

  // Legal
  bool get youtubeBlocked => getValue('youtube_blocked', true);
  bool get copyrightNoticeRequired =>
      getValue('copyright_notice_required', true);

  // ==========================================
  // A/B TEST HELPERS
  // ==========================================

  String get onboardingVersion => getValue('onboarding_version', 'v2');
  bool get showQualitySelector => getValue('show_quality_selector', true);

  /// Get experiment variant
  String getExperimentVariant(
    String experimentName, {
    String defaultVariant = 'control',
  }) {
    return getValue('${experimentName}_variant', defaultVariant);
  }

  /// Check if user is in experiment
  bool isInExperiment(String experimentName) {
    return getValue('${experimentName}_enabled', false);
  }

  // ==========================================
  // PRIVATE HELPERS
  // ==========================================

  Future<void> _logEvent(
    String name, [
    Map<String, dynamic> parameters = const {},
  ]) async {
    if (!analyticsEnabled || !_initialized) return;

    try {
      await _analytics.logEvent(
        name: name,
        parameters: parameters.map((k, v) => MapEntry(k, _sanitizeValue(v))),
      );
    } catch (e) {
      debugPrint('Analytics log error: $e');
    }
  }

  dynamic _sanitizeValue(dynamic value) {
    if (value is String || value is num || value is bool) {
      return value;
    }
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _sanitizeValue(v)));
    }
    if (value is List) {
      return value.map(_sanitizeValue).toList();
    }
    return value.toString();
  }

  // ==========================================
  // DEBUG
  // ==========================================

  void printConfig() {
    if (!kDebugMode) return;

    debugPrint('''
📊 Remote Config Values:
  - interstitial_interval_min: $interstitialIntervalMin
  - free_trial_days: $freeTrialDays
  - enable_batch_grabber: $enableBatchGrabber
  - onboarding_version: $onboardingVersion
''');
  }
}

/// Provider for AnalyticsService
final analyticsProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService.instance;
});
