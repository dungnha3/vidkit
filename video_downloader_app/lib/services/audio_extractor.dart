import 'dart:io';
import 'package:flutter/services.dart';

/// Extracts the audio track from a downloaded video.
class AudioExtractor {
  static const _channel = MethodChannel('com.example.video_downloader_app/audio_extractor');

  /// Builds the output path next to the input, swapping extension for [format].
  static String outputPathFor(String inputPath, {String format = 'm4a'}) {
    final slash = inputPath.lastIndexOf('/');
    final dot = inputPath.lastIndexOf('.');
    if (dot > slash) {
      return '${inputPath.substring(0, dot)}.$format';
    }
    return '$inputPath.$format';
  }

  /// Builds the FFmpeg command line string (kept for backward compatibility/testing).
  static String buildCommand(String inputPath, String outputPath) {
    final format = outputPath.split('.').last;
    final codec = format == 'mp3' ? '-acodec libmp3lame' : '-acodec copy';
    return '-y -i "$inputPath" -vn $codec "$outputPath"';
  }

  /// Runs the extraction. Calls Android native demuxer on Android, copy file as fallback on others.
  static Future<String?> extract(String inputPath, {String format = 'm4a'}) async {
    try {
      final outputPath = outputPathFor(inputPath, format: format);
      if (Platform.isAndroid) {
        final result = await _channel.invokeMethod<String>('extractAudio', {
          'inputPath': inputPath,
          'outputPath': outputPath,
        });
        return result;
      } else {
        // Fallback for non-Android platforms (e.g. testing): Copy file
        final inputFile = File(inputPath);
        if (await inputFile.exists()) {
          final outFile = await inputFile.copy(outputPath);
          return outFile.path;
        }
      }
    } catch (e) {
      print('Audio extraction error: $e');
    }
    return null;
  }
}
