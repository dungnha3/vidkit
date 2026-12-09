import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef ClearAllCookies = Future<void> Function();
typedef LoadCookiesForUrl = Future<List<Cookie>> Function(WebUri url);

Future<void> _clearPlatformCookies() {
  return CookieManager.instance().deleteAllCookies();
}

Future<List<Cookie>> _loadPlatformCookies(WebUri url) {
  return CookieManager.instance().getCookies(url: url);
}

class BrowserCookieService {
  const BrowserCookieService({
    this.clearAllCookies = _clearPlatformCookies,
    this.loadCookiesForUrl = _loadPlatformCookies,
  });

  final ClearAllCookies clearAllCookies;
  final LoadCookiesForUrl loadCookiesForUrl;

  Future<void> clear() => clearAllCookies();

  /// Builds the minimal browser request context required to replay a detected
  /// public-media request outside the WebView.
  ///
  /// Cookie state is loaded at selection time instead of detection time so a
  /// login/session refresh that happened after the media URL was discovered is
  /// reflected in the download. Only request headers that are useful for media
  /// replay are retained; hop-by-hop, range and browser-internal headers are
  /// deliberately excluded.
  Future<Map<String, String>?> buildReplayHeaders({
    required String mediaUrl,
    required String pageUrl,
    Map<String, String>? capturedHeaders,
  }) async {
    final mediaUri = Uri.tryParse(mediaUrl);
    if (mediaUri == null ||
        !mediaUri.hasAuthority ||
        mediaUri.scheme.toLowerCase() != 'https') {
      return null;
    }

    final result = <String, String>{};
    final sanitized = _sanitizeReplayHeaders(capturedHeaders);
    if (sanitized != null) result.addAll(sanitized);

    final pageUri = Uri.tryParse(pageUrl);
    if (pageUri != null &&
        pageUri.hasAuthority &&
        (pageUri.scheme == 'https' || pageUri.scheme == 'http')) {
      _putIfMissing(result, 'Referer', pageUri.toString());
      _putIfMissing(result, 'Origin', pageUri.origin);
    }

    try {
      final cookies = await loadCookiesForUrl(WebUri(mediaUri.toString()));
      // A successful platform-cookie lookup is authoritative, including an
      // empty result after logout/session expiry. Do not replay a stale Cookie
      // header captured earlier by the WebView in that case.
      _removeCaseInsensitive(result, 'Cookie');
      final cookieHeader = cookies
          .where((cookie) {
            final value = cookie.value?.toString() ?? '';
            return cookie.name.trim().isNotEmpty &&
                !_containsNewline(cookie.name) &&
                !_containsNewline(value);
          })
          .map((cookie) => '${cookie.name}=${cookie.value?.toString() ?? ''}')
          .join('; ');
      if (cookieHeader.isNotEmpty) {
        _putCaseInsensitive(result, 'Cookie', cookieHeader);
      }
    } catch (_) {
      // Cookie access is best-effort. Captured request headers and page
      // Referer/Origin still provide a useful replay context if the platform
      // cookie bridge is temporarily unavailable.
    }

    return result.isEmpty ? null : Map<String, String>.unmodifiable(result);
  }

  static Map<String, String>? sanitizeReplayHeaders(
    Map<String, String>? headers,
  ) => _sanitizeReplayHeaders(headers);

  static Map<String, String>? _sanitizeReplayHeaders(
    Map<String, String>? headers,
  ) {
    if (headers == null || headers.isEmpty) return null;
    const allowed = <String>{
      'accept',
      'accept-language',
      'authorization',
      'cookie',
      'origin',
      'referer',
      'user-agent',
    };
    final result = <String, String>{};
    for (final entry in headers.entries) {
      final name = entry.key.trim();
      final value = entry.value.trim();
      if (name.isEmpty || value.isEmpty) continue;
      if (!allowed.contains(name.toLowerCase())) continue;
      if (_containsNewline(name) || _containsNewline(value)) continue;
      _putCaseInsensitive(result, _canonicalHeaderName(name), value);
    }
    return result.isEmpty ? null : Map<String, String>.unmodifiable(result);
  }

  static String _canonicalHeaderName(String name) {
    return switch (name.toLowerCase()) {
      'accept' => 'Accept',
      'accept-language' => 'Accept-Language',
      'authorization' => 'Authorization',
      'cookie' => 'Cookie',
      'origin' => 'Origin',
      'referer' => 'Referer',
      'user-agent' => 'User-Agent',
      _ => name,
    };
  }

  static void _putIfMissing(
    Map<String, String> headers,
    String name,
    String value,
  ) {
    final lower = name.toLowerCase();
    if (headers.keys.any((key) => key.toLowerCase() == lower)) return;
    headers[name] = value;
  }

  static void _removeCaseInsensitive(
    Map<String, String> headers,
    String name,
  ) {
    final lower = name.toLowerCase();
    headers.removeWhere((key, _) => key.toLowerCase() == lower);
  }

  static void _putCaseInsensitive(
    Map<String, String> headers,
    String name,
    String value,
  ) {
    final lower = name.toLowerCase();
    String? existing;
    for (final key in headers.keys) {
      if (key.toLowerCase() == lower) {
        existing = key;
        break;
      }
    }
    if (existing != null) headers.remove(existing);
    headers[name] = value;
  }

  static bool _containsNewline(String value) =>
      value.contains('\r') || value.contains('\n');
}

final browserCookieServiceProvider = Provider<BrowserCookieService>(
  (_) => const BrowserCookieService(),
);
