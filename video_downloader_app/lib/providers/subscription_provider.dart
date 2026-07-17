import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable subscription status: Pro entitlement + temporary rewarded unlock.
class SubscriptionState {
  final bool isPro;
  final bool hasRewardedUnlock;

  const SubscriptionState({this.isPro = false, this.hasRewardedUnlock = false});

  SubscriptionState copyWith({bool? isPro, bool? hasRewardedUnlock}) {
    return SubscriptionState(
      isPro: isPro ?? this.isPro,
      hasRewardedUnlock: hasRewardedUnlock ?? this.hasRewardedUnlock,
    );
  }
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(SubscriptionNotifier.new);

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  @override
  SubscriptionState build() => const SubscriptionState();

  /// Set Pro entitlement (from RevenueCat listener in Task 7.6).
  void setPro(bool isPro) => state = state.copyWith(isPro: isPro);

  /// Temporary unlock after watching a Rewarded Ad (Task 7.5).
  void grantRewardedUnlock() => state = state.copyWith(hasRewardedUnlock: true);

  void clearRewardedUnlock() => state = state.copyWith(hasRewardedUnlock: false);
}
