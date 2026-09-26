import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:video_downloader_app/services/direct_media_policy.dart';

enum MediaType { video, audio, image }

class BatchScanException implements Exception {
  const BatchScanException();
}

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
    return segments.last;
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
    if (raw is! List) throw const BatchScanException();
    final seen = <String>{};
    final items = <MediaItem>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final url = entry['url'];
      if (url is! String || url.isEmpty) continue;
      final contentType = entry['contentType'] is String
          ? entry['contentType'] as String
          : entry['mimeType'] is String
          ? entry['mimeType'] as String
          : '';
      if (DirectMediaPolicy.isRejected(url, contentType: contentType)) {
        continue;
      }
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !NetworkDestinationPolicy.isSyntacticallyAllowed(uri)) {
        continue;
      }
      final type = _typeFor(entry['type'], url, contentType: contentType);
      if (type == MediaType.video &&
          !DirectMediaPolicy.isDirectVideo(
            url,
            contentType: contentType,
            resourceType: entry['type'] is String
                ? entry['type'] as String
                : '',
          )) {
        continue;
      }
      if (!seen.add(url)) continue;
      items.add(MediaItem(url: url, type: type));
    }
    return items;
  }

  static MediaType _typeFor(
    dynamic type,
    String url, {
    String contentType = '',
  }) {
    switch (type) {
      case 'video':
        return MediaType.video;
      case 'audio':
        return MediaType.audio;
      case 'image':
        return MediaType.image;
    }
    final lowerContentType = contentType.toLowerCase();
    if (lowerContentType.startsWith('audio/')) return MediaType.audio;
    if (lowerContentType.startsWith('image/')) return MediaType.image;
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (_imageExtensions.any(path.endsWith)) return MediaType.image;
    return MediaType.video;
  }
}
