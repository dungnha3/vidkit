import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:video_downloader_app/core/platform/storage_capacity_service.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:video_downloader_app/features/downloads/services/download_policy.dart';

typedef DownloadUrlResolver =
    Future<(Uri, Response<dynamic>)> Function(
      Uri uri,
      CancelToken? cancelToken,
      Map<String, String>? headers,
    );
typedef DownloadClientFactory = Dio Function();
typedef FreeBytesForPath = Future<int> Function(String path);

class DownloadEngineStatus {
  final double progress;
  final String baseSpeed;
  final String boostSpeed;
  final String eta;
  final bool isCompleted;
  final bool isFailed;
  final String? error;
  final int bytesReceived;
  final int totalBytes;

  DownloadEngineStatus({
    required this.progress,
    required this.baseSpeed,
    required this.boostSpeed,
    this.eta = '',
    this.isCompleted = false,
    this.isFailed = false,
    this.error,
    this.bytesReceived = 0,
    this.totalBytes = 0,
  });
}

class _UserCancellation {
  const _UserCancellation();
}

class MultiThreadDownloadEngine {
  MultiThreadDownloadEngine({
    Dio? dio,
    DownloadUrlResolver? resolveDownloadUrl,
    DownloadClientFactory? createDio,
    FreeBytesForPath? freeBytesForPath,
  }) : _dio = dio ?? _createDio(),
       _injectedUrlResolver = resolveDownloadUrl,
       _downloadClientFactory = createDio ?? _createDio,
       _freeBytesForPath =
           freeBytesForPath ?? StorageCapacityService.freeBytesForPath;

  final Dio _dio;
  final DownloadUrlResolver? _injectedUrlResolver;
  final DownloadClientFactory _downloadClientFactory;
  final FreeBytesForPath _freeBytesForPath;
  final Map<String, CancelToken> _cancelTokens = {};
  final Map<String, Future<void>> _settlements = {};
  final DownloadPolicy _policy = const DownloadPolicy();

  static Dio _createDio() {
    final dio = Dio();
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: NetworkDestinationPolicy.createPinnedHttpClient,
    );
    return dio;
  }

  /// Bắt đầu tải một file với số luồng nhất định
  /// [onProgress] trả về (Progress %, Base Speed String, Boost Speed String)
  Future<void> startDownload({
    required String taskId,
    required String url,
    required String savePath,
    required int maxThreads,
    Map<String, String>? headers,
    required Function(DownloadEngineStatus) onProgress,
  }) async {
    final cancelToken = CancelToken();
    _cancelTokens[taskId] = cancelToken;
    final settled = Completer<void>();
    _settlements[taskId] = settled.future;

    try {
      // Resolve redirects explicitly so every destination is validated.
      final (
        validatedUrl,
        headResponse,
      ) = await (_injectedUrlResolver ?? _resolveDownloadUrl)(
        Uri.parse(url),
        cancelToken,
        headers,
      );
      final contentLengthHeader = headResponse.headers.value('content-length');
      final acceptRanges = headResponse.headers.value('accept-ranges');

      int totalBytes = 0;
      if (contentLengthHeader != null) {
        totalBytes = int.tryParse(contentLengthHeader) ?? 0;
      }
      _policy.validateDeclaredSize(totalBytes);

      final supportsRanges =
          acceptRanges?.toLowerCase() == 'bytes' && totalBytes > 0;
      bool canMultiThread = supportsRanges && maxThreads > 1;
      int numThreads = canMultiThread ? maxThreads : 1;
      final availableBytes = await _freeBytesForPath(
        File(savePath).parent.path,
      );
      final requiredBytes = totalBytes > 0
          ? totalBytes * (canMultiThread ? 2 : 1)
          : _policy.maxBytes;
      _policy.validateAvailableBytes(availableBytes, requiredBytes);

      if (!canMultiThread) {
        // Tải đơn luồng (Fallback)
        await _downloadSingleThread(
          validatedUrl.toString(),
          savePath,
          totalBytes,
          supportsRanges,
          cancelToken,
          headers,
          onProgress,
        ).timeout(_policy.deadline);
      } else {
        // Tải đa luồng
        await _downloadMultiThread(
          validatedUrl.toString(),
          savePath,
          totalBytes,
          numThreads,
          cancelToken,
          headers,
          onProgress,
        ).timeout(_policy.deadline);
      }
    } catch (e) {
      final isUserCancellation =
          e is DioException &&
          e.type == DioExceptionType.cancel &&
          e.error is _UserCancellation;
      if (!isUserCancellation && !_isResumableInterruption(e)) {
        await _cleanupDownloadFiles(savePath);
      }
      if (isUserCancellation) {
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
      if (identical(_cancelTokens[taskId], cancelToken)) {
        _cancelTokens.remove(taskId);
      }
      if (identical(_settlements[taskId], settled.future)) {
        _settlements.remove(taskId);
      }
      if (!settled.isCompleted) settled.complete();
    }
  }

  Future<(Uri, Response<dynamic>)> _resolveDownloadUrl(
    Uri initial,
    CancelToken? cancelToken,
    Map<String, String>? headers,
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
          headers: headers,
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
    _cancelTokens[taskId]?.cancel(const _UserCancellation());
  }

  Future<void> waitForSettlement(String taskId) async {
    final settlement = _settlements[taskId];
    if (settlement != null) await settlement;
  }

  Future<void> cancelAndDiscard(String taskId, String targetPath) async {
    cancel(taskId);
    final settlement = _settlements[taskId];
    if (settlement != null) await settlement;
    await _cleanupDownloadFilesStrict(targetPath);
  }

  Future<void> _downloadSingleThread(
    String url,
    String savePath,
    int totalBytes,
    bool supportsRanges,
    CancelToken cancelToken,
    Map<String, String>? headers,
    Function(DownloadEngineStatus) onProgress,
  ) async {
    DateTime lastTime = DateTime.now();
    final tempPath = '$savePath.download';
    final tempFile = File(tempPath);
    var existingBytes = await tempFile.exists() ? await tempFile.length() : 0;

    if (!supportsRanges || existingBytes > totalBytes) {
      if (existingBytes > 0) await tempFile.delete();
      existingBytes = 0;
    } else if (existingBytes == totalBytes) {
      await tempFile.rename(savePath);
      onProgress(
        DownloadEngineStatus(
          progress: 100,
          baseSpeed: '0 B/s',
          boostSpeed: '',
          isCompleted: true,
          bytesReceived: totalBytes,
          totalBytes: totalBytes,
        ),
      );
      return;
    }

    final requestStart = existingBytes;
    var lastDownloaded = existingBytes;
    late final Response<dynamic> response;
    try {
      response = await _dio.download(
        url,
        tempPath,
        cancelToken: cancelToken,
        deleteOnError: false,
        fileAccessMode: existingBytes > 0
            ? FileAccessMode.append
            : FileAccessMode.write,
        options: Options(
          followRedirects: false,
          validateStatus: existingBytes > 0 ? (status) => status == 206 : null,
          headers: {
            ...?headers,
            if (existingBytes > 0)
              'Range': 'bytes=$existingBytes-${totalBytes - 1}',
          },
        ),
        onReceiveProgress: (received, total) {
          final resumedReceived = requestStart + received;
          try {
            _policy.validateReceivedBytes(resumedReceived);
          } on DownloadPolicyException catch (error) {
            cancelToken.cancel(error.message);
            return;
          }
          final now = DateTime.now();
          final elapsed = now.difference(lastTime).inMilliseconds;

          if (elapsed > 500 || received == total) {
            final diff = resumedReceived - lastDownloaded;
            final speedBytesPerSec = (diff / elapsed) * 1000;

            lastTime = now;
            lastDownloaded = resumedReceived;

            onProgress(
              DownloadEngineStatus(
                progress: totalBytes > 0
                    ? (resumedReceived / totalBytes) * 100
                    : 0.0,
                baseSpeed: _formatSpeed(speedBytesPerSec),
                boostSpeed: '',
                bytesReceived: resumedReceived,
                totalBytes: totalBytes,
              ),
            );
          }
        },
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (existingBytes > 0 && (status == 200 || status == 416)) {
        if (await tempFile.exists()) await tempFile.delete();
        return _downloadSingleThread(
          url,
          savePath,
          totalBytes,
          false,
          cancelToken,
          headers,
          onProgress,
        );
      }
      rethrow;
    }

    if (existingBytes > 0) {
      final contentRange = response.headers.value('content-range');
      final expectedPrefix = 'bytes $existingBytes-${totalBytes - 1}/';
      if (!(contentRange?.startsWith(expectedPrefix) ?? false)) {
        throw const DownloadPolicyException('Invalid Content-Range response.');
      }
    }
    final actualBytes = await tempFile.length();
    _policy.validateReceivedBytes(actualBytes);
    if (totalBytes > 0 && actualBytes != totalBytes) {
      throw const DownloadPolicyException('Download size mismatch.');
    }
    await tempFile.rename(savePath);

    onProgress(
      DownloadEngineStatus(
        progress: 100,
        baseSpeed: '0 B/s',
        boostSpeed: '',
        isCompleted: true,
        bytesReceived: totalBytes,
        totalBytes: totalBytes,
      ),
    );
  }

  Future<void> _downloadMultiThread(
    String url,
    String savePath,
    int totalBytes,
    int numThreads,
    CancelToken cancelToken,
    Map<String, String>? headers,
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
      final partFile = File(partPath);
      final expectedBytes = end - start + 1;
      var existingBytes = await partFile.exists() ? await partFile.length() : 0;
      if (existingBytes > expectedBytes) {
        await partFile.delete();
        existingBytes = 0;
      }
      bytesReceivedPerThread[i] = existingBytes;
      lastBytesReceivedPerThread[i] = existingBytes;
      if (existingBytes == expectedBytes) continue;

      futures.add(
        _downloadChunk(
          url: url,
          savePath: partPath,
          start: start,
          end: end,
          existingBytes: existingBytes,
          cancelToken: cancelToken,
          threadIndex: i,
          headers: headers,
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
                  bytesReceived: totalReceived,
                  totalBytes: totalBytes,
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
        bytesReceived: totalBytes,
        totalBytes: totalBytes,
      ),
    );

    await _mergeFiles(savePath, numThreads, totalBytes);

    onProgress(
      DownloadEngineStatus(
        progress: 100,
        baseSpeed: '0 B/s',
        boostSpeed: '',
        isCompleted: true,
        bytesReceived: totalBytes,
        totalBytes: totalBytes,
      ),
    );
  }

  Future<void> _downloadChunk({
    required String url,
    required String savePath,
    required int start,
    required int end,
    required int existingBytes,
    required CancelToken cancelToken,
    required int threadIndex,
    Map<String, String>? headers,
    required Function(int) onReceive,
  }) async {
    final dio = _downloadClientFactory();
    final expectedBytes = end - start + 1;
    final requestStart = start + existingBytes;
    final response = await dio.download(
      url,
      savePath,
      cancelToken: cancelToken,
      deleteOnError: false,
      fileAccessMode: existingBytes > 0
          ? FileAccessMode.append
          : FileAccessMode.write,
      options: Options(
        followRedirects: false,
        validateStatus: (status) => status == 206,
        headers: {...?headers, 'Range': 'bytes=$requestStart-$end'},
      ),
      onReceiveProgress: (received, total) {
        _policy.validateReceivedBytes(
          existingBytes + received,
          expectedRangeBytes: expectedBytes,
        );
        onReceive(existingBytes + received);
      },
    );
    final contentRange = response.headers.value('content-range');
    if (contentRange != 'bytes $requestStart-$end/*' &&
        !(contentRange?.startsWith('bytes $requestStart-$end/') ?? false)) {
      throw const DownloadPolicyException('Invalid Content-Range response.');
    }
    final actualBytes = await File(savePath).length();
    if (actualBytes != expectedBytes) {
      throw const DownloadPolicyException('Range response length mismatch.');
    }
  }

  Future<void> _mergeFiles(
    String targetPath,
    int numThreads,
    int expectedBytes,
  ) async {
    final availableBytes = await _freeBytesForPath(
      File(targetPath).parent.path,
    );
    _policy.validateAvailableBytes(availableBytes, expectedBytes);
    final stagedPath = '$targetPath.merging';
    final targetFile = File(stagedPath);
    final sink = targetFile.openWrite();

    for (int i = 0; i < numThreads; i++) {
      File partFile = File('$targetPath.part$i');
      if (await partFile.exists()) {
        await sink.addStream(partFile.openRead());
        await partFile.delete();
      }
    }
    await sink.close();
    if (await targetFile.length() != expectedBytes) {
      await targetFile.delete();
      throw const DownloadPolicyException('Merged download size mismatch.');
    }
    await targetFile.rename(targetPath);
  }

  Future<void> _cleanupDownloadFiles(String targetPath) async {
    final directory = File(targetPath).parent;
    final baseName = File(targetPath).uri.pathSegments.last;
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name == '$baseName.download' ||
          name == '$baseName.merging' ||
          name.startsWith('$baseName.part')) {
        try {
          await entity.delete();
        } on FileSystemException {
          // Best-effort cleanup; the next retry uses fresh staging files.
        }
      }
    }
  }

  Future<void> _cleanupDownloadFilesStrict(String targetPath) async {
    final directory = File(targetPath).parent;
    final baseName = File(targetPath).uri.pathSegments.last;
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final partPattern = RegExp(
        '^${RegExp.escape(baseName)}\\.part\\d+' + r'$',
      );
      if (name == '$baseName.download' ||
          name == '$baseName.merging' ||
          partPattern.hasMatch(name)) {
        await entity.delete();
      }
    }

    // Delete the destination itself only when it is unambiguously an
    // app-owned staging artifact. A normal public-looking media path may be a
    // completed file and must survive record cleanup.
    final target = File(targetPath);
    if (await target.exists() && _isOwnedStagingPath(target)) {
      await target.delete();
    }
  }

  bool _isOwnedStagingPath(File file) {
    final segments = file.parent.uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
    final parentName = segments.isEmpty ? '' : segments.last;
    final name = file.uri.pathSegments.last;
    return parentName == '.pending' || name.endsWith('.source');
  }

  bool _isResumableInterruption(Object error) {
    return (error is DioException && error.type != DioExceptionType.cancel) ||
        error is TimeoutException;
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
