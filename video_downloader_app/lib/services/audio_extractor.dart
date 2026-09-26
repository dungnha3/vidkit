import 'dart:io';
import 'package:flutter/services.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';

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
  static String buildCommand(String inputPath, String outputPath, {String bitrate = '128k'}) {
    final format = outputPath.split('.').last;
    final codec = format == 'mp3' ? '-acodec libmp3lame -ab $bitrate' : '-acodec copy';
    return '-y -i "$inputPath" -vn $codec "$outputPath"';
  }

  /// Runs the extraction. Calls Android native demuxer on Android, copy file as fallback on others.
  static Future<String?> extract(String inputPath, {String format = 'm4a', String bitrate = '128k', void Function(int percentage)? onProgress}) async {
    try {
      final outputPath = outputPathFor(inputPath, format: format);
      if (_sameCanonicalPath(inputPath, outputPath)) {
        throw ArgumentError('Audio extraction source and destination must differ');
      }
      
      if (format == 'mp3') {
        int totalTimeMs = 1; // Default to avoid division by zero
        final infoSession = await FFprobeKit.getMediaInformation(inputPath);
        final info = infoSession.getMediaInformation();
        if (info != null && info.getDuration() != null) {
          totalTimeMs = (double.parse(info.getDuration()!) * 1000).toInt();
        }

        // Use FFmpeg for MP3 encoding
        final command = buildCommand(inputPath, outputPath, bitrate: bitrate);
        final session = await FFmpegKit.executeAsync(command, (session) async {
          final returnCode = await session.getReturnCode();
          if (ReturnCode.isSuccess(returnCode)) {
            print('FFmpeg mp3 encoding success');
          } else {
            print('FFmpeg mp3 encoding failed');
          }
        }, (log) {
          // Could parse log for detailed progress, but usually we just wait.
        }, (statistics) {
           final timeMs = statistics.getTime();
           if (timeMs >= 0 && totalTimeMs > 0) {
             int percentage = (timeMs / totalTimeMs * 100).toInt();
             if (percentage > 100) percentage = 100;
             onProgress?.call(percentage);
           }
        });
        
        await session.getReturnCode(); // Wait for completion
        final rc = await session.getReturnCode();
        if (ReturnCode.isSuccess(rc)) {
          return outputPath;
        }
        return null;
      }
      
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

  static bool _sameCanonicalPath(String first, String second) {
    final a = File(first).absolute.path;
    final b = File(second).absolute.path;
    return Platform.isWindows
        ? a.toLowerCase() == b.toLowerCase()
        : a == b;
  }
}
