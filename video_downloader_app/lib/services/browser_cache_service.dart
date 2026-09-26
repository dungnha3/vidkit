import 'dart:io';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

typedef ClearWebViewCache = Future<void> Function();
typedef TemporaryDirectoryProvider = Future<Directory> Function();

Future<void> _clearAllWebViewCache() {
  return InAppWebViewController.clearAllCache();
}

class BrowserCacheService {
  const BrowserCacheService({
    this.clearWebViewCache = _clearAllWebViewCache,
    this.temporaryDirectory = getTemporaryDirectory,
  });

  final ClearWebViewCache clearWebViewCache;
  final TemporaryDirectoryProvider temporaryDirectory;

  Future<void> clear() async {
    await clearWebViewCache();
    final directory = await temporaryDirectory();
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}

final browserCacheServiceProvider = Provider<BrowserCacheService>(
  (_) => const BrowserCacheService(),
);
