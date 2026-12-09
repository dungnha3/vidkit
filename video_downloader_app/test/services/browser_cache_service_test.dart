import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/browser_cache_service.dart';

void main() {
  test(
    'clears WebView cache and cache entries without removing temp root or partial downloads',
    () async {
      final tempDirectory = await Directory.systemTemp.createTemp(
        'vidkit_browser_cache_',
      );
      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });
      final cachedFile = File('${tempDirectory.path}/cached.bin')
        ..writeAsStringSync('cached');
      final partialFile = File('${tempDirectory.path}/video.partial')
        ..writeAsStringSync('partial');
      final pendingDir = Directory('${tempDirectory.path}/.pending')
        ..createSync();
      final pendingFile = File('${pendingDir.path}/stage.tmp')
        ..writeAsStringSync('stage');
      var webViewCacheCleared = false;
      final service = BrowserCacheService(
        clearWebViewCache: () async => webViewCacheCleared = true,
        temporaryDirectory: () async => tempDirectory,
      );

      await service.clear();

      expect(webViewCacheCleared, isTrue);
      expect(await tempDirectory.exists(), isTrue);
      expect(await cachedFile.exists(), isFalse);
      expect(await partialFile.exists(), isTrue);
      expect(await pendingFile.exists(), isTrue);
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
