import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb, kReleaseMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment Configuration
///
/// Manages different configs for dev/staging/prod
/// Reads from .env file
class EnvConfig {
  EnvConfig._();
  static EnvConfig? _instance;
  static EnvConfig get instance {
    _instance ??= EnvConfig._();
    return _instance!;
  }

  String _getEnv(String key, String defaultValue) {
    try {
      final val = dotenv.maybeGet(key);
      if (val != null && val.isNotEmpty) {
        return val;
      }
    } catch (e) {
      // dotenv might not be initialized yet
    }
    return defaultValue;
  }

  String _configuredValue(String key, String dartDefine) {
    final fileValue = _getEnv(key, '');
    return fileValue.isNotEmpty ? fileValue : dartDefine;
  }

  // ==========================================
  // ENVIRONMENT DETECTION
  // ==========================================

  /// Current environment (development, staging, production)
  String get environment {
    return _configuredValue(
      'ENVIRONMENT',
      const String.fromEnvironment('ENVIRONMENT', defaultValue: 'development'),
    );
  }

  bool get isDevelopment => environment == 'development';
  bool get isStaging => environment == 'staging';
  bool get isProduction => environment == 'production';

  // ==========================================
  // ADMOB CONFIGURATION
  // ==========================================

  /// Use test ads (development/staging)
  bool get useTestAds => isDevelopment || isStaging;

  /// Banner ad unit ID
  String getBannerAdUnitId() {
    if (isProduction) {
      if (!kIsWeb) {
        if (Platform.isAndroid) {
          final envVal = _configuredValue(
            'ADMOB_BANNER_AD_UNIT_ID_ANDROID',
            const String.fromEnvironment('ADMOB_BANNER_AD_UNIT_ID_ANDROID'),
          );
          if (envVal.isNotEmpty) return envVal;
        } else if (Platform.isIOS) {
          final envVal = _configuredValue(
            'ADMOB_BANNER_AD_UNIT_ID_IOS',
            const String.fromEnvironment('ADMOB_BANNER_AD_UNIT_ID_IOS'),
          );
          if (envVal.isNotEmpty) return envVal;
        }
      }
      return '';
    }
    return 'ca-app-pub-3940256099942544/6300978111'; // Test ID
  }

  /// Interstitial ad unit ID
  String getInterstitialAdUnitId() {
    if (isProduction) {
      if (!kIsWeb) {
        if (Platform.isAndroid) {
          final envVal = _configuredValue(
            'ADMOB_INTERSTITIAL_AD_UNIT_ID_ANDROID',
            const String.fromEnvironment(
              'ADMOB_INTERSTITIAL_AD_UNIT_ID_ANDROID',
            ),
          );
          if (envVal.isNotEmpty) return envVal;
        } else if (Platform.isIOS) {
          final envVal = _configuredValue(
            'ADMOB_INTERSTITIAL_AD_UNIT_ID_IOS',
            const String.fromEnvironment('ADMOB_INTERSTITIAL_AD_UNIT_ID_IOS'),
          );
          if (envVal.isNotEmpty) return envVal;
        }
      }
      return '';
    }
    return 'ca-app-pub-3940256099942544/1033173712'; // Test ID
  }

  /// Rewarded ad unit ID
  String getRewardedAdUnitId() {
    if (isProduction) {
      if (!kIsWeb) {
        if (Platform.isAndroid) {
          final envVal = _configuredValue(
            'ADMOB_REWARDED_AD_UNIT_ID_ANDROID',
            const String.fromEnvironment('ADMOB_REWARDED_AD_UNIT_ID_ANDROID'),
          );
          if (envVal.isNotEmpty) return envVal;
        } else if (Platform.isIOS) {
          final envVal = _configuredValue(
            'ADMOB_REWARDED_AD_UNIT_ID_IOS',
            const String.fromEnvironment('ADMOB_REWARDED_AD_UNIT_ID_IOS'),
          );
          if (envVal.isNotEmpty) return envVal;
        }
      }
      return '';
    }
    return 'ca-app-pub-3940256099942544/5224354917'; // Test ID
  }

  // ==========================================
  // REVENUECAT CONFIGURATION
  // ==========================================

  String getRevenueCatApiKey() {
    if (!kIsWeb) {
      if (Platform.isAndroid) {
        final envVal = _configuredValue(
          'REVENUECAT_API_KEY_ANDROID',
          const String.fromEnvironment('REVENUECAT_API_KEY_ANDROID'),
        );
        if (envVal.isNotEmpty) return envVal;
      } else if (Platform.isIOS) {
        final envVal = _configuredValue(
          'REVENUECAT_API_KEY_IOS',
          const String.fromEnvironment('REVENUECAT_API_KEY_IOS'),
        );
        if (envVal.isNotEmpty) return envVal;
      }
    }
    if (isProduction) {
      return const String.fromEnvironment('REVENUECAT_API_KEY');
    }
    return const String.fromEnvironment('REVENUECAT_API_KEY_DEV');
  }

  String get recaptchaV3SiteKey => _configuredValue(
    'RECAPTCHA_V3_SITE_KEY',
    const String.fromEnvironment('RECAPTCHA_V3_SITE_KEY'),
  );

  /// Production artifacts must never silently use missing credentials.
  void validateReleaseConfiguration() {
    if (!kReleaseMode) return;
    if (!isProduction) {
      throw StateError('Release builds require ENVIRONMENT=production.');
    }

    final required = <String, String>{
      if (kIsWeb) 'RECAPTCHA_V3_SITE_KEY': recaptchaV3SiteKey,
      if (!kIsWeb && Platform.isAndroid) ...{
        'ADMOB_BANNER_AD_UNIT_ID_ANDROID': getBannerAdUnitId(),
        'ADMOB_INTERSTITIAL_AD_UNIT_ID_ANDROID': getInterstitialAdUnitId(),
        'ADMOB_REWARDED_AD_UNIT_ID_ANDROID': getRewardedAdUnitId(),
        'REVENUECAT_API_KEY_ANDROID': getRevenueCatApiKey(),
      },
      if (!kIsWeb && Platform.isIOS) ...{
        'ADMOB_BANNER_AD_UNIT_ID_IOS': getBannerAdUnitId(),
        'ADMOB_INTERSTITIAL_AD_UNIT_ID_IOS': getInterstitialAdUnitId(),
        'ADMOB_REWARDED_AD_UNIT_ID_IOS': getRewardedAdUnitId(),
        'REVENUECAT_API_KEY_IOS': getRevenueCatApiKey(),
      },
    };
    final missing = required.entries
        .where((entry) => entry.value.trim().isEmpty)
        .map((entry) => entry.key)
        .toList();
    if (missing.isNotEmpty) {
      throw StateError('Missing release configuration: ${missing.join(', ')}');
    }
  }

  // ==========================================
  // FIREBASE CONFIGURATION
  // ==========================================

  String getFirebaseProjectId() {
    if (isProduction) {
      return 'videodownload-prod';
    } else if (isStaging) {
      return 'videodownload-staging';
    }
    return 'videodownload-dev';
  }

  // ==========================================
  // ANALYTICS & TRACKING
  // ==========================================

  bool get enableAnalytics => isProduction || isStaging;
  bool get enableCrashlytics => true; // Always enable crash reporting

  // ==========================================
  // FEATURE FLAGS
  // ==========================================

  bool get enableBatchGrabber => isProduction || isStaging;
  bool get enableCloudSync => isProduction;
  bool get enableAdvancedPlayer => true;

  // ==========================================
  // DEBUG
  // ==========================================

  void printConfig() {
    debugPrint('''
📱 Environment: $environment
🔧 Development: $isDevelopment
📱 Test Ads: $useTestAds
📊 Analytics: $enableAnalytics
💥 Crashlytics: $enableCrashlytics
    ''');
  }
}
