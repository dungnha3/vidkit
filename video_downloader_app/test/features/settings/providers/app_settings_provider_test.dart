import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/services/analytics_service.dart';

class _FakeAnalyticsConsentService implements AnalyticsConsentService {
  _FakeAnalyticsConsentService();

  bool enabled = false;
  bool failNextWrite = false;
  final writes = <bool>[];

  @override
  bool get analyticsEnabled => enabled;

  @override
  Future<void> setAnalyticsEnabled(bool value) async {
    writes.add(value);
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('Firebase unavailable');
    }
    enabled = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSettingsProviders', () {
    late Directory settingsDirectory;

    setUp(() async {
      settingsDirectory = await Directory.systemTemp.createTemp(
        'vidkit-notification-settings-',
      );
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (MethodCall methodCall) async => settingsDirectory.path,
          );
    });

    tearDown(() async {
      if (await settingsDirectory.exists()) {
        await settingsDirectory.delete(recursive: true);
      }
    });

    test('persistentNotificationEnabledProvider initial state is true', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(persistentNotificationEnabledProvider);
      expect(state, isTrue);
      await container
          .read(persistentNotificationEnabledProvider.notifier)
          .whenLoaded;
    });

    test('analytics consent changes only after the service succeeds', () async {
      final service = _FakeAnalyticsConsentService();
      final container = ProviderContainer(
        overrides: [analyticsConsentServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
      final notifier = container.read(analyticsEnabledProvider.notifier);

      await notifier.toggle(true);

      expect(container.read(analyticsEnabledProvider), isTrue);
      expect(service.writes, [true]);
    });

    test(
      'analytics consent retains its value when the service fails',
      () async {
        final service = _FakeAnalyticsConsentService()..failNextWrite = true;
        final container = ProviderContainer(
          overrides: [
            analyticsConsentServiceProvider.overrideWithValue(service),
          ],
        );
        addTearDown(container.dispose);
        final notifier = container.read(analyticsEnabledProvider.notifier);

        await expectLater(notifier.toggle(true), throwsStateError);

        expect(container.read(analyticsEnabledProvider), isFalse);
        expect(service.writes, [true]);
      },
    );

    test('persistentNotificationNotifier toggles state correctly', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(
        persistentNotificationEnabledProvider.notifier,
      );
      await notifier.whenLoaded;
      await notifier.toggle(false);

      expect(container.read(persistentNotificationEnabledProvider), isFalse);
    });

    test(
      'persistent notification choice survives provider recreation',
      () async {
        final firstContainer = ProviderContainer();
        final firstNotifier = firstContainer.read(
          persistentNotificationEnabledProvider.notifier,
        );

        await firstNotifier.whenLoaded;
        await Future<void>.sync(() => firstNotifier.toggle(false));
        firstContainer.dispose();

        final secondContainer = ProviderContainer();
        addTearDown(secondContainer.dispose);
        secondContainer.read(persistentNotificationEnabledProvider);
        await secondContainer
            .read(persistentNotificationEnabledProvider.notifier)
            .whenLoaded;

        expect(
          secondContainer.read(persistentNotificationEnabledProvider),
          isFalse,
        );
      },
    );
  });
}
