import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_session_complete_callback.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/log_callback.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:ffmpeg_kit_flutter_new_audio/statistics_callback.dart';

typedef AudioDurationReader = Future<double?> Function(String inputPath);
typedef AsyncFfmpegExecutor =
    Future<FFmpegSession> Function(
      String command, [
      FFmpegSessionCompleteCallback? completeCallback,
      LogCallback? logCallback,
      StatisticsCallback? statisticsCallback,
    ]);

/// Extracts the audio track from a downloaded video.
class AudioExtractor {
  static const _channel = MethodChannel('com.nltdstudio.vidkit/audio_extractor');

  @visibleForTesting
  static AudioDurationReader? debugDurationReader;

  @visibleForTesting
  static AsyncFfmpegExecutor? debugExecuteAsync;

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
  static String buildCommand(
    String inputPath,
    String outputPath, {
    String bitrate = '128k',
  }) {
    final format = outputPath.split('.').last;
    final codec =
        format == 'mp3' ? '-acodec libmp3lame -ab $bitrate' : '-acodec copy';
    return '-y -i "$inputPath" -vn $codec "$outputPath"';
  }

  /// Runs the extraction. Calls Android native demuxer on Android, copy file as fallback on others.
  static Future<String?> extract(
    String inputPath, {
    String format = 'm4a',
    String bitrate = '128k',
    void Function(int percentage)? onProgress,
  }) async {
    try {
      final outputPath = outputPathFor(inputPath, format: format);
      if (_sameCanonicalPath(inputPath, outputPath)) {
        throw ArgumentError('Audio extraction source and destination must differ');
      }

      if (format == 'mp3') {
        int totalTimeMs = 1; // Default to avoid division by zero
        double? durationSeconds;
        if (debugDurationReader != null) {
          durationSeconds = await debugDurationReader!(inputPath);
        } else {
          final infoSession = await FFprobeKit.getMediaInformation(inputPath);
          final info = infoSession.getMediaInformation();
          final rawDuration = info?.getDuration();
          if (rawDuration != null) {
            durationSeconds = double.tryParse(rawDuration.trim());
          }
        }
        if (durationSeconds != null && durationSeconds > 0) {
          totalTimeMs = (durationSeconds * 1000).toInt();
        }

        // Use FFmpeg for MP3 encoding
        final command = buildCommand(inputPath, outputPath, bitrate: bitrate);
        final completer = Completer<ReturnCode?>();
        final executeAsync = debugExecuteAsync ?? FFmpegKit.executeAsync;
        await executeAsync(
          command,
          (session) async {
            try {
              final returnCode = await session.getReturnCode();
              if (ReturnCode.isSuccess(returnCode)) {
                debugPrint('FFmpeg mp3 encoding success');
              } else {
                debugPrint('FFmpeg mp3 encoding failed');
              }
              if (!completer.isCompleted) {
                completer.complete(returnCode);
              }
            } catch (e, st) {
              if (!completer.isCompleted) {
                completer.completeError(e, st);
              }
            }
          },
          (log) {
            // Could parse log for detailed progress, but usually we just wait.
          },
          (statistics) {
            final timeMs = statistics.getTime();
            if (timeMs >= 0 && totalTimeMs > 0) {
              int percentage = (timeMs / totalTimeMs * 100).toInt();
              if (percentage > 100) percentage = 100;
              onProgress?.call(percentage);
            }
          },
        );

        final rc = await completer.future;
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
      debugPrint('Audio extraction error: $e');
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
