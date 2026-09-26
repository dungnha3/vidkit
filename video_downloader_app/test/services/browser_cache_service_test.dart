import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/browser_cache_service.dart';

void main() {
  test(
    'clears WebView cache and removes the application temp directory',
    () async {
      final tempDirectory = await Directory.systemTemp.createTemp(
        'vidkit_browser_cache_',
      );
      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });
      await File('${tempDirectory.path}/cached.bin').writeAsString('cached');
      var webViewCacheCleared = false;
      final service = BrowserCacheService(
        clearWebViewCache: () async => webViewCacheCleared = true,
        temporaryDirectory: () async => tempDirectory,
      );

      await service.clear();

      expect(webViewCacheCleared, isTrue);
      expect(await tempDirectory.exists(), isFalse);
    },
  );

  test('reports a cache-clearing failure to the caller', () async {
    final service = BrowserCacheService(
      clearWebViewCache: () async => throw StateError('WebView unavailable'),
      temporaryDirectory: () async => Directory.systemTemp,
    );

    await expectLater(service.clear(), throwsStateError);
  });
}
