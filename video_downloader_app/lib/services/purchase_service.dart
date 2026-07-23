import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

class PurchaseService {

  PurchaseService(this._ref) {
    _init();
  }
  final Ref _ref;

  /// Resolves the RevenueCat public SDK API key for the current platform from .env.
  /// Falls back to a placeholder in debug mode so dev keeps working; in release,
  /// a missing key is a hard error â€” the app cannot monetize without it.
  String get _revenueCatApiKey {
    if (kIsWeb) {
      return 'web_placeholder_key';
    }
    final envKey = Platform.isAndroid ? 'REVENUECAT_API_KEY_ANDROID' : 'REVENUECAT_API_KEY_IOS';
    final value = dotenv.maybeGet(envKey);
    if (value != null && value.isNotEmpty) {
      return value;
    }
    if (kReleaseMode) {
      throw StateError(
        'Missing $envKey in .env — real RevenueCat API key required for release builds.',
      );
    }
    debugPrint('PurchaseService: $envKey not set in .env, IAP will not function until configured.');
    return Platform.isAndroid ? 'goog_PLACEHOLDER_DEV_ONLY' : 'appl_PLACEHOLDER_DEV_ONLY';
  }

  Future<void> _init() async {
    if (kIsWeb) {
      debugPrint('PurchaseService: In-App Purchases not supported on Web.');
      return;
    }
    await Purchases.setLogLevel(LogLevel.debug);
    await Purchases.configure(PurchasesConfiguration(_revenueCatApiKey));

    // Listen for purchase updates
    Purchases.addCustomerInfoUpdateListener(_updateSubscriptionStatus);
  }

  Future<void> _updateSubscriptionStatus(CustomerInfo customerInfo) async {
    final isPro = customerInfo.entitlements.active.containsKey('pro_access');
    _ref.read(subscriptionProvider.notifier).setPro(isPro);
  }

  Future<List<Package>> getOfferings() async {
    try {
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      return current?.availablePackages ?? [];
    } on PlatformException catch (e) {
      print('Error fetching offerings: ${e.message}');
      return [];
    }
  }

  Future<bool> purchasePackage(Package package) async {
    try {
      final customerInfo = await Purchases.purchasePackage(package);
      return customerInfo.entitlements.active.containsKey('pro_access');
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
        print('Purchase failed: ${e.message}');
      }
      return false;
    }
  }

  Future<bool> restorePurchases() async {
    try {
      final customerInfo = await Purchases.restorePurchases();
      final isPro = customerInfo.entitlements.active.containsKey('pro_access');
      _ref.read(subscriptionProvider.notifier).setPro(isPro);
      return isPro;
    } on PlatformException catch (e) {
      print('Restore failed: ${e.message}');
      return false;
    }
  }
}

