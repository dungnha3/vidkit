import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_settings_provider.dart';
import 'package:video_downloader_app/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory settingsDirectory;
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() async {
    settingsDirectory = await Directory.systemTemp.createTemp(
      'vidkit_browser_preferences_',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          pathProviderChannel,
          (_) async => settingsDirectory.path,
        );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (await settingsDirectory.exists()) {
      await settingsDirectory.delete(recursive: true);
    }
  });

  test('clipboard and ad-block switches persist the selected state', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final clipboard = container.read(clipboardSniffingProvider.notifier);
    final adBlocker = container.read(adBlockerEnabledProvider.notifier);

    await clipboard.toggle(false);
    await adBlocker.toggle(false);

    expect(container.read(clipboardSniffingProvider), isFalse);
    expect(container.read(adBlockerEnabledProvider), isFalse);
    expect(await SettingsService.isClipboardSniffingEnabled(), isFalse);
    expect(await SettingsService.isAdBlockerEnabled(), isFalse);
  });
}
