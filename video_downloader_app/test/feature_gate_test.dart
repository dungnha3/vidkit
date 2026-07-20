import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';

void main() {
  group('SubscriptionNotifier', () {
    test('defaults to free', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(subscriptionProvider).isPro, isFalse);
      expect(container.read(subscriptionProvider).hasRewardedUnlock, isFalse);
    });

    test('setPro upgrades to Pro', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(subscriptionProvider.notifier).setPro(true);
      expect(container.read(subscriptionProvider).isPro, isTrue);
    });

    test('grantRewardedUnlock sets temporary unlock', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(subscriptionProvider.notifier).grantRewardedUnlock();
      expect(container.read(subscriptionProvider).hasRewardedUnlock, isTrue);
    });

    test('clearRewardedUnlock removes unlock', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(subscriptionProvider.notifier);
      notifier.grantRewardedUnlock();
      notifier.clearRewardedUnlock();
      expect(container.read(subscriptionProvider).hasRewardedUnlock, isFalse);
    });
  });

  group('FeatureGate', () {
    const free = SubscriptionState(isPro: false, hasRewardedUnlock: false);
    const pro = SubscriptionState(isPro: true, hasRewardedUnlock: false);
    final rewarded = SubscriptionState(
      isPro: false,
      hasRewardedUnlock: true,
      rewardedUnlockExpiry: DateTime.now().add(const Duration(hours: 24)),
    );

    test('Free user limits', () {
      expect(FeatureGate.canUseVault(free), isFalse);
      expect(FeatureGate.canUseMultiTab(free), isTrue);
      expect(FeatureGate.canUseBatchGrab(free), isFalse);
      expect(FeatureGate.maxDownloadChunks(free), 2);
      expect(FeatureGate.maxQuality(free), '1080p');
      expect(FeatureGate.showAds(free), isTrue);
    });

    test('Pro user unlocks everything', () {
      expect(FeatureGate.canUseVault(pro), isTrue);
      expect(FeatureGate.canUseMultiTab(pro), isTrue);
      expect(FeatureGate.canUseBatchGrab(pro), isTrue);
      expect(FeatureGate.maxDownloadChunks(pro), 8);
      expect(FeatureGate.maxQuality(pro), '4K');
      expect(FeatureGate.showAds(pro), isFalse);
    });

    test('Rewarded unlock grants vault, quality, and batch', () {
      expect(FeatureGate.canUseVault(rewarded), isTrue);
      expect(FeatureGate.maxQuality(rewarded), '4K');
      expect(FeatureGate.canUseMultiTab(rewarded), isTrue);
      expect(FeatureGate.canUseBatchGrab(rewarded), isTrue);
      expect(FeatureGate.showAds(rewarded), isFalse);
    });
  });
}
