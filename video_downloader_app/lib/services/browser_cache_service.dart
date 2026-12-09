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

  static const Set<String> _preservedTempDirectories = <String>{
    '.pending',
    'vault',
  };

  Future<void> clear() async {
    await clearWebViewCache();
    final directory = await temporaryDirectory();
    if (!await directory.exists()) return;

    await for (final entity in directory.list(followLinks: false)) {
      final name = entity.uri.pathSegments
          .where((segment) => segment.isNotEmpty)
          .lastOrNull;
      if (name == null) continue;
      if (entity is Directory &&
          _preservedTempDirectories.contains(name.toLowerCase())) {
        continue;
      }
      final lowerName = name.toLowerCase();
      if (entity is File &&
          (lowerName.endsWith('.partial') ||
              lowerName.endsWith('.part') ||
              lowerName.endsWith('.enc') ||
              lowerName.startsWith('vault_plain_'))) {
        continue;
      }
      try {
        await entity.delete(recursive: true);
      } on FileSystemException {
        // Ignore transient locks or files deleted concurrently while clearing cache.
      }
    }
  }
}

final browserCacheServiceProvider = Provider<BrowserCacheService>(
  (_) => const BrowserCacheService(),
);
