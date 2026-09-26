class DirectMediaPolicy {
  const DirectMediaPolicy._();

  static bool isRejected(String url, {String contentType = ''}) {
    final lower = url.toLowerCase();
    final type = contentType.toLowerCase();
    final uri = Uri.tryParse(url);
    final fileName = uri == null || uri.pathSegments.isEmpty
        ? ''
        : uri.pathSegments.last.toLowerCase();
    return lower.startsWith('blob:') ||
        lower.startsWith('data:') ||
        RegExp(r'\.(?:m3u8|ts|m4s)$').hasMatch(fileName) ||
        type.contains('mpegurl') ||
        type.contains('mp2t');
  }

  static bool isDirectVideo(
    String url, {
    String contentType = '',
    String resourceType = '',
  }) {
    if (isRejected(url, contentType: contentType)) return false;
    final lowerType = contentType.toLowerCase();
    final lowerResource = resourceType.toLowerCase();
    if (lowerType.startsWith('video/') ||
        lowerResource == 'media' ||
        lowerResource == 'video') {
      return true;
    }
    return RegExp(
      r'\.(?:mp4|webm|mov|avi|mkv)(?:\?|$)|'
      r'googlevideo\.com|video\.twimg\.com|fbcdn\.net.*video|'
      r'(?:tiktokcdn|tiktokv)\.com|mime(?:_type)?=video',
      caseSensitive: false,
    ).hasMatch(url);
  }
}
