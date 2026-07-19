/// Extracts the audio track from a downloaded video.
/// [Note] FFmpeg was removed due to build stability issues. 
/// Audio extraction is temporarily disabled until a modern alternative is integrated.
class AudioExtractor {
  /// Builds the output path next to the input, swapping extension for [format].
  static String outputPathFor(String inputPath, {String format = 'm4a'}) {
    final slash = inputPath.lastIndexOf('/');
    final dot = inputPath.lastIndexOf('.');
    if (dot > slash) {
      return '${inputPath.substring(0, dot)}.$format';
    }
    return '$inputPath.$format';
  }

  /// Runs the extraction. Currently disabled.
  static Future<String?> extract(String inputPath, {String format = 'm4a'}) async {
    // Placeholder implementation as FFmpeg library was removed for build stability.
    // In a future update, we can use a dedicated native audio library.
    return null;
  }
}
