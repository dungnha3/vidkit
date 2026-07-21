// ignore_for_file: prefer_const_constructors

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

// Tests cho SubscriptionState computed properties.
// Đây là nơi chứa business logic cực kỳ quan trọng:
// - Ai được dùng Vault?
// - Rewarded unlock có còn hạn không?
// - hasProAccess tính đúng không?
void main() {
  group('SubscriptionState', () {
    group('isInFreeTrial', () {
      test('returns false when hasUsedFreeTrial is false', () {
        // Arrange
        const state = SubscriptionState();

        // Act + Assert
        expect(state.isInFreeTrial, isFalse);
      });

      test('returns false when freeTrialEndDate is null', () {
        // Arrange
        const state = SubscriptionState(hasUsedFreeTrial: true);

        // Act + Assert
        expect(state.isInFreeTrial, isFalse);
      });

      test('returns true when trial end date is in the future', () {
        // Arrange
        final state = SubscriptionState(
          hasUsedFreeTrial: true,
          freeTrialEndDate: DateTime.now().add(const Duration(days: 3)),
        );

        // Act + Assert
        expect(state.isInFreeTrial, isTrue);
      });

      test('returns false when trial end date has passed', () {
        // Arrange – trial expired yesterday
        final state = SubscriptionState(
          hasUsedFreeTrial: true,
          freeTrialEndDate: DateTime.now().subtract(const Duration(days: 1)),
        );

        // Act + Assert
        expect(state.isInFreeTrial, isFalse);
      });

      test('returns false on the exact expiry moment (boundary)', () {
        // Arrange – expiry is "now" which isBefore(now) is false
        final now = DateTime.now();
        final state = SubscriptionState(
          hasUsedFreeTrial: true,
          freeTrialEndDate: now.subtract(const Duration(milliseconds: 1)),
        );

        // Act + Assert
        expect(state.isInFreeTrial, isFalse);
      });
    });

    group('isRewardedUnlockExpired', () {
      test('returns true when hasRewardedUnlock is false', () {
        const state = SubscriptionState();
        expect(state.isRewardedUnlockExpired, isTrue);
      });

      test('returns true when rewardedUnlockExpiry is null', () {
        const state = SubscriptionState(hasRewardedUnlock: true);
        expect(state.isRewardedUnlockExpired, isTrue);
      });

      test('returns false when unlock expiry is in the future', () {
        final state = SubscriptionState(
          hasRewardedUnlock: true,
          rewardedUnlockExpiry: DateTime.now().add(const Duration(hours: 23)),
        );
        expect(state.isRewardedUnlockExpired, isFalse);
      });

      test('returns true when unlock expiry has passed', () {
        final state = SubscriptionState(
          hasRewardedUnlock: true,
          rewardedUnlockExpiry: DateTime.now().subtract(const Duration(seconds: 1)),
        );
        expect(state.isRewardedUnlockExpired, isTrue);
      });
    });

    group('hasProAccess', () {
      test('returns true for paid Pro user', () {
        const state = SubscriptionState(isPro: true);
        expect(state.hasProAccess, isTrue);
      });

      test('returns true during active free trial', () {
        final state = SubscriptionState(
          hasUsedFreeTrial: true,
          freeTrialEndDate: DateTime.now().add(const Duration(days: 5)),
        );
        expect(state.hasProAccess, isTrue);
      });

      test('returns true for active referral Pro', () {
        final state = SubscriptionState(
          referralProExpiry: DateTime.now().add(const Duration(days: 30)),
        );
        expect(state.hasProAccess, isTrue);
      });

      test('returns false for expired referral Pro', () {
        final state = SubscriptionState(
          referralProExpiry: DateTime.now().subtract(const Duration(days: 1)),
        );
        expect(state.hasProAccess, isFalse);
      });

      test('returns false for free user with no active benefits', () {
        const state = SubscriptionState();
        expect(state.hasProAccess, isFalse);
      });

      test('isPro takes precedence over expired trial', () {
        // Người dùng đã từng dùng trial hết hạn, nhưng đã upgrade Pro
        final state = SubscriptionState(
          isPro: true,
          hasUsedFreeTrial: true,
          freeTrialEndDate: DateTime.now().subtract(const Duration(days: 10)),
        );
        expect(state.hasProAccess, isTrue);
      });
    });

    group('freeTrialDaysRemaining', () {
      test('returns 0 when not in trial', () {
        const state = SubscriptionState();
        expect(state.freeTrialDaysRemaining, 0);
      });

      test('returns correct days remaining during trial', () {
        final state = SubscriptionState(
          hasUsedFreeTrial: true,
          freeTrialEndDate: DateTime.now().add(const Duration(days: 5)),
        );
        // inDays may be 4 or 5 depending on sub-day precision
        expect(state.freeTrialDaysRemaining, greaterThanOrEqualTo(4));
        expect(state.freeTrialDaysRemaining, lessThanOrEqualTo(5));
      });

      test('returns 0 when trial just expired', () {
        final state = SubscriptionState(
          hasUsedFreeTrial: true,
          freeTrialEndDate: DateTime.now().subtract(const Duration(minutes: 1)),
        );
        expect(state.freeTrialDaysRemaining, 0);
      });
    });

    group('rewardedUnlockHoursRemaining', () {
      test('returns 0 when no active unlock', () {
        const state = SubscriptionState();
        expect(state.rewardedUnlockHoursRemaining, 0);
      });

      test('returns approximately 24 hours for fresh unlock', () {
        final state = SubscriptionState(
          hasRewardedUnlock: true,
          rewardedUnlockExpiry: DateTime.now().add(const Duration(hours: 24)),
        );
        expect(state.rewardedUnlockHoursRemaining, greaterThanOrEqualTo(23));
        expect(state.rewardedUnlockHoursRemaining, lessThanOrEqualTo(24));
      });
    });

    group('fromJson / toJson round-trip', () {
      test('serialises and deserialises correctly for Pro user', () {
        // Arrange
        final original = SubscriptionState(
          isPro: true,
          hasUsedFreeTrial: true,
          freeTrialStartDate: DateTime(2025, 1, 1),
          freeTrialEndDate: DateTime(2025, 1, 8),
          referralCount: 3,
        );

        // Act
        final json = original.toJson();
        final restored = SubscriptionState.fromJson(json);

        // Assert
        expect(restored.isPro, isTrue);
        expect(restored.hasUsedFreeTrial, isTrue);
        expect(restored.referralCount, 3);
        expect(restored.freeTrialStartDate, DateTime(2025, 1, 1));
        expect(restored.freeTrialEndDate, DateTime(2025, 1, 8));
      });

      test('handles null dates gracefully in fromJson', () {
        // Arrange
        const json = <String, dynamic>{
          'isPro': false,
          'hasRewardedUnlock': false,
          'rewardedUnlockExpiry': null,
          'hasUsedFreeTrial': false,
          'freeTrialStartDate': null,
          'freeTrialEndDate': null,
          'referralCount': 0,
          'referralProExpiry': null,
        };

        // Act
        final state = SubscriptionState.fromJson(json);

        // Assert – should not throw, all nulls are handled
        expect(state.isPro, isFalse);
        expect(state.rewardedUnlockExpiry, isNull);
        expect(state.freeTrialEndDate, isNull);
        expect(state.isInFreeTrial, isFalse);
        expect(state.isRewardedUnlockExpired, isTrue);
      });

      test('copyWith creates new instance without mutating original', () {
        const original = SubscriptionState(isPro: false);

        final upgraded = original.copyWith(isPro: true);

        expect(original.isPro, isFalse); // Immutable
        expect(upgraded.isPro, isTrue);
      });
    });
  });
}
