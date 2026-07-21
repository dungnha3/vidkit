import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/config/monetization_config.dart';

/// IMPROVED Subscription State with Free Trial, Rewarded Unlock Expiry, and Referral
class SubscriptionState {

  const SubscriptionState({
    this.isPro = false,
    this.hasRewardedUnlock = false,
    this.rewardedUnlockExpiry,
    this.hasUsedFreeTrial = false,
    this.freeTrialStartDate,
    this.freeTrialEndDate,
    this.referralCount = 0,
    this.referralProExpiry,
  });

  factory SubscriptionState.fromJson(Map<String, dynamic> json) {
    return SubscriptionState(
      isPro: json['isPro'] ?? false,
      hasRewardedUnlock: json['hasRewardedUnlock'] ?? false,
      rewardedUnlockExpiry: json['rewardedUnlockExpiry'] != null
          ? DateTime.parse(json['rewardedUnlockExpiry'])
          : null,
      hasUsedFreeTrial: json['hasUsedFreeTrial'] ?? false,
      freeTrialStartDate: json['freeTrialStartDate'] != null
          ? DateTime.parse(json['freeTrialStartDate'])
          : null,
      freeTrialEndDate: json['freeTrialEndDate'] != null
          ? DateTime.parse(json['freeTrialEndDate'])
          : null,
      referralCount: json['referralCount'] ?? 0,
      referralProExpiry: json['referralProExpiry'] != null
          ? DateTime.parse(json['referralProExpiry'])
          : null,
    );
  }
  final bool isPro;
  final bool hasRewardedUnlock;
  final DateTime? rewardedUnlockExpiry;
  
  // Free trial fields
  final bool hasUsedFreeTrial;
  final DateTime? freeTrialStartDate;
  final DateTime? freeTrialEndDate;
  
  // Referral program
  final int referralCount;
  final DateTime? referralProExpiry;

  // ==========================================
  // COMPUTED PROPERTIES
  // ==========================================

  /// Is user currently in free trial period?
  bool get isInFreeTrial {
    if (!hasUsedFreeTrial || freeTrialEndDate == null) return false;
    return DateTime.now().isBefore(freeTrialEndDate!);
  }

  /// Is rewarded unlock still valid?
  bool get isRewardedUnlockExpired {
    if (!hasRewardedUnlock || rewardedUnlockExpiry == null) return true;
    return DateTime.now().isAfter(rewardedUnlockExpiry!);
  }

  /// Is user Pro (either paid or from referral)?
  bool get hasProAccess {
    if (isPro) return true;
    if (isInFreeTrial) return true;
    if (referralProExpiry != null && DateTime.now().isBefore(referralProExpiry!)) {
      return true;
    }
    return false;
  }

  /// Days remaining in free trial
  int get freeTrialDaysRemaining {
    if (!isInFreeTrial || freeTrialEndDate == null) return 0;
    final remaining = freeTrialEndDate!.difference(DateTime.now()).inDays;
    return remaining > 0 ? remaining : 0;
  }

  /// Hours remaining for rewarded unlock
  int get rewardedUnlockHoursRemaining {
    if (isRewardedUnlockExpired || rewardedUnlockExpiry == null) return 0;
    final remaining = rewardedUnlockExpiry!.difference(DateTime.now()).inHours;
    return remaining > 0 ? remaining : 0;
  }

  // ==========================================
  // COPY WITH
  // ==========================================

  SubscriptionState copyWith({
    bool? isPro,
    bool? hasRewardedUnlock,
    DateTime? rewardedUnlockExpiry,
    bool? hasUsedFreeTrial,
    DateTime? freeTrialStartDate,
    DateTime? freeTrialEndDate,
    int? referralCount,
    DateTime? referralProExpiry,
  }) {
    return SubscriptionState(
      isPro: isPro ?? this.isPro,
      hasRewardedUnlock: hasRewardedUnlock ?? this.hasRewardedUnlock,
      rewardedUnlockExpiry: rewardedUnlockExpiry ?? this.rewardedUnlockExpiry,
      hasUsedFreeTrial: hasUsedFreeTrial ?? this.hasUsedFreeTrial,
      freeTrialStartDate: freeTrialStartDate ?? this.freeTrialStartDate,
      freeTrialEndDate: freeTrialEndDate ?? this.freeTrialEndDate,
      referralCount: referralCount ?? this.referralCount,
      referralProExpiry: referralProExpiry ?? this.referralProExpiry,
    );
  }

  // ==========================================
  // SERIALIZATION
  // ==========================================

  Map<String, dynamic> toJson() {
    return {
      'isPro': isPro,
      'hasRewardedUnlock': hasRewardedUnlock,
      'rewardedUnlockExpiry': rewardedUnlockExpiry?.toIso8601String(),
      'hasUsedFreeTrial': hasUsedFreeTrial,
      'freeTrialStartDate': freeTrialStartDate?.toIso8601String(),
      'freeTrialEndDate': freeTrialEndDate?.toIso8601String(),
      'referralCount': referralCount,
      'referralProExpiry': referralProExpiry?.toIso8601String(),
    };
  }
}

// ==========================================
// PROVIDER
// ==========================================

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(SubscriptionNotifier.new);

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  static const String _storageKey = 'subscription_state_v2';

  @override
  SubscriptionState build() {
    _loadFromStorage();
    return const SubscriptionState();
  }

  // ==========================================
  // PRO SUBSCRIPTION
  // ==========================================

  /// Set Pro entitlement (from RevenueCat listener)
  Future<void> setPro(bool isPro) async {
    state = state.copyWith(isPro: isPro);
    await _saveToStorage();
  }

  // ==========================================
  // FREE TRIAL
  // ==========================================

  /// Start free trial for new users
  Future<bool> startFreeTrial() async {
    if (state.hasUsedFreeTrial || state.isPro) {
      return false; // Already used or already Pro
    }

    final now = DateTime.now();
    final endDate = now.add(const Duration(days: MonetizationConfig.freeTrialDays));

    state = state.copyWith(
      hasUsedFreeTrial: true,
      freeTrialStartDate: now,
      freeTrialEndDate: endDate,
    );

    await _saveToStorage();
    return true;
  }

  /// Check if trial has expired and update state
  Future<void> checkTrialExpiry() async {
    if (state.isInFreeTrial) {
      if (state.freeTrialEndDate != null &&
          DateTime.now().isAfter(state.freeTrialEndDate!)) {
        // Trial expired, trigger UI notification
        await _saveToStorage();
      }
    }
  }

  // ==========================================
  // REWARDED AD UNLOCK
  // ==========================================

  /// Grant temporary unlock after watching rewarded ad
  Future<void> grantRewardedUnlock() async {
    final expiry = DateTime.now().add(
      const Duration(hours: MonetizationConfig.rewardedAdUnlockHours),
    );

    state = state.copyWith(
      hasRewardedUnlock: true,
      rewardedUnlockExpiry: expiry,
    );

    await _saveToStorage();
  }

  /// Clear rewarded unlock
  Future<void> clearRewardedUnlock() async {
    state = state.copyWith(
      hasRewardedUnlock: false,
    );
    await _saveToStorage();
  }

  /// Check if rewarded unlock has expired
  Future<void> checkRewardedUnlockExpiry() async {
    if (state.hasRewardedUnlock && state.isRewardedUnlockExpired) {
      await clearRewardedUnlock();
    }
  }

  // ==========================================
  // REFERRAL PROGRAM
  // ==========================================

  /// User successfully referred a friend
  Future<void> recordReferral() async {
    final newCount = state.referralCount + 1;
    
    // Grant 30 days of Pro access
    final now = DateTime.now();
    final currentExpiry = state.referralProExpiry;
    
    final newExpiry = currentExpiry != null && currentExpiry.isAfter(now)
        ? currentExpiry.add(const Duration(days: MonetizationConfig.referralRewardDays))
        : now.add(const Duration(days: MonetizationConfig.referralRewardDays));

    state = state.copyWith(
      referralCount: newCount,
      referralProExpiry: newExpiry,
    );

    await _saveToStorage();
  }

  /// Get user's referral code (based on device ID or generated)
  String getReferralCode() {
    // In real implementation, this would be generated from user ID or device ID
    return 'REF';
  }

  // ==========================================
  // PERSISTENCE
  // ==========================================

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(state.toJson());
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      debugPrint('SubscriptionNotifier: failed to save state: $e');
    }
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        state = SubscriptionState.fromJson(decoded);
        debugPrint('SubscriptionNotifier: restored state isPro=${state.isPro}, trial=${state.isInFreeTrial}');
      }
    } catch (e) {
      debugPrint('SubscriptionNotifier: failed to load state: $e');
    }
  }

  // ==========================================
  // LIFECYCLE
  // ==========================================

  /// Call this periodically (e.g., on app resume) to check expiries
  Future<void> refreshSubscriptionState() async {
    await checkTrialExpiry();
    await checkRewardedUnlockExpiry();
  }

  /// For debugging/testing - reset all subscription data
  Future<void> resetSubscriptionForTesting() async {
    state = const SubscriptionState();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
