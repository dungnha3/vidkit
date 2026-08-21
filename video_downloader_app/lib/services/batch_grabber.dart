import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';

enum MediaType { video, audio, image }

class MediaItem {
  const MediaItem({required this.url, required this.type});
  final String url;
  final MediaType type;

  /// Human-readable file name: decoded last path segment, no query string.
  String get fileName {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return uri.host;
    return Uri.decodeComponent(segments.last);
  }
}

/// Scans the current page for downloadable media via JavaScript injection.
class BatchGrabber {
  static const _scanScript = '''
(() => {
  const items = [];
  const push = (url, type) => { if (url) items.push({url, type}); };
  document.querySelectorAll('video').forEach(v => {
    push(v.currentSrc || v.src, 'video');
    v.querySelectorAll('source').forEach(s => push(s.src, 'video'));
  });
  document.querySelectorAll('audio').forEach(a => {
    push(a.currentSrc || a.src, 'audio');
    a.querySelectorAll('source').forEach(s => push(s.src, 'audio'));
  });
  document.querySelectorAll('img').forEach(i => push(i.currentSrc || i.src, 'image'));
  return items;
})()
''';

  static const _imageExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp',
    '.bmp',
    '.svg',
  ];

  /// Runs the scan script in [controller]'s page and returns parsed media.
  static Future<List<MediaItem>> scanPage(
    InAppWebViewController controller,
  ) async {
    final raw = await controller.evaluateJavascript(source: _scanScript);
    return parseResults(raw);
  }

  /// Parses the raw JS result into a deduplicated list of [MediaItem].
  static List<MediaItem> parseResults(dynamic raw) {
    if (raw is! List) return [];
    final seen = <String>{};
    final items = <MediaItem>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final url = entry['url'];
      if (url is! String || url.isEmpty) continue;
      if (url.startsWith('blob:') || url.startsWith('data:')) continue;
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !NetworkDestinationPolicy.isSyntacticallyAllowed(uri)) {
        continue;
      }
      if (!seen.add(url)) continue;
      items.add(MediaItem(url: url, type: _typeFor(entry['type'], url)));
    }
    return items;
  }

  static MediaType _typeFor(dynamic type, String url) {
    switch (type) {
      case 'video':
        return MediaType.video;
      case 'audio':
        return MediaType.audio;
      case 'image':
        return MediaType.image;
    }
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (_imageExtensions.any(path.endsWith)) return MediaType.image;
    return MediaType.video;
  }
}
