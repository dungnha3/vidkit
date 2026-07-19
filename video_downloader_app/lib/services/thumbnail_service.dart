import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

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

      await VideoThumbnail.thumbnailFile(
        video: videoPath,
        thumbnailPath: outPath,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 256,
        quality: 75,
      );
    } catch (_) {
      // Fail silently, fall back to default icon
    }
  }
}
