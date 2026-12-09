import 'dart:async';
import 'dart:convert';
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
  final bool isMerging;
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
    this.isMerging = false,
    this.error,
    this.bytesReceived = 0,
    this.totalBytes = 0,
  });
}

class _UserCancellation {
  const _UserCancellation();
}

class _ResumeMetadata {
  const _ResumeMetadata({
    required this.sourceUrl,
    required this.totalBytes,
    required this.threadCount,
    required this.validator,
  });

  final String sourceUrl;
  final int totalBytes;
  final int threadCount;
  final String validator;

  Map<String, Object> toJson() => {
    'version': 1,
    'sourceUrl': sourceUrl,
    'totalBytes': totalBytes,
    'threadCount': threadCount,
    'validator': validator,
  };

  static _ResumeMetadata? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        return null;
      }
      final sourceUrl = decoded['sourceUrl'];
      final totalBytes = decoded['totalBytes'];
      final threadCount = decoded['threadCount'];
      final validator = decoded['validator'];
      if (sourceUrl is! String ||
          totalBytes is! int ||
          threadCount is! int ||
          validator is! String ||
          sourceUrl.isEmpty ||
          totalBytes <= 0 ||
          threadCount <= 0 ||
          validator.isEmpty) {
        return null;
      }
      return _ResumeMetadata(
        sourceUrl: sourceUrl,
        totalBytes: totalBytes,
        threadCount: threadCount,
        validator: validator,
      );
    } catch (_) {
      return null;
    }
  }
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
    required void Function(DownloadEngineStatus) onProgress,
  }) async {
    if (_cancelTokens.containsKey(taskId) || _settlements.containsKey(taskId)) {
      throw StateError('Download task $taskId is already running.');
    }

    final cancelToken = CancelToken();
    _cancelTokens[taskId] = cancelToken;
    final settled = Completer<void>();
    _settlements[taskId] = settled.future;

    try {
      final initialUrl = Uri.parse(url);
      final requestHeaders = _sanitizeRequestHeaders(headers);
      // Resolve redirects explicitly so every destination is validated.
      final (
        validatedUrl,
        headResponse,
      ) = await (_injectedUrlResolver ?? _resolveDownloadUrl)(
        initialUrl,
        cancelToken,
        requestHeaders,
      );
      final resolvedHeaders = _headersForDestination(
        initialUrl,
        validatedUrl,
        requestHeaders,
      );
      final contentLengthHeader = headResponse.headers.value('content-length');
      final acceptRanges = headResponse.headers.value('accept-ranges');
      final contentRange = headResponse.headers.value('content-range');

      int totalBytes = 0;
      final rangedTotal = _totalBytesFromContentRange(contentRange);
      if (rangedTotal != null) {
        totalBytes = rangedTotal;
      } else if (headResponse.statusCode != 206 && contentLengthHeader != null) {
        totalBytes = int.tryParse(contentLengthHeader) ?? 0;
      }
      _policy.validateDeclaredSize(totalBytes);

      final supportsRanges =
          (headResponse.statusCode == 206 ||
              acceptRanges?.toLowerCase() == 'bytes') &&
          totalBytes > 0;
      final requestedThreads = maxThreads < 1 ? 1 : maxThreads;
      final numThreads = supportsRanges && totalBytes > 1
          ? (requestedThreads > totalBytes ? totalBytes : requestedThreads)
          : 1;
      final canMultiThread = numThreads > 1;
      final resumeValidator = await _prepareResumeState(
        savePath: savePath,
        sourceUrl: initialUrl.toString(),
        totalBytes: totalBytes,
        threadCount: numThreads,
        supportsRanges: supportsRanges,
        response: headResponse,
      );
      final availableBytes = await _freeBytesForPath(
        File(savePath).parent.path,
      );
      final stagedBytes = totalBytes > 0
          ? await _existingTransferBytes(
              savePath,
              numThreads: numThreads,
              multiThread: canMultiThread,
            )
          : 0;
      final remainingTransferBytes = totalBytes > 0
          ? (stagedBytes >= totalBytes ? 0 : totalBytes - stagedBytes)
          : _policy.maxBytes;
      // Multi-threaded downloads need one additional full-file allocation for
      // the atomic merge. Existing part bytes already consume disk space, so
      // only the missing transfer bytes are counted again here.
      final requiredBytes = remainingTransferBytes +
          (canMultiThread && totalBytes > 0 ? totalBytes : 0);
      _policy.validateAvailableBytes(availableBytes, requiredBytes);

      if (!canMultiThread) {
        // Tải đơn luồng (Fallback)
        await _downloadSingleThread(
          validatedUrl.toString(),
          savePath,
          totalBytes,
          supportsRanges,
          cancelToken,
          resolvedHeaders,
          resumeValidator,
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
          resolvedHeaders,
          resumeValidator,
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
    var currentHeaders = _sanitizeRequestHeaders(headers);
    for (
      var redirects = 0;
      redirects <= NetworkDestinationPolicy.maxRedirects;
      redirects++
    ) {
      var response = await _dio.headUri<dynamic>(
        current,
        cancelToken: cancelToken,
        options: Options(
          followRedirects: false,
          headers: currentHeaders,
          validateStatus: (status) =>
              status != null && status >= 200 && status < 500,
        ),
      );
      var status = response.statusCode ?? 0;
      if (status == 403 || status == 405 || status == 501) {
        response = await _probeWithRangeGet(
          current,
          cancelToken,
          currentHeaders,
        );
        status = response.statusCode ?? 0;
      }
      if (status < 300) return (current, response);
      if (status >= 400) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          message: 'Media metadata request failed with HTTP $status.',
        );
      }
      final location = response.headers.value('location');
      if (location == null ||
          redirects == NetworkDestinationPolicy.maxRedirects) {
        throw const NetworkDestinationException(
          'Unsafe or excessive redirect chain.',
        );
      }
      final next = await NetworkDestinationPolicy.validateRedirect(
        current,
        location,
      );
      currentHeaders = _headersForDestination(
        current,
        next,
        currentHeaders,
      );
      current = next;
    }
    throw const NetworkDestinationException('Unsafe redirect chain.');
  }

  Future<Response<dynamic>> _probeWithRangeGet(
    Uri uri,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  ) async {
    final response = await _dio.getUri<ResponseBody>(
      uri,
      cancelToken: cancelToken,
      options: Options(
        followRedirects: false,
        responseType: ResponseType.stream,
        headers: {...?headers, 'Range': 'bytes=0-0'},
        validateStatus: (status) =>
            status != null && status >= 200 && status < 500,
      ),
    );
    final body = response.data;
    if (body != null) {
      final subscription = body.stream.listen((_) {});
      await subscription.cancel();
    }
    return response;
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
    String? resumeValidator,
    void Function(DownloadEngineStatus) onProgress,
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
      await _deleteResumeMetadata(savePath);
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
            if (existingBytes > 0 && resumeValidator != null)
              'If-Range': resumeValidator,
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
            final elapsedMs = elapsed <= 0 ? 1 : elapsed;
            final speedBytesPerSec = (diff / elapsedMs) * 1000;
            final reportedTotal = totalBytes > 0
                ? totalBytes
                : (total > 0 ? requestStart + total : 0);

            lastTime = now;
            lastDownloaded = resumedReceived;

            onProgress(
              DownloadEngineStatus(
                progress: reportedTotal > 0
                    ? (resumedReceived / reportedTotal) * 100
                    : 0.0,
                baseSpeed: _formatSpeed(speedBytesPerSec),
                boostSpeed: '',
                bytesReceived: resumedReceived,
                totalBytes: reportedTotal,
              ),
            );
          }
        },
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (existingBytes > 0 &&
          (status == 200 || status == 412 || status == 416)) {
        if (await tempFile.exists()) await tempFile.delete();
        return _downloadSingleThread(
          url,
          savePath,
          totalBytes,
          false,
          cancelToken,
          headers,
          resumeValidator,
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
    await _deleteResumeMetadata(savePath);
    final completedTotal = totalBytes > 0 ? totalBytes : actualBytes;

    onProgress(
      DownloadEngineStatus(
        progress: 100,
        baseSpeed: '0 B/s',
        boostSpeed: '',
        isCompleted: true,
        bytesReceived: actualBytes,
        totalBytes: completedTotal,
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
    String? resumeValidator,
    void Function(DownloadEngineStatus) onProgress,
  ) async {
    final effectiveThreads = numThreads > totalBytes ? totalBytes : numThreads;
    final baseChunk = totalBytes ~/ effectiveThreads;
    final remainder = totalBytes % effectiveThreads;
    List<int> bytesReceivedPerThread = List.filled(effectiveThreads, 0);
    List<int> lastBytesReceivedPerThread = List.filled(effectiveThreads, 0);

    DateTime lastTime = DateTime.now();

    List<Future<void>> futures = [];

    for (int i = 0; i < effectiveThreads; i++) {
      final expectedBytes = baseChunk + (i < remainder ? 1 : 0);
      final start = i * baseChunk + (i < remainder ? i : remainder);
      final end = start + expectedBytes - 1;
      String partPath = '$savePath.part$i';
      final partFile = File(partPath);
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
          resumeValidator: resumeValidator,
          isResuming: existingBytes > 0 ||
              bytesReceivedPerThread.any((bytes) => bytes > 0),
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
              for (int t = 1; t < effectiveThreads; t++) {
                diffBoost +=
                    bytesReceivedPerThread[t] - lastBytesReceivedPerThread[t];
              }
              double boostSpeedBytesPerSec = (diffBoost / elapsed) * 1000;

              // Cập nhật last bytes
              for (int t = 0; t < effectiveThreads; t++) {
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
                  etaStr = '${secondsLeft}s';
                } else if (secondsLeft < 3600) {
                  etaStr = '${secondsLeft ~/ 60}m ${secondsLeft % 60}s';
                } else {
                  etaStr =
                      '${secondsLeft ~/ 3600}h ${(secondsLeft % 3600) ~/ 60}m';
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
        baseSpeed: '',
        boostSpeed: '',
        isMerging: true,
        bytesReceived: totalBytes,
        totalBytes: totalBytes,
      ),
    );

    await _mergeFiles(savePath, effectiveThreads, totalBytes);
    await _deleteResumeMetadata(savePath);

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
    String? resumeValidator,
    required bool isResuming,
    required void Function(int) onReceive,
  }) async {
    final dio = _downloadClientFactory();
    final expectedBytes = end - start + 1;
    final requestStart = start + existingBytes;
    late final Response<dynamic> response;
    try {
      response = await dio.download(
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
          headers: {
            ...?headers,
            'Range': 'bytes=$requestStart-$end',
            if (isResuming && resumeValidator != null)
              'If-Range': resumeValidator,
          },
        ),
        onReceiveProgress: (received, total) {
          try {
            _policy.validateReceivedBytes(
              existingBytes + received,
              expectedRangeBytes: expectedBytes,
            );
          } on DownloadPolicyException catch (error) {
            cancelToken.cancel(error.message);
            return;
          }
          onReceive(existingBytes + received);
        },
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (isResuming && (status == 200 || status == 412 || status == 416)) {
        throw const DownloadPolicyException(
          'Download source changed while resuming.',
        );
      }
      rethrow;
    }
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
    if (await targetFile.exists()) await targetFile.delete();

    final parts = <File>[];
    for (var i = 0; i < numThreads; i++) {
      final part = File('$targetPath.part$i');
      if (!await part.exists()) {
        throw const DownloadPolicyException('Download part is missing.');
      }
      parts.add(part);
    }

    final sink = targetFile.openWrite();
    try {
      for (final part in parts) {
        await sink.addStream(part.openRead());
      }
    } finally {
      await sink.close();
    }
    if (await targetFile.length() != expectedBytes) {
      await targetFile.delete();
      throw const DownloadPolicyException('Merged download size mismatch.');
    }
    await targetFile.rename(targetPath);
    // Keep every part intact until the merged file has been validated and
    // committed. A crash or disk error during merge can then resume without
    // throwing away chunks that were already downloaded successfully.
    for (final part in parts) {
      if (await part.exists()) await part.delete();
    }
  }

  Future<void> _cleanupDownloadFiles(String targetPath) async {
    final directory = File(targetPath).parent;
    final baseName = File(targetPath).uri.pathSegments.last;
    if (!await directory.exists()) return;
    final partPattern = RegExp(
      '^${RegExp.escape(baseName)}\\.part\\d+\$',
    );
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name == '$baseName.download' ||
          name == '$baseName.merging' ||
          partPattern.hasMatch(name)) {
        try {
          await entity.delete();
        } on FileSystemException {
          // Best-effort cleanup; the next retry uses fresh staging files.
        }
      }
    }
    await _deleteResumeMetadata(targetPath);
  }

  Future<void> _cleanupDownloadFilesStrict(String targetPath) async {
    final directory = File(targetPath).parent;
    final baseName = File(targetPath).uri.pathSegments.last;
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final partPattern = RegExp(
        '^${RegExp.escape(baseName)}\\.part\\d+\$',
      );
      if (name == '$baseName.download' ||
          name == '$baseName.merging' ||
          name == '$baseName.resume.json' ||
          name == '$baseName.resume.json.tmp' ||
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
    if (error is TimeoutException) return true;
    if (error is DownloadPolicyException && error.preserveStaging) return true;
    if (error is! DioException) return false;
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return true;
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        return status == 408 ||
            status == 425 ||
            status == 429 ||
            (status != null && status >= 500 && status <= 599);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
        return false;
    }
  }

  Future<int> _existingTransferBytes(
    String targetPath, {
    required int numThreads,
    required bool multiThread,
  }) async {
    if (!multiThread) {
      final staged = File('$targetPath.download');
      return await staged.exists() ? await staged.length() : 0;
    }

    var total = 0;
    for (var i = 0; i < numThreads; i++) {
      final part = File('$targetPath.part$i');
      if (await part.exists()) total += await part.length();
    }
    return total;
  }

  Future<String?> _prepareResumeState({
    required String savePath,
    required String sourceUrl,
    required int totalBytes,
    required int threadCount,
    required bool supportsRanges,
    required Response<dynamic> response,
  }) async {
    final validator = _resumeValidator(response);
    final hasStaging = await _hasDownloadStaging(savePath);
    final metadataFile = File('$savePath.resume.json');

    if (!supportsRanges || totalBytes <= 0 || validator == null) {
      if (hasStaging) {
        await _cleanupDownloadFiles(savePath);
      } else {
        await _deleteResumeMetadata(savePath);
      }
      return null;
    }

    _ResumeMetadata? previous;
    if (await metadataFile.exists()) {
      try {
        previous = _ResumeMetadata.tryParse(await metadataFile.readAsString());
      } on FileSystemException {
        previous = null;
      }
    }

    final current = _ResumeMetadata(
      sourceUrl: sourceUrl,
      totalBytes: totalBytes,
      threadCount: threadCount,
      validator: validator,
    );
    final compatible =
        previous != null &&
        previous.sourceUrl == current.sourceUrl &&
        previous.totalBytes == current.totalBytes &&
        previous.threadCount == current.threadCount &&
        previous.validator == current.validator;

    if (hasStaging && !compatible) {
      await _cleanupDownloadFiles(savePath);
    } else {
      // A stale merge target is never resumable. Part/download files are the
      // only authoritative staging artifacts.
      final merging = File('$savePath.merging');
      if (await merging.exists()) await merging.delete();
    }

    await _writeResumeMetadata(metadataFile, current);
    return validator;
  }

  Future<void> _writeResumeMetadata(
    File metadataFile,
    _ResumeMetadata metadata,
  ) async {
    final temp = File('${metadataFile.path}.tmp');
    await temp.writeAsString(jsonEncode(metadata.toJson()), flush: true);
    if (await metadataFile.exists()) await metadataFile.delete();
    await temp.rename(metadataFile.path);
  }

  Future<void> _deleteResumeMetadata(String targetPath) async {
    for (final path in <String>[
      '$targetPath.resume.json',
      '$targetPath.resume.json.tmp',
    ]) {
      final file = File(path);
      if (!await file.exists()) continue;
      try {
        await file.delete();
      } on FileSystemException {
        // Best effort for normal failure cleanup. Strict discard handles the
        // same files without swallowing errors.
      }
    }
  }

  Future<bool> _hasDownloadStaging(String targetPath) async {
    final directory = File(targetPath).parent;
    if (!await directory.exists()) return false;
    final baseName = File(targetPath).uri.pathSegments.last;
    final partPattern = RegExp(
      '^${RegExp.escape(baseName)}\\.part\\d+\$',
    );
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name == '$baseName.download' ||
          name == '$baseName.merging' ||
          partPattern.hasMatch(name)) {
        return true;
      }
    }
    return false;
  }

  String? _resumeValidator(Response<dynamic> response) {
    final etag = response.headers.value('etag')?.trim();
    if (etag != null && etag.isNotEmpty && !etag.startsWith('W/')) {
      return etag;
    }
    final lastModified = response.headers.value('last-modified')?.trim();
    if (lastModified != null && lastModified.isNotEmpty) return lastModified;
    return null;
  }

  Map<String, String>? _sanitizeRequestHeaders(Map<String, String>? headers) {
    if (headers == null || headers.isEmpty) return null;
    const forbidden = <String>{
      'connection',
      'content-length',
      'host',
      'if-range',
      'proxy-authorization',
      'range',
      'te',
      'trailer',
      'transfer-encoding',
      'upgrade',
    };
    final result = <String, String>{};
    for (final entry in headers.entries) {
      final name = entry.key.trim();
      final value = entry.value.trim();
      if (name.isEmpty || value.isEmpty) continue;
      if (name.contains('\r') ||
          name.contains('\n') ||
          value.contains('\r') ||
          value.contains('\n')) {
        continue;
      }
      if (forbidden.contains(name.toLowerCase())) continue;
      result[name] = value;
    }
    return result.isEmpty ? null : Map<String, String>.unmodifiable(result);
  }

  Map<String, String>? _headersForDestination(
    Uri from,
    Uri to,
    Map<String, String>? headers,
  ) {
    final sanitized = _sanitizeRequestHeaders(headers);
    if (sanitized == null || _sameOrigin(from, to)) return sanitized;

    final result = <String, String>{};
    for (final entry in sanitized.entries) {
      final lower = entry.key.toLowerCase();
      final isCredential =
          lower == 'authorization' ||
          lower == 'cookie' ||
          lower == 'proxy-authorization' ||
          lower == 'x-api-key' ||
          lower == 'x-auth-token' ||
          lower == 'x-authorization';
      if (!isCredential) result[entry.key] = entry.value;
    }
    return result.isEmpty ? null : Map<String, String>.unmodifiable(result);
  }

  bool _sameOrigin(Uri first, Uri second) {
    return first.scheme.toLowerCase() == second.scheme.toLowerCase() &&
        first.host.toLowerCase() == second.host.toLowerCase() &&
        first.port == second.port;
  }

  int? _totalBytesFromContentRange(String? contentRange) {
    if (contentRange == null || contentRange.isEmpty) return null;
    final match = RegExp(r'^bytes\s+\d+-\d+/(\d+)$', caseSensitive: false)
        .firstMatch(contentRange.trim());
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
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
