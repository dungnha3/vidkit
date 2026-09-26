import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef ClearAllCookies = Future<void> Function();

Future<void> _clearPlatformCookies() {
  return CookieManager.instance().deleteAllCookies();
}

class BrowserCookieService {
  const BrowserCookieService({this.clearAllCookies = _clearPlatformCookies});

  final ClearAllCookies clearAllCookies;

  Future<void> clear() => clearAllCookies();
}

final browserCookieServiceProvider = Provider<BrowserCookieService>(
  (_) => const BrowserCookieService(),
);
