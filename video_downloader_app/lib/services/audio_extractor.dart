import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';

/// Extracts the audio track from a downloaded video using ffmpeg.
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

  /// Builds the ffmpeg CLI command. m4a copies the AAC stream without
  /// re-encoding; mp3 re-encodes with libmp3lame.
  static String buildCommand(String inputPath, String outputPath) {
    final isMp3 = outputPath.toLowerCase().endsWith('.mp3');
    final codec = isMp3 ? '-acodec libmp3lame -q:a 2' : '-acodec copy';
    return '-y -i "$inputPath" -vn $codec "$outputPath"';
  }

  /// Runs the extraction. Returns the output path on success, null on failure.
  static Future<String?> extract(String inputPath, {String format = 'm4a'}) async {
    final outputPath = outputPathFor(inputPath, format: format);
    final session = await FFmpegKit.execute(buildCommand(inputPath, outputPath));
    final returnCode = await session.getReturnCode();
    return ReturnCode.isSuccess(returnCode) ? outputPath : null;
  }
}
