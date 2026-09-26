import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('history state is retained when preferences reject clear', () async {
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final item = BrowserHistoryItem(
      id: 'history',
      title: 'Saved page',
      url: 'https://example.com',
      visitedAt: DateTime(2026),
    );
    var rejectWrites = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getAll') {
            return <String, Object>{
              'flutter.browser_history_v1': jsonEncode([item.toJson()]),
            };
          }
          if (call.method == 'setString') return !rejectWrites;
          return true;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(historyProvider.future);

    await expectLater(
      container.read(historyProvider.notifier).clear(),
      throwsA(isA<StateError>()),
    );
    expect(container.read(historyProvider).value, hasLength(1));

    rejectWrites = false;
    await container.read(historyProvider.notifier).clear();
    expect(container.read(historyProvider).value, isEmpty);
  });
}
