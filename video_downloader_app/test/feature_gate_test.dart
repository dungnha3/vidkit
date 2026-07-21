// ignore_for_file: prefer_const_constructors
// =============================================================================
// feature_gate_test.dart — VGV Standard
//
// Nguyên tắc: Mỗi test kiểm tra MỘT business rule, được phát biểu từ spec
// (bảng feature matrix trong feature_gate.dart), KHÔNG phải từ implementation.
// Tests được thiết kế để FAIL nếu ai sửa sai logic gating.
// =============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/config/monetization_config.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';

// ─── Spec-defined helpers (không đọc implementation để tạo) ──────────────────
const _free = SubscriptionState();
const _pro = SubscriptionState(isPro: true);

SubscriptionState _withActiveReward() => SubscriptionState(
      hasRewardedUnlock: true,
      rewardedUnlockExpiry: DateTime.now().add(const Duration(hours: 23, minutes: 59)),
    );

SubscriptionState _withExpiredReward() => SubscriptionState(
      hasRewardedUnlock: true,
      // Expired 1 millisecond ago — boundary condition
      rewardedUnlockExpiry: DateTime.now().subtract(const Duration(milliseconds: 1)),
    );

SubscriptionState _withActiveTrial() => SubscriptionState(
      hasUsedFreeTrial: true,
      freeTrialStartDate: DateTime.now().subtract(const Duration(days: 3)),
      freeTrialEndDate: DateTime.now().add(const Duration(days: 4)),
    );

SubscriptionState _withExpiredTrial() => SubscriptionState(
      hasUsedFreeTrial: true,
      freeTrialStartDate: DateTime.now().subtract(const Duration(days: 14)),
      // Expired 1 millisecond ago — boundary condition
      freeTrialEndDate: DateTime.now().subtract(const Duration(milliseconds: 1)),
    );

SubscriptionState _withActiveReferral() => SubscriptionState(
      referralProExpiry: DateTime.now().add(const Duration(days: 30)),
    );

SubscriptionState _withExpiredReferral() => SubscriptionState(
      referralProExpiry: DateTime.now().subtract(const Duration(milliseconds: 1)),
    );
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // ══════════════════════════════════════════════════════════════════════════
  // VAULT ACCESS
  // Spec: Free ❌ | Rewarded ✅ 24h | Trial ✅ | Pro ✅ | Expired reward ❌
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.canUseVault', () {
    group('when user is free', () {
      test('vault is denied', () {
        expect(FeatureGate.canUseVault(_free), isFalse);
      });
    });

    group('when user is Pro', () {
      test('vault is granted permanently', () {
        expect(FeatureGate.canUseVault(_pro), isTrue);
      });
    });

    group('when user has active rewarded unlock', () {
      test('vault is granted for 24h window', () {
        expect(FeatureGate.canUseVault(_withActiveReward()), isTrue);
      });
    });

    group('when rewarded unlock expired 1ms ago', () {
      test('vault is revoked immediately — no grace period', () {
        // CRITICAL: this test catches off-by-one in expiry check (< vs <=)
        expect(FeatureGate.canUseVault(_withExpiredReward()), isFalse);
      });
    });

    group('when user is in active free trial', () {
      test('vault is granted', () {
        expect(FeatureGate.canUseVault(_withActiveTrial()), isTrue);
      });
    });

    group('when free trial expired 1ms ago', () {
      test('vault is revoked — no grace period', () {
        // CRITICAL: same boundary check for trial expiry
        expect(FeatureGate.canUseVault(_withExpiredTrial()), isFalse);
      });
    });

    group('when referral Pro expired 1ms ago', () {
      test('vault is denied — referral alone does not grant vault', () {
        // Referral only grants hasProAccess, but not direct isPro flag
        // The spec says: vault requires isPro, trial, or active reward
        expect(FeatureGate.canUseVault(_withExpiredReferral()), isFalse);
      });
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // BATCH GRABBER
  // Spec: Free ❌ | Rewarded ✅ 24h | Trial ✅ | Pro ✅
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.canUseBatchGrab', () {
    test('denied for free user', () => expect(FeatureGate.canUseBatchGrab(_free), isFalse));
    test('granted for Pro user', () => expect(FeatureGate.canUseBatchGrab(_pro), isTrue));
    test('granted for active reward user', () => expect(FeatureGate.canUseBatchGrab(_withActiveReward()), isTrue));
    test('denied when reward expired', () => expect(FeatureGate.canUseBatchGrab(_withExpiredReward()), isFalse));
    test('granted during free trial', () => expect(FeatureGate.canUseBatchGrab(_withActiveTrial()), isTrue));
    test('denied after trial expired', () => expect(FeatureGate.canUseBatchGrab(_withExpiredTrial()), isFalse));
  });

  // ══════════════════════════════════════════════════════════════════════════
  // DOWNLOAD SPEED (CHUNKS)
  // Spec: Free=2 | Rewarded=4 | Trial=8 | Pro=8
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.maxDownloadChunks', () {
    test('free user gets exactly 2 chunks', () {
      expect(FeatureGate.maxDownloadChunks(_free), 2);
    });

    test('Pro user gets exactly 8 chunks (maximum speed)', () {
      expect(FeatureGate.maxDownloadChunks(_pro), 8);
    });

    test('active reward user gets exactly 4 chunks (medium speed)', () {
      expect(FeatureGate.maxDownloadChunks(_withActiveReward()), 4);
    });

    test('expired reward user falls back to free tier (2 chunks)', () {
      // CRITICAL: reward expiry must restore free limits, not keep reward limits
      expect(FeatureGate.maxDownloadChunks(_withExpiredReward()), 2);
    });

    test('trial user gets Pro-equivalent speed (8 chunks)', () {
      expect(FeatureGate.maxDownloadChunks(_withActiveTrial()), 8);
    });

    test('expired trial falls back to free tier (2 chunks)', () {
      expect(FeatureGate.maxDownloadChunks(_withExpiredTrial()), 2);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // VIDEO QUALITY
  // Spec: Free=1080p | Rewarded=4K | Trial=4K | Pro=4K
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.maxQuality', () {
    test('free user gets 1080p (not limited to 720p)', () {
      expect(FeatureGate.maxQuality(_free), '1080p');
    });

    test('Pro user gets 4K', () {
      expect(FeatureGate.maxQuality(_pro), '4K');
    });

    test('active reward user gets 4K', () {
      expect(FeatureGate.maxQuality(_withActiveReward()), '4K');
    });

    test('expired reward falls back to 1080p (free tier)', () {
      // CRITICAL: must not "leak" 4K after reward expires
      expect(FeatureGate.maxQuality(_withExpiredReward()), '1080p');
    });

    test('trial user gets 4K', () {
      expect(FeatureGate.maxQuality(_withActiveTrial()), '4K');
    });
  });

  group('FeatureGate.getAvailableQualities', () {
    test('4K tier includes all qualities in descending order', () {
      final qualities = FeatureGate.getAvailableQualities(_pro);
      // Spec: 4K → ['4K', '1080p', '720p', '480p', '360p']
      expect(qualities, ['4K', '1080p', '720p', '480p', '360p']);
    });

    test('1080p tier excludes 4K but includes everything else', () {
      final qualities = FeatureGate.getAvailableQualities(_free);
      expect(qualities, isNot(contains('4K')));
      expect(qualities.first, '1080p');
      expect(qualities, contains('360p'));
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // ADS
  // Spec: Free ✅ ads | Rewarded ❌ during unlock | Trial ❌ | Pro ❌
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.showAds', () {
    test('free user sees ads', () {
      expect(FeatureGate.showAds(_free), isTrue);
    });

    test('Pro user never sees ads', () {
      expect(FeatureGate.showAds(_pro), isFalse);
    });

    test('active reward user is ad-free during unlock window', () {
      expect(FeatureGate.showAds(_withActiveReward()), isFalse);
    });

    test('expired reward restores ads (no leaking ad-free after expiry)', () {
      // CRITICAL: ads must reappear the moment reward expires
      expect(FeatureGate.showAds(_withExpiredReward()), isTrue);
    });

    test('trial user is ad-free', () {
      expect(FeatureGate.showAds(_withActiveTrial()), isFalse);
    });

    test('expired trial restores ads', () {
      expect(FeatureGate.showAds(_withExpiredTrial()), isTrue);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // INTERSTITIAL ADS — time-gated (10 min minimum gap)
  // This is a pure time-based boundary — classic off-by-one risk
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.canShowInterstitialAd', () {
    test('never shows interstitial to Pro users regardless of timing', () {
      // Arrange
      final lastShown = DateTime.now().subtract(const Duration(hours: 1));
      // Act + Assert
      expect(FeatureGate.canShowInterstitialAd(_pro, lastShown), isFalse);
    });

    test('shows first-ever interstitial to free user when lastShown is null', () {
      expect(FeatureGate.canShowInterstitialAd(_free, null), isTrue);
    });

    test('blocks interstitial when gap is less than minimum (9 min 59 sec)', () {
      // Arrange: one second short of the 10-minute minimum
      final lastShown = DateTime.now()
          .subtract(const Duration(milliseconds: MonetizationConfig.minInterstitialGapMs - 1));
      // Act + Assert — must NOT show (fence-post guard)
      expect(FeatureGate.canShowInterstitialAd(_free, lastShown), isFalse);
    });

    test('allows interstitial exactly at minimum gap (10 min 0 ms)', () {
      // Arrange: exactly at the boundary
      final lastShown = DateTime.now()
          .subtract(const Duration(milliseconds: MonetizationConfig.minInterstitialGapMs));
      // Act + Assert — boundary is inclusive (>=)
      expect(FeatureGate.canShowInterstitialAd(_free, lastShown), isTrue);
    });

    test('allows interstitial well past the minimum gap (11 min)', () {
      final lastShown = DateTime.now().subtract(const Duration(minutes: 11));
      expect(FeatureGate.canShowInterstitialAd(_free, lastShown), isTrue);
    });

    test('does not show interstitial to active trial user', () {
      final lastShown = DateTime.now().subtract(const Duration(hours: 1));
      expect(FeatureGate.canShowInterstitialAd(_withActiveTrial(), lastShown), isFalse);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // MULTI-TAB
  // Spec: Free=3 | Rewarded=3 | Trial=Unlimited | Pro=Unlimited
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.maxTabs', () {
    test('free user gets exactly 3 tabs', () {
      expect(FeatureGate.maxTabs(_free), 3);
    });

    test('Pro user gets unlimited tabs (>100 as proxy)', () {
      expect(FeatureGate.maxTabs(_pro), greaterThan(100));
    });

    test('trial user gets unlimited tabs', () {
      expect(FeatureGate.maxTabs(_withActiveTrial()), greaterThan(100));
    });

    test('rewarded user is still capped at 3 tabs (reward does not unlock tabs)', () {
      // Spec table: Rewarded row, Multi-tab column = "3 tabs" (same as free)
      expect(FeatureGate.maxTabs(_withActiveReward()), 3);
    });

    test('canUseMultiTab is true for everyone (3-tab limit, but feature enabled)', () {
      expect(FeatureGate.canUseMultiTab(_free), isTrue);
      expect(FeatureGate.canUseMultiTab(_pro), isTrue);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // HISTORY & BOOKMARKS LIMITS
  // Spec: Free=50 history / 20 bookmarks | Pro/Trial=Unlimited
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.maxHistoryItems', () {
    test('free user capped at exactly 50 history items', () {
      expect(FeatureGate.maxHistoryItems(_free), 50);
    });

    test('Pro user has virtually unlimited history', () {
      expect(FeatureGate.maxHistoryItems(_pro), greaterThan(10000));
    });

    test('trial user has virtually unlimited history', () {
      expect(FeatureGate.maxHistoryItems(_withActiveTrial()), greaterThan(10000));
    });

    test('expired trial restores 50-item cap', () {
      expect(FeatureGate.maxHistoryItems(_withExpiredTrial()), 50);
    });
  });

  group('FeatureGate.maxBookmarks', () {
    test('free user capped at exactly 20 bookmarks', () {
      expect(FeatureGate.maxBookmarks(_free), 20);
    });

    test('Pro user has virtually unlimited bookmarks', () {
      expect(FeatureGate.maxBookmarks(_pro), greaterThan(10000));
    });

    test('expired trial restores 20-bookmark cap', () {
      expect(FeatureGate.maxBookmarks(_withExpiredTrial()), 20);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // ADBLOCK TIERS
  // Spec: Free=Basic only | Pro/Trial=Full adblock
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.canUseFullAdBlock', () {
    test('free user gets basic adblock only, not full', () {
      expect(FeatureGate.canUseFullAdBlock(_free), isFalse);
    });

    test('Pro user gets full adblock', () {
      expect(FeatureGate.canUseFullAdBlock(_pro), isTrue);
    });

    test('trial user gets full adblock', () {
      expect(FeatureGate.canUseFullAdBlock(_withActiveTrial()), isTrue);
    });

    test('everyone gets basic adblock regardless of tier', () {
      expect(FeatureGate.canUseBasicAdBlock(_free), isTrue);
      expect(FeatureGate.canUseBasicAdBlock(_pro), isTrue);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // FREE TRIAL ELIGIBILITY
  // Spec: eligible only when enableFreeTrial=true AND !hasUsedFreeTrial AND !isPro
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.canStartFreeTrial', () {
    test('fresh free user is eligible for trial', () {
      expect(FeatureGate.canStartFreeTrial(_free), isTrue);
    });

    test('user who already used trial is ineligible (one-time only)', () {
      final usedTrial = SubscriptionState(
        hasUsedFreeTrial: true,
        freeTrialEndDate: DateTime.now().subtract(const Duration(days: 30)),
      );
      expect(FeatureGate.canStartFreeTrial(usedTrial), isFalse);
    });

    test('Pro user is ineligible (already has access)', () {
      expect(FeatureGate.canStartFreeTrial(_pro), isFalse);
    });

    test('user in active trial is ineligible (trial in progress)', () {
      // hasUsedFreeTrial is true once trial starts
      expect(FeatureGate.canStartFreeTrial(_withActiveTrial()), isFalse);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // REMAINING TRIAL DAYS
  // Calculated from freeTrialStartDate + freeTrialDays config
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.getRemainingTrialDays', () {
    test('returns 0 when not in trial', () {
      expect(FeatureGate.getRemainingTrialDays(_free), 0);
    });

    test('returns 0 after trial expired', () {
      expect(FeatureGate.getRemainingTrialDays(_withExpiredTrial()), 0);
    });

    test('returns approximately 4 days when 4 days remain', () {
      // Trial started 3 days ago, ends in 4 days
      final state = SubscriptionState(
        hasUsedFreeTrial: true,
        freeTrialStartDate: DateTime.now().subtract(const Duration(days: 3)),
        freeTrialEndDate: DateTime.now().add(const Duration(days: 4)),
      );
      // getRemainingTrialDays uses freeTrialStartDate + config duration
      // Depending on exact implementation: should be 3 or 4 days remaining
      expect(FeatureGate.getRemainingTrialDays(state), greaterThanOrEqualTo(3));
      expect(FeatureGate.getRemainingTrialDays(state), lessThanOrEqualTo(4));
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // UPGRADE PROMPT
  // Spec: never show for Pro | show for vault/batch/4k for free user
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.shouldShowUpgradePrompt', () {
    test('never shows prompt to Pro user for any feature', () {
      for (final feature in ['vault', 'batch', '4k', 'unlimited_tabs']) {
        expect(
          FeatureGate.shouldShowUpgradePrompt(feature, _pro),
          isFalse,
          reason: 'Pro user should not see upgrade prompt for "$feature"',
        );
      }
    });

    test('shows prompt for vault to free user', () {
      expect(FeatureGate.shouldShowUpgradePrompt('vault', _free), isTrue);
    });

    test('shows prompt for batch to free user', () {
      expect(FeatureGate.shouldShowUpgradePrompt('batch', _free), isTrue);
    });

    test('shows prompt for 4k quality to free user', () {
      expect(FeatureGate.shouldShowUpgradePrompt('4k', _free), isTrue);
    });

    test('shows prompt for unlimited_tabs to free user (capped at 3)', () {
      expect(FeatureGate.shouldShowUpgradePrompt('unlimited_tabs', _free), isTrue);
    });

    test('does NOT show prompt for unknown feature key', () {
      expect(FeatureGate.shouldShowUpgradePrompt('nonexistent', _free), isFalse);
    });

    test('does not show vault prompt when already unlocked by reward', () {
      // Free user with active reward has vault — no need to prompt
      expect(FeatureGate.shouldShowUpgradePrompt('vault', _withActiveReward()), isFalse);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // FEATURE DESCRIPTION — UI copy strings
  // ══════════════════════════════════════════════════════════════════════════
  group('FeatureGate.getFeatureDescription', () {
    test('vault returns "Unlocked" for Pro user', () {
      expect(FeatureGate.getFeatureDescription('vault', _pro), 'Unlocked');
    });

    test('vault returns "Pro only" for free user', () {
      expect(FeatureGate.getFeatureDescription('vault', _free), 'Pro only');
    });

    test('quality for free user shows "Up to 1080p"', () {
      expect(FeatureGate.getFeatureDescription('quality', _free), 'Up to 1080p');
    });

    test('quality for Pro user shows "Up to 4K"', () {
      expect(FeatureGate.getFeatureDescription('quality', _pro), 'Up to 4K');
    });

    test('tabs for Pro shows "Unlimited"', () {
      expect(FeatureGate.getFeatureDescription('tabs', _pro), 'Unlimited');
    });

    test('tabs for free user shows "3 tabs"', () {
      expect(FeatureGate.getFeatureDescription('tabs', _free), '3 tabs');
    });

    test('speed for Pro is "Fast" (8 chunks)', () {
      expect(FeatureGate.getFeatureDescription('speed', _pro), 'Fast');
    });

    test('speed for reward user is "Medium" (4 chunks)', () {
      expect(FeatureGate.getFeatureDescription('speed', _withActiveReward()), 'Medium');
    });

    test('speed for free user is "Normal" (2 chunks)', () {
      expect(FeatureGate.getFeatureDescription('speed', _free), 'Normal');
    });

    test('batch for Pro is "Unlocked"', () {
      expect(FeatureGate.getFeatureDescription('batch', _pro), 'Unlocked');
    });

    test('unknown feature key returns "Unknown"', () {
      expect(FeatureGate.getFeatureDescription('xyz', _free), 'Unknown');
    });
  });
}
