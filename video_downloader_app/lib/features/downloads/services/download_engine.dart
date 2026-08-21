import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';

class DownloadEngineStatus {
  final double progress;
  final String baseSpeed;
  final String boostSpeed;
  final String eta;
  final bool isCompleted;
  final bool isFailed;
  final String? error;

  DownloadEngineStatus({
    required this.progress,
    required this.baseSpeed,
    required this.boostSpeed,
    this.eta = '',
    this.isCompleted = false,
    this.isFailed = false,
    this.error,
  });
}

class MultiThreadDownloadEngine {
  final Dio _dio = Dio();
  final Map<String, CancelToken> _cancelTokens = {};

  /// Bắt đầu tải một file với số luồng nhất định
  /// [onProgress] trả về (Progress %, Base Speed String, Boost Speed String)
  Future<void> startDownload({
    required String taskId,
    required String url,
    required String savePath,
    required int maxThreads,
    required Function(DownloadEngineStatus) onProgress,
  }) async {
    _cancelTokens[taskId] = CancelToken();

    try {
      // Resolve redirects explicitly so every destination is validated.
      final (validatedUrl, headResponse) = await _resolveDownloadUrl(
        Uri.parse(url),
        _cancelTokens[taskId],
      );
      final contentLengthHeader = headResponse.headers.value('content-length');
      final acceptRanges = headResponse.headers.value('accept-ranges');

      int totalBytes = 0;
      if (contentLengthHeader != null) {
        totalBytes = int.tryParse(contentLengthHeader) ?? 0;
      }

      bool canMultiThread =
          acceptRanges == 'bytes' && totalBytes > 0 && maxThreads > 1;
      int numThreads = canMultiThread ? maxThreads : 1;

      if (!canMultiThread) {
        // Tải đơn luồng (Fallback)
        await _downloadSingleThread(
          taskId,
          validatedUrl.toString(),
          savePath,
          totalBytes,
          onProgress,
        );
      } else {
        // Tải đa luồng
        await _downloadMultiThread(
          taskId,
          validatedUrl.toString(),
          savePath,
          totalBytes,
          numThreads,
          onProgress,
        );
      }
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        // Bị hủy
        return;
      }
      onProgress(
        DownloadEngineStatus(
          progress: 0,
          baseSpeed: '0 B/s',
          boostSpeed: '',
          isFailed: true,
          error: e.toString(),
        ),
      );
    } finally {
      _cancelTokens.remove(taskId);
    }
  }

  Future<(Uri, Response<dynamic>)> _resolveDownloadUrl(
    Uri initial,
    CancelToken? cancelToken,
  ) async {
    var current = await NetworkDestinationPolicy.validate(initial);
    for (
      var redirects = 0;
      redirects <= NetworkDestinationPolicy.maxRedirects;
      redirects++
    ) {
      final response = await _dio.headUri(
        current,
        cancelToken: cancelToken,
        options: Options(
          followRedirects: false,
          validateStatus: (status) =>
              status != null && status >= 200 && status < 400,
        ),
      );
      final status = response.statusCode ?? 0;
      if (status < 300) return (current, response);
      final location = response.headers.value('location');
      if (location == null ||
          redirects == NetworkDestinationPolicy.maxRedirects) {
        throw const NetworkDestinationException(
          'Unsafe or excessive redirect chain.',
        );
      }
      current = await NetworkDestinationPolicy.validateRedirect(
        current,
        location,
      );
    }
    throw const NetworkDestinationException('Unsafe redirect chain.');
  }

  void cancel(String taskId) {
    _cancelTokens[taskId]?.cancel('User cancelled');
    _cancelTokens.remove(taskId);
  }

  Future<void> _downloadSingleThread(
    String taskId,
    String url,
    String savePath,
    int totalBytes,
    Function(DownloadEngineStatus) onProgress,
  ) async {
    DateTime lastTime = DateTime.now();
    int lastDownloaded = 0;

    await _dio.download(
      url,
      savePath,
      cancelToken: _cancelTokens[taskId],
      options: Options(followRedirects: false),
      onReceiveProgress: (received, total) {
        final now = DateTime.now();
        final elapsed = now.difference(lastTime).inMilliseconds;

        if (elapsed > 500 || received == total) {
          final diff = received - lastDownloaded;
          final speedBytesPerSec = (diff / elapsed) * 1000;

          lastTime = now;
          lastDownloaded = received;

          onProgress(
            DownloadEngineStatus(
              progress: totalBytes > 0 ? (received / totalBytes) * 100 : 0.0,
              baseSpeed: _formatSpeed(speedBytesPerSec),
              boostSpeed: '',
            ),
          );
        }
      },
    );

    onProgress(
      DownloadEngineStatus(
        progress: 100,
        baseSpeed: '0 B/s',
        boostSpeed: '',
        isCompleted: true,
      ),
    );
  }

  Future<void> _downloadMultiThread(
    String taskId,
    String url,
    String savePath,
    int totalBytes,
    int numThreads,
    Function(DownloadEngineStatus) onProgress,
  ) async {
    int chunkSize = (totalBytes / numThreads).ceil();
    List<int> bytesReceivedPerThread = List.filled(numThreads, 0);
    List<int> lastBytesReceivedPerThread = List.filled(numThreads, 0);

    DateTime lastTime = DateTime.now();

    List<Future<void>> futures = [];

    for (int i = 0; i < numThreads; i++) {
      int start = i * chunkSize;
      int end = (i == numThreads - 1)
          ? totalBytes - 1
          : (start + chunkSize - 1);
      String partPath = '$savePath.part$i';

      futures.add(
        _downloadChunk(
          taskId: taskId,
          url: url,
          savePath: partPath,
          start: start,
          end: end,
          threadIndex: i,
          onReceive: (received) {
            bytesReceivedPerThread[i] = received;

            final now = DateTime.now();
            final elapsed = now.difference(lastTime).inMilliseconds;

            if (elapsed > 500) {
              // Tính tốc độ gốc (Luồng 0)
              int diffBase =
                  bytesReceivedPerThread[0] - lastBytesReceivedPerThread[0];
              double baseSpeedBytesPerSec = (diffBase / elapsed) * 1000;

              // Tính tốc độ Boost (Các luồng 1 -> n-1)
              int diffBoost = 0;
              for (int t = 1; t < numThreads; t++) {
                diffBoost +=
                    bytesReceivedPerThread[t] - lastBytesReceivedPerThread[t];
              }
              double boostSpeedBytesPerSec = (diffBoost / elapsed) * 1000;

              // Cập nhật last bytes
              for (int t = 0; t < numThreads; t++) {
                lastBytesReceivedPerThread[t] = bytesReceivedPerThread[t];
              }
              lastTime = now;

              // Tổng progress
              int totalReceived = bytesReceivedPerThread.reduce(
                (a, b) => a + b,
              );

              // Tính ETA
              double totalSpeed = baseSpeedBytesPerSec + boostSpeedBytesPerSec;
              String etaStr = '';
              if (totalSpeed > 0) {
                int bytesLeft = totalBytes - totalReceived;
                int secondsLeft = (bytesLeft / totalSpeed).round();
                if (secondsLeft < 60) {
                  etaStr = 'Còn ${secondsLeft}s';
                } else if (secondsLeft < 3600) {
                  etaStr = 'Còn ${secondsLeft ~/ 60}p ${secondsLeft % 60}s';
                } else {
                  etaStr =
                      'Còn ${secondsLeft ~/ 3600}h ${(secondsLeft % 3600) ~/ 60}p';
                }
              }

              onProgress(
                DownloadEngineStatus(
                  progress: (totalReceived / totalBytes) * 100,
                  baseSpeed: _formatSpeed(baseSpeedBytesPerSec),
                  boostSpeed: boostSpeedBytesPerSec > 0
                      ? '+ ${_formatSpeed(boostSpeedBytesPerSec)}'
                      : '',
                  eta: etaStr,
                ),
              );
            }
          },
        ),
      );
    }

    // Chờ tất cả luồng tải xong
    await Future.wait(futures);

    // Merge file
    onProgress(
      DownloadEngineStatus(
        progress: 99,
        baseSpeed: 'Đang nối file...',
        boostSpeed: '',
      ),
    );

    await _mergeFiles(savePath, numThreads);

    onProgress(
      DownloadEngineStatus(
        progress: 100,
        baseSpeed: '0 B/s',
        boostSpeed: '',
        isCompleted: true,
      ),
    );
  }

  Future<void> _downloadChunk({
    required String taskId,
    required String url,
    required String savePath,
    required int start,
    required int end,
    required int threadIndex,
    required Function(int) onReceive,
  }) async {
    final dio = Dio();
    await dio.download(
      url,
      savePath,
      cancelToken: _cancelTokens[taskId],
      options: Options(
        followRedirects: false,
        headers: {'Range': 'bytes=$start-$end'},
      ),
      onReceiveProgress: (received, total) {
        onReceive(received);
      },
    );
  }

  Future<void> _mergeFiles(String targetPath, int numThreads) async {
    File targetFile = File(targetPath);
    IOSink sink = targetFile.openWrite();

    for (int i = 0; i < numThreads; i++) {
      File partFile = File('$targetPath.part$i');
      if (await partFile.exists()) {
        await sink.addStream(partFile.openRead());
        await partFile.delete();
      }
    }
    await sink.close();
  }

  String _formatSpeed(double bytesPerSec) {
    if (bytesPerSec >= 1024 * 1024) {
      return '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
    } else if (bytesPerSec >= 1024) {
      return '${(bytesPerSec / 1024).toStringAsFixed(0)} KB/s';
    } else {
      return '${bytesPerSec.toStringAsFixed(0)} B/s';
    }
  }
}
