import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb, kReleaseMode;

/// Build-time environment configuration.
///
/// Client configuration is supplied with `--dart-define` so no `.env` file is
/// bundled into the application package. These values are public client-side
/// configuration, not a secret-storage mechanism.
class EnvConfig {
  EnvConfig._();

  static EnvConfig? _instance;
  static EnvConfig get instance => _instance ??= EnvConfig._();

  String get environment =>
      const String.fromEnvironment('ENVIRONMENT', defaultValue: 'development')
          .trim();

  bool get isDevelopment => environment == 'development';
  bool get isStaging => environment == 'staging';
  bool get isProduction => environment == 'production';

  /// Development and staging intentionally use Google test inventory.
  bool get useTestAds => !isProduction;

  String getBannerAdUnitId() {
    if (!isProduction) {
      return 'ca-app-pub-3940256099942544/6300978111';
    }
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return const String.fromEnvironment('ADMOB_BANNER_AD_UNIT_ID_ANDROID')
          .trim();
    }
    if (Platform.isIOS) {
      return const String.fromEnvironment('ADMOB_BANNER_AD_UNIT_ID_IOS').trim();
    }
    return '';
  }

  String getInterstitialAdUnitId() {
    if (!isProduction) {
      return 'ca-app-pub-3940256099942544/1033173712';
    }
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return const String.fromEnvironment(
        'ADMOB_INTERSTITIAL_AD_UNIT_ID_ANDROID',
      ).trim();
    }
    if (Platform.isIOS) {
      return const String.fromEnvironment(
        'ADMOB_INTERSTITIAL_AD_UNIT_ID_IOS',
      ).trim();
    }
    return '';
  }

  String getRewardedAdUnitId() {
    if (!isProduction) {
      return 'ca-app-pub-3940256099942544/5224354917';
    }
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return const String.fromEnvironment('ADMOB_REWARDED_AD_UNIT_ID_ANDROID')
          .trim();
    }
    if (Platform.isIOS) {
      return const String.fromEnvironment('ADMOB_REWARDED_AD_UNIT_ID_IOS')
          .trim();
    }
    return '';
  }

  String getRevenueCatApiKey() {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return const String.fromEnvironment('REVENUECAT_API_KEY_ANDROID').trim();
    }
    if (Platform.isIOS) {
      return const String.fromEnvironment('REVENUECAT_API_KEY_IOS').trim();
    }
    return '';
  }

  String get recaptchaV3SiteKey =>
      const String.fromEnvironment('RECAPTCHA_V3_SITE_KEY').trim();

  /// Release artifacts fail closed when required public SDK configuration was
  /// not supplied at build time.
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
        .where((entry) => entry.value.isEmpty)
        .map((entry) => entry.key)
        .toList(growable: false);
    if (missing.isNotEmpty) {
      throw StateError('Missing release configuration: ${missing.join(', ')}');
    }
  }

  bool get diagnosticsRequireConsent => true;

  bool get enableBatchGrabber => isProduction || isStaging;
  bool get enableCloudSync => false;
  bool get enableAdvancedPlayer => true;

  void printConfig() {
    debugPrint('''
📱 Environment: $environment
🔧 Development: $isDevelopment
📱 Test Ads: $useTestAds
🔒 Diagnostics consent required: $diagnosticsRequireConsent
    ''');
  }
}
