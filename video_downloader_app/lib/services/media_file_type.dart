import 'dart:io';

enum MediaFileType { audio, video, image, unsupported }

/// Classifies a canonical local file using only its extension.
///
/// This is deliberately shared by Files and Vault action boundaries so that
/// an audio file cannot be offered a video-only operation (or vice versa).
class MediaFileClassifier {
  const MediaFileClassifier._();

  static const _audioExtensions = {
    'mp3',
    'm4a',
    'wav',
    'aac',
    'flac',
    'ogg',
    'wma',
  };

  static const _videoExtensions = {
    'mp4',
    'mkv',
    'avi',
    'mov',
    'flv',
    'wmv',
    'webm',
    'm4v',
  };
  static const _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'svg',
  };

  static MediaFileType classify(File file) => classifyPath(file.path);

  static MediaFileType classifyPath(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return MediaFileType.unsupported;
    final extension = name.substring(dot + 1).toLowerCase();
    if (_audioExtensions.contains(extension)) return MediaFileType.audio;
    if (_videoExtensions.contains(extension)) return MediaFileType.video;
    if (_imageExtensions.contains(extension)) return MediaFileType.image;
    return MediaFileType.unsupported;
  }
}
