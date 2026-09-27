import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_downloader_app/config/env_config.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

enum PurchaseAttemptStatus { purchased, cancelled, failed }

class PurchaseAttemptResult {
  const PurchaseAttemptResult(this.status);

  final PurchaseAttemptStatus status;
}

enum RestoreAttemptStatus { restored, noPurchases, failed }

class RestoreAttemptResult {
  const RestoreAttemptResult(this.status);

  final RestoreAttemptStatus status;
}

abstract interface class PurchaseGateway {
  Future<void> configure(String apiKey);

  void addCustomerInfoUpdateListener(
    void Function(CustomerInfo customerInfo) listener,
  );

  Future<CustomerInfo> getCustomerInfo();

  Future<Offerings> getOfferings();

  Future<CustomerInfo> purchasePackage(Package package);

  Future<CustomerInfo> restorePurchases();
}

class _RevenueCatPurchaseGateway implements PurchaseGateway {
  @override
  Future<void> configure(String apiKey) async {
    await Purchases.setLogLevel(LogLevel.debug);
    await Purchases.configure(PurchasesConfiguration(apiKey));
  }

  @override
  void addCustomerInfoUpdateListener(
    void Function(CustomerInfo customerInfo) listener,
  ) {
    Purchases.addCustomerInfoUpdateListener(listener);
  }

  @override
  Future<CustomerInfo> getCustomerInfo() => Purchases.getCustomerInfo();

  @override
  Future<Offerings> getOfferings() => Purchases.getOfferings();

  @override
  Future<CustomerInfo> purchasePackage(Package package) =>
      Purchases.purchasePackage(package);

  @override
  Future<CustomerInfo> restorePurchases() => Purchases.restorePurchases();
}

class PurchaseService {
  PurchaseService(
    this._ref, {
    PurchaseGateway? gateway,
    Future<bool> Function(Uri uri)? launchExternal,
  })  : _gateway = gateway ?? _RevenueCatPurchaseGateway(),
        _launchExternal = launchExternal;

  final Ref _ref;
  final PurchaseGateway _gateway;
  final Future<bool> Function(Uri uri)? _launchExternal;

  Future<void>? _initialization;
  bool _configured = false;
  bool _listenerRegistered = false;

  /// Runs one recoverable initialization/reconciliation attempt.
  ///
  /// Only the current in-flight attempt is cached. A failed attempt is
  /// cleared so a later operation can retry without rebuilding the provider.
  Future<void> initialize() {
    final current = _initialization;
    if (current != null) return current;

    final attempt = _initializeOnce();
    _initialization = attempt;
    attempt.then<void>(
      (_) {
        if (identical(_initialization, attempt)) _initialization = null;
      },
      onError: (Object error, StackTrace stackTrace) {
        if (identical(_initialization, attempt)) _initialization = null;
      },
    );
    return attempt;
  }

  /// Resolves the RevenueCat public SDK API key from build-time defines.
  String get _revenueCatApiKey {
    if (kIsWeb) return 'web_placeholder_key';

    final value = EnvConfig.instance.getRevenueCatApiKey();
    if (value.isNotEmpty) return value;
    final envKey = Platform.isAndroid
        ? 'REVENUECAT_API_KEY_ANDROID'
        : 'REVENUECAT_API_KEY_IOS';
    if (kReleaseMode) {
      throw StateError(
        'Missing $envKey build configuration for RevenueCat.',
      );
    }
    debugPrint(
      'PurchaseService: $envKey not provided; IAP is disabled for this debug build.',
    );
    return Platform.isAndroid
        ? 'goog_PLACEHOLDER_DEV_ONLY'
        : 'appl_PLACEHOLDER_DEV_ONLY';
  }

  Future<void> _initializeOnce() async {
    final notifier = _ref.read(subscriptionProvider.notifier);
    if (kIsWeb) {
      debugPrint('PurchaseService: In-App Purchases not supported on Web.');
      await notifier.setEntitlementUnavailable();
      return;
    }

    try {
      if (!_configured) {
        await _gateway.configure(_revenueCatApiKey);
        _configured = true;
      }

      if (!_listenerRegistered) {
        _gateway.addCustomerInfoUpdateListener(_updateSubscriptionStatus);
        _listenerRegistered = true;
      }

      final customerInfo = await _gateway.getCustomerInfo();
      await _updateSubscriptionStatus(customerInfo);
    } catch (_) {
      // Resolve the loading state as an explicit failure rather than exposing
      // a provisional Free entitlement. The original error is rethrown so
      // callers can still surface retry UI and initialize() remains retryable.
      await notifier.setEntitlementLoadFailed();
      rethrow;
    }
  }

  Future<void> _updateSubscriptionStatus(CustomerInfo customerInfo) async {
    await _ref
        .read(subscriptionProvider.notifier)
        .updateFromCustomerInfo(customerInfo);
  }

  Future<List<Package>> getOfferings() async {
    await initialize();
    try {
      final offerings = await _gateway.getOfferings();
      return offerings.current?.availablePackages ?? [];
    } on PlatformException catch (error) {
      debugPrint('Error fetching offerings: ${error.message}');
      rethrow;
    }
  }

  Future<bool> openSubscriptionManagement() async {
    if (kIsWeb) return false;

    await initialize();
    try {
      final customerInfo = await _gateway.getCustomerInfo();
      await _updateSubscriptionStatus(customerInfo);

      final entitlement = customerInfo.entitlements.active['pro_access'];
      final productIdentifier = entitlement?.productIdentifier;
      final hasActiveRecurringSubscription =
          entitlement?.isActive == true &&
          productIdentifier != null &&
          entitlement?.periodType != PeriodType.prepaid &&
          customerInfo.activeSubscriptions.contains(productIdentifier);
      if (!hasActiveRecurringSubscription) return false;

      final managementUrl = customerInfo.managementURL;
      final uri = managementUrl == null ? null : Uri.tryParse(managementUrl);
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;

      final launch = _launchExternal ??
          (Uri value) => launchUrl(value, mode: LaunchMode.externalApplication);
      return launch(uri);
    } on PlatformException catch (error) {
      debugPrint('Could not open subscription management: ${error.message}');
      return false;
    }
  }

  Future<PurchaseAttemptResult> purchasePackage(Package package) async {
    // Initialization errors remain visible to the caller so the UI can offer
    // a truthful retry instead of treating an unconfigured SDK as cancellation.
    await initialize();
    try {
      final customerInfo = await _gateway.purchasePackage(package);
      await _updateSubscriptionStatus(customerInfo);
      final entitlement = customerInfo.entitlements.active['pro_access'];
      return PurchaseAttemptResult(
        entitlement?.isActive == true
            ? PurchaseAttemptStatus.purchased
            : PurchaseAttemptStatus.failed,
      );
    } on PlatformException catch (error) {
      if (_isPurchaseCancellation(error)) {
        return const PurchaseAttemptResult(PurchaseAttemptStatus.cancelled);
      }
      debugPrint('Purchase failed: ${error.message}');
      return const PurchaseAttemptResult(PurchaseAttemptStatus.failed);
    } catch (error) {
      debugPrint('Purchase failed: $error');
      return const PurchaseAttemptResult(PurchaseAttemptStatus.failed);
    }
  }

  Future<RestoreAttemptResult> restorePurchases() async {
    await initialize();
    try {
      final customerInfo = await _gateway.restorePurchases();
      await _updateSubscriptionStatus(customerInfo);
      final entitlement = customerInfo.entitlements.active['pro_access'];
      return RestoreAttemptResult(
        entitlement?.isActive == true
            ? RestoreAttemptStatus.restored
            : RestoreAttemptStatus.noPurchases,
      );
    } on PlatformException catch (error) {
      debugPrint('Restore failed: ${error.message}');
      return const RestoreAttemptResult(RestoreAttemptStatus.failed);
    } catch (error) {
      debugPrint('Restore failed: $error');
      return const RestoreAttemptResult(RestoreAttemptStatus.failed);
    }
  }

  bool _isPurchaseCancellation(PlatformException error) {
    try {
      return PurchasesErrorHelper.getErrorCode(error) ==
          PurchasesErrorCode.purchaseCancelledError;
    } catch (_) {
      return false;
    }
  }
}

