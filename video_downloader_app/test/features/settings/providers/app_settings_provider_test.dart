import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSettingsProviders', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (MethodCall methodCall) async => '.',
      );
    });

    test('persistentNotificationEnabledProvider initial state is true', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(persistentNotificationEnabledProvider);
      expect(state, isTrue);
    });

    test('persistentNotificationNotifier toggles state correctly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(persistentNotificationEnabledProvider.notifier);
      notifier.toggle(false);

      expect(container.read(persistentNotificationEnabledProvider), isFalse);
    });
  });
}
