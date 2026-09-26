import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SubscriptionState one-video Pro pass', () {
    test('normalizes persisted pass count to a single non-negative pass', () {
      expect(
        SubscriptionState.fromJson(const {'videoProPasses': -1}).videoProPasses,
        0,
      );
      expect(
        SubscriptionState.fromJson(const {'videoProPasses': 9}).videoProPasses,
        1,
      );
    });

    test('migrates an active legacy rewarded unlock to one pass', () {
      final state = SubscriptionState.fromJson({
        'hasRewardedUnlock': true,
        'rewardedUnlockExpiry': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 20))
            .toIso8601String(),
      });

      expect(state.videoProPasses, 1);
      expect(state.hasVideoProPass, isTrue);
    });

    test('does not migrate an expired legacy rewarded unlock', () {
      final state = SubscriptionState.fromJson({
        'hasRewardedUnlock': true,
        'rewardedUnlockExpiry': DateTime.now()
            .toUtc()
            .subtract(const Duration(minutes: 1))
            .toIso8601String(),
      });

      expect(state.hasVideoProPass, isFalse);
    });

    test('serializes only the current local entitlement contract', () {
      const state = SubscriptionState(videoProPasses: 1);

      expect(state.toJson(), const {'videoProPasses': 1});
    });
  });

  group('SubscriptionNotifier one-video Pro pass', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('grants at most one pass and reserves it exactly once', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(subscriptionProvider.notifier);

      await notifier.grantVideoProPass();
      await notifier.grantVideoProPass();

      expect(container.read(subscriptionProvider).videoProPasses, 1);
      expect(await notifier.reserveVideoProPass('task-1'), isTrue);
      expect(await notifier.reserveVideoProPass('task-2'), isFalse);
      expect(container.read(subscriptionProvider).videoProPasses, 0);
      expect(
        container.read(subscriptionProvider).videoProPassReservationTaskId,
        'task-1',
      );

      await notifier.resolveVideoProPassReservation(
        taskId: 'task-1',
        taskExists: true,
      );

      final prefs = await SharedPreferences.getInstance();
      final stored =
          jsonDecode(prefs.getString('subscription_state_v2')!)
              as Map<String, dynamic>;
      expect(stored, const {'videoProPasses': 0});
    });

    test('refunds an interrupted reservation when no task was saved', () async {
      SharedPreferences.setMockInitialValues({
        'subscription_state_v2': jsonEncode({
          'videoProPasses': 0,
          'videoProPassReservationTaskId': 'missing-task',
        }),
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(subscriptionProvider.notifier);

      await notifier.reconcileVideoProPassReservation(const []);

      expect(container.read(subscriptionProvider).videoProPasses, 1);
      expect(
        container.read(subscriptionProvider).videoProPassReservationTaskId,
        isNull,
      );
    });
  });
}
