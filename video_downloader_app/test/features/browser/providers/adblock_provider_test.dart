import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AdBlockerEnabledNotifier', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (MethodCall methodCall) async => '.',
      );
    });

    test('initial state is true', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(adBlockerEnabledProvider);
      expect(state, isTrue);
    });

    test('toggle changes state from true to false and back', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(adBlockerEnabledProvider.notifier);
      
      notifier.toggle(false);
      expect(container.read(adBlockerEnabledProvider), isFalse);

      notifier.toggle(true);
      expect(container.read(adBlockerEnabledProvider), isTrue);
    });
  });
}
