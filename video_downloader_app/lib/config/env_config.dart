import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment Configuration
/// 
/// Manages different configs for dev/staging/prod
/// Reads from .env file
class EnvConfig {
  static EnvConfig? _instance;
  static EnvConfig get instance {
    _instance ??= EnvConfig._();
    return _instance!;
  }

  EnvConfig._();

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

  // ==========================================
  // ENVIRONMENT DETECTION
  // ==========================================

  /// Current environment (development, staging, production)
  String get environment {
    final envVal = _getEnv('ENVIRONMENT', '');
    if (envVal.isNotEmpty) return envVal;
    return const String.fromEnvironment('ENVIRONMENT', defaultValue: 'development');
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
          final envVal = _getEnv('ADMOB_BANNER_AD_UNIT_ID_ANDROID', '');
          if (envVal.isNotEmpty) return envVal;
        } else if (Platform.isIOS) {
          final envVal = _getEnv('ADMOB_BANNER_AD_UNIT_ID_IOS', '');
          if (envVal.isNotEmpty) return envVal;
        }
      }
      return const String.fromEnvironment('ADMOB_BANNER_ID', defaultValue: '');
    }
    return 'ca-app-pub-3940256099942544/6300978111'; // Test ID
  }

  /// Interstitial ad unit ID
  String getInterstitialAdUnitId() {
    if (isProduction) {
      if (!kIsWeb) {
        if (Platform.isAndroid) {
          final envVal = _getEnv('ADMOB_INTERSTITIAL_AD_UNIT_ID_ANDROID', '');
          if (envVal.isNotEmpty) return envVal;
        } else if (Platform.isIOS) {
          final envVal = _getEnv('ADMOB_INTERSTITIAL_AD_UNIT_ID_IOS', '');
          if (envVal.isNotEmpty) return envVal;
        }
      }
      return const String.fromEnvironment('ADMOB_INTERSTITIAL_ID', defaultValue: '');
    }
    return 'ca-app-pub-3940256099942544/1033173712'; // Test ID
  }

  /// Rewarded ad unit ID
  String getRewardedAdUnitId() {
    if (isProduction) {
      if (!kIsWeb) {
        if (Platform.isAndroid) {
          final envVal = _getEnv('ADMOB_REWARDED_AD_UNIT_ID_ANDROID', '');
          if (envVal.isNotEmpty) return envVal;
        } else if (Platform.isIOS) {
          final envVal = _getEnv('ADMOB_REWARDED_AD_UNIT_ID_IOS', '');
          if (envVal.isNotEmpty) return envVal;
        }
      }
      return const String.fromEnvironment('ADMOB_REWARDED_ID', defaultValue: '');
    }
    return 'ca-app-pub-3940256099942544/5224354917'; // Test ID
  }

  // ==========================================
  // REVENUECAT CONFIGURATION
  // ==========================================

  String getRevenueCatApiKey() {
    if (!kIsWeb) {
      if (Platform.isAndroid) {
        final envVal = _getEnv('REVENUECAT_API_KEY_ANDROID', '');
        if (envVal.isNotEmpty) return envVal;
      } else if (Platform.isIOS) {
        final envVal = _getEnv('REVENUECAT_API_KEY_IOS', '');
        if (envVal.isNotEmpty) return envVal;
      }
    }
    if (isProduction) {
      return const String.fromEnvironment('REVENUECAT_API_KEY', defaultValue: '');
    }
    return const String.fromEnvironment('REVENUECAT_API_KEY_DEV', defaultValue: '');
  }

  // ==========================================
  // BACKEND API
  // ==========================================

  String getBackendBaseUrl() {
    if (isProduction) {
      return 'https://api.videodownload.app';
    } else if (isStaging) {
      return 'https://staging-api.videodownload.app';
    }
    return 'http://10.0.2.2:3000'; // Local development (Android emulator)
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
🔗 Backend: ${getBackendBaseUrl()}
📊 Analytics: $enableAnalytics
💥 Crashlytics: $enableCrashlytics
    ''');
  }
}

