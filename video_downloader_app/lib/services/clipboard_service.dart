import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ClipboardService {
  /// Returns plain-text clipboard content, or null if unavailable.
  static Future<String?> getClipboardText() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      return data?.text;
    } catch (e) {
      debugPrint('Failed to read clipboard: $e');
      return null;
    }
  }

  /// Checks whether [text] is a valid HTTP or HTTPS URL.
  static bool hasVideoUrl(String text) {
    final uri = Uri.tryParse(text.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
