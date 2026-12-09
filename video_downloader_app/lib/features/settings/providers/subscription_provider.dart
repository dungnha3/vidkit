import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ProAccessType { none, recurring, lifetime, other }

/// Subscription state backed by RevenueCat plus local rewarded-ad state.
class SubscriptionState {
  const SubscriptionState({
    this.isPro = false,
    this.proAccessType = ProAccessType.none,
    this.videoProPasses = 0,
    this.videoProPassReservationTaskId,
    this.isEntitlementLoaded = false,
    this.entitlementLoadFailed = false,
  });

  factory SubscriptionState.fromJson(Map<String, dynamic> json) {
    final persistedPasses = json['videoProPasses'];
    if (persistedPasses is num) {
      return SubscriptionState(
        videoProPasses: persistedPasses > 0 ? 1 : 0,
        videoProPassReservationTaskId:
            json['videoProPassReservationTaskId'] as String?,
      );
    }

    // Preserve one earned reward when migrating the former timed ad-free model.
    final now = DateTime.now().toUtc();
    final legacyExpiry = _tryParseDateTime(
      json['rewardedUnlockExpiry'],
    )?.toUtc();
    final hasActiveLegacyReward =
        json['hasRewardedUnlock'] == true &&
        legacyExpiry != null &&
        legacyExpiry.isAfter(now);
    return SubscriptionState(videoProPasses: hasActiveLegacyReward ? 1 : 0);
  }

  static DateTime? _tryParseDateTime(Object? value) {
    return value is String ? DateTime.tryParse(value) : null;
  }

  final bool isPro;
  final ProAccessType proAccessType;
  final int videoProPasses;
  final String? videoProPassReservationTaskId;

  /// True once the current RevenueCat reconciliation attempt has resolved.
  ///
  /// A resolved failure is represented separately by [entitlementLoadFailed]
  /// so consumers never have to treat an unknown paid entitlement as Free.
  final bool isEntitlementLoaded;
  final bool entitlementLoadFailed;

  // ==========================================
  // COMPUTED PROPERTIES
  // ==========================================

  bool get hasVideoProPass => videoProPasses > 0;

  bool get hasActiveRecurringSubscription =>
      isPro && proAccessType == ProAccessType.recurring;

  bool get hasLifetimePurchase =>
      isPro && proAccessType == ProAccessType.lifetime;

  /// Paid Pro access is authoritative only when RevenueCat says it is active.
  bool get hasProAccess => isPro;

  // ==========================================
  // COPY WITH
  // ==========================================

  SubscriptionState copyWith({
    bool? isPro,
    ProAccessType? proAccessType,
    int? videoProPasses,
    String? videoProPassReservationTaskId,
    bool clearVideoProPassReservation = false,
    bool? isEntitlementLoaded,
    bool? entitlementLoadFailed,
  }) {
    return SubscriptionState(
      isPro: isPro ?? this.isPro,
      proAccessType: proAccessType ?? this.proAccessType,
      videoProPasses: videoProPasses ?? this.videoProPasses,
      videoProPassReservationTaskId: clearVideoProPassReservation
          ? null
          : videoProPassReservationTaskId ?? this.videoProPassReservationTaskId,
      isEntitlementLoaded: isEntitlementLoaded ?? this.isEntitlementLoaded,
      entitlementLoadFailed:
          entitlementLoadFailed ?? this.entitlementLoadFailed,
    );
  }

  // ==========================================
  // SERIALIZATION
  // ==========================================

  Map<String, dynamic> toJson() {
    return {
      'videoProPasses': videoProPasses,
      if (videoProPassReservationTaskId != null)
        'videoProPassReservationTaskId': videoProPassReservationTaskId,
    };
  }
}

// ==========================================
// PROVIDER
// ==========================================

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
      SubscriptionNotifier.new,
    );

/// Returns whether [entitlement] reflects an active recurring subscription.
///
/// Google Play subscriptions with base plans appear in
/// `customerInfo.activeSubscriptions` as `<productId>:<basePlanId>`, whereas
/// legacy Android or App Store entries use `<productId>`.
bool hasActiveRecurringSubscriptionForEntitlement(
  CustomerInfo customerInfo,
  EntitlementInfo? entitlement,
) {
  final productIdentifier = entitlement?.productIdentifier;
  if (entitlement?.isActive != true ||
      productIdentifier == null ||
      productIdentifier.isEmpty ||
      entitlement?.periodType == PeriodType.prepaid) {
    return false;
  }

  final planIdentifier = entitlement?.productPlanIdentifier;
  if (planIdentifier != null && planIdentifier.isNotEmpty) {
    final compositeIdentifier = '$productIdentifier:$planIdentifier';
    return customerInfo.activeSubscriptions.any(
      (id) => id == compositeIdentifier || id == productIdentifier,
    );
  }

  final playPlanPrefix = '$productIdentifier:';
  return customerInfo.activeSubscriptions.any(
    (id) => id == productIdentifier || id.startsWith(playPlanPrefix),
  );
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  static const String _storageKey = 'subscription_state_v2';
  Future<void>? _initialization;

  @override
  SubscriptionState build() {
    _initialization = _loadFromStorage();
    return const SubscriptionState();
  }

  Future<void> _ensureInitialized() async {
    final initialization = _initialization;
    if (initialization != null) {
      await initialization;
    }
  }

  // ==========================================
  // PRO SUBSCRIPTION
  // ==========================================

  /// Applies the RevenueCat entitlement that controls the implemented Pro gates.
  Future<void> updateFromCustomerInfo(CustomerInfo customerInfo) async {
    await _ensureInitialized();
    final entitlement = customerInfo.entitlements.active['pro_access'];
    final isPro = entitlement?.isActive ?? false;
    final productIdentifier = entitlement?.productIdentifier;
    final isRecurring = hasActiveRecurringSubscriptionForEntitlement(
      customerInfo,
      entitlement,
    );
    final isLifetime =
        isPro &&
        !isRecurring &&
        entitlement?.expirationDate == null &&
        productIdentifier != null &&
        customerInfo.nonSubscriptionTransactions.any(
          (transaction) => transaction.productIdentifier == productIdentifier,
        );
    final accessType = !isPro
        ? ProAccessType.none
        : isRecurring
        ? ProAccessType.recurring
        : isLifetime
        ? ProAccessType.lifetime
        : ProAccessType.other;

    state = state.copyWith(
      isPro: isPro,
      proAccessType: accessType,
      isEntitlementLoaded: true,
      entitlementLoadFailed: false,
    );
  }

  // ==========================================
  // ONE-VIDEO PRO PASS
  // ==========================================

  /// Stores at most one pass earned from a rewarded ad.
  Future<void> grantVideoProPass() async {
    await _ensureInitialized();
    final previous = state;
    state = state.copyWith(videoProPasses: 1);
    if (!await _saveToStorage()) {
      state = previous;
      throw StateError('Could not persist the earned video Pro pass.');
    }
  }

  /// Durably reserves the pass for a task before that task is persisted.
  Future<bool> reserveVideoProPass(String taskId) async {
    await _ensureInitialized();
    if (!state.hasVideoProPass || state.videoProPassReservationTaskId != null) {
      return false;
    }
    final previous = state;
    state = state.copyWith(
      videoProPasses: 0,
      videoProPassReservationTaskId: taskId,
    );
    if (!await _saveToStorage()) {
      state = previous;
      return false;
    }
    return true;
  }

  /// Commits a reservation when its task exists, otherwise refunds the pass.
  Future<void> resolveVideoProPassReservation({
    required String taskId,
    required bool taskExists,
  }) async {
    await _ensureInitialized();
    if (state.videoProPassReservationTaskId != taskId) return;

    final previous = state;
    state = state.copyWith(
      videoProPasses: taskExists ? state.videoProPasses : 1,
      clearVideoProPassReservation: true,
    );
    if (!await _saveToStorage()) state = previous;
  }

  /// Repairs an interrupted reserve/insert sequence after app restart.
  Future<void> reconcileVideoProPassReservation(
    Iterable<String> persistedTaskIds,
  ) async {
    await _ensureInitialized();
    final taskId = state.videoProPassReservationTaskId;
    if (taskId == null) return;
    await resolveVideoProPassReservation(
      taskId: taskId,
      taskExists: persistedTaskIds.contains(taskId),
    );
  }

  // ==========================================
  // PERSISTENCE
  // ==========================================

  /// Completes the current entitlement attempt as failed without inventing a
  /// Free result. Local rewarded-pass hydration is awaited first so the
  /// failure marker cannot be overwritten by a late SharedPreferences load.
  Future<void> setEntitlementLoadFailed() async {
    await _ensureInitialized();
    state = state.copyWith(
      isEntitlementLoaded: true,
      entitlementLoadFailed: true,
    );
  }

  /// Marks paid entitlement as unsupported but authoritatively absent.
  /// Used on platforms where RevenueCat purchase support is intentionally off.
  Future<void> setEntitlementUnavailable() async {
    await _ensureInitialized();
    state = state.copyWith(
      isPro: false,
      proAccessType: ProAccessType.none,
      isEntitlementLoaded: true,
      entitlementLoadFailed: false,
    );
  }

  Future<bool> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(state.toJson());
      return prefs.setString(_storageKey, jsonString);
    } catch (e) {
      debugPrint('SubscriptionNotifier: failed to save state: $e');
      return false;
    }
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        state = SubscriptionState.fromJson(decoded);
        final sanitizedJson = jsonEncode(state.toJson());
        if (sanitizedJson != jsonString) {
          await prefs.setString(_storageKey, sanitizedJson);
        }
        debugPrint('SubscriptionNotifier: restored local subscription state');
      }
    } catch (e) {
      debugPrint('SubscriptionNotifier: failed to load state: $e');
    }
  }

  // ==========================================
  // LIFECYCLE
  // ==========================================

  /// Ensures persisted local access has been restored on app resume.
  Future<void> refreshSubscriptionState() async {
    await _ensureInitialized();
  }

  /// For debugging/testing - reset all subscription data
  Future<void> resetSubscriptionForTesting() async {
    await _ensureInitialized();
    state = const SubscriptionState();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}


