import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class ThumbnailService {
  static String _pathKey(String path) {
    var hash = 0xcbf29ce484222325;
    for (final unit in path.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x100000001b3) & 0xffffffffffffffff;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  static Future<String> _resolveThumbnailPath(
    String videoPath, {
    required bool createDir,
  }) async {
    final normalized = videoPath.replaceAll('\\', '/');
    final fileName = normalized.split('/').last;
    final dir = await getApplicationDocumentsDirectory();
    final thumbDir = Directory('${dir.path}/.thumbnails');
    if (createDir && !await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    return '${thumbDir.path}/${_pathKey(normalized)}_$fileName.jpg';
  }

  /// Returns the path where the thumbnail image for a video should be stored.
  static Future<String> getThumbnailPath(String videoPath) =>
      _resolveThumbnailPath(videoPath, createDir: true);

  /// Deletes the cached thumbnail for [videoPath] if one exists.
  static Future<void> deleteThumbnailFor(String videoPath) async {
    try {
      final outPath = await _resolveThumbnailPath(videoPath, createDir: false);
      final outFile = File(outPath);
      if (await outFile.exists()) {
        await outFile.delete();
      }
    } catch (_) {
      // Best-effort cleanup only.
    }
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
