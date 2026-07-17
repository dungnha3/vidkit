import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/subscription_provider.dart';

// TODO: Replace with your actual RevenueCat API keys
const _revenueCatApiKey = 'goog_YOUR_REVENUECAT_API_KEY';

class PurchaseService {
  final Ref _ref;

  PurchaseService(this._ref) {
    _init();
  }

  Future<void> _init() async {
    await Purchases.setLogLevel(LogLevel.debug);
    await Purchases.configure(PurchasesConfiguration(_revenueCatApiKey));

    // Listen for purchase updates
    Purchases.addCustomerInfoUpdateListener((customerInfo) {
      _updateSubscriptionStatus(customerInfo);
    });
  }

  void _updateSubscriptionStatus(CustomerInfo customerInfo) {
    final bool isPro = customerInfo.entitlements.active.containsKey('pro_access');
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
}
