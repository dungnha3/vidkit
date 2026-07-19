import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';

class ThumbnailService {
  /// Returns the path where the thumbnail image for a video should be stored.
  static Future<String> getThumbnailPath(String videoPath) async {
    final fileName = videoPath.split('/').last;
    final dir = await getApplicationDocumentsDirectory();
    final thumbDir = Directory('${dir.path}/.thumbnails');
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    return '${thumbDir.path}/$fileName.jpg';
  }

  /// Asynchronously generates a scaled down JPEG frame from the given video file.
  static Future<void> generateThumbnail(String videoPath) async {
    try {
      final outPath = await getThumbnailPath(videoPath);
      final outFile = File(outPath);
      if (await outFile.exists()) return; // Already generated

      // Run FFmpeg to extract 1 frame at 1 second, scaled to 256px width
      final cmd = '-y -i "$videoPath" -ss 00:00:01 -vframes 1 -vf "scale=256:-1" "$outPath"';
      await FFmpegKit.execute(cmd);
    } catch (_) {
      // Fail silently, fall back to default icon
    }
  }
}
