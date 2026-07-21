// ignore_for_file: prefer_const_constructors

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/backend_api.dart';

// ─────────────────────────────────────────────────
// MockHttpClientAdapter: intercepts Dio HTTP calls
// ─────────────────────────────────────────────────
class _MockAdapter implements HttpClientAdapter {
  _MockAdapter(this._handlers);
  final Map<String, ResponseBody Function()> _handlers;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<dynamic>? cancelFuture,
  ) async {
    final key = '${options.method} ${options.uri.path}';
    final handler = _handlers[key];
    if (handler != null) return handler();
    return ResponseBody.fromString('Not Found', 404);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {'content-type': ['application/json; charset=utf-8']},
  );
}

BackendApiService _makeService(Map<String, ResponseBody Function()> handlers) {
  final dio = Dio()..httpClientAdapter = _MockAdapter(handlers);
  return BackendApiService(
    baseUrl: 'https://mock.api',
    dio: dio,
    pollInterval: const Duration(milliseconds: 1), // fast polling in tests
  );
}

void main() {
  group('BackendApiService', () {
    // ──────────────────────────────────────
    // extract()
    // ──────────────────────────────────────
    group('extract()', () {
      test('returns complete result on 200 sync response', () async {
        final service = _makeService({
          'POST /api/v1/extract': () => _json(200, {
                'title': 'Bài hát Việt Nam',
                'thumbnail': 'https://img.example.com/thumb.jpg',
                'formats': [
                  {
                    'quality': '1080p',
                    'ext': 'mp4',
                    'url': 'https://cdn.example.com/video.mp4',
                    'size': 104857600,
                    'isHLS': false,
                  },
                  {
                    'quality': '720p',
                    'ext': 'mp4',
                    'url': 'https://cdn.example.com/video_720.mp4',
                  },
                ],
              }),
        });

        final result = await service.extract('https://example.com/v');

        expect(result.isComplete, isTrue);
        expect(result.isFailed, isFalse);
        expect(result.title, 'Bài hát Việt Nam');
        expect(result.thumbnail, 'https://img.example.com/thumb.jpg');
        expect(result.formats, hasLength(2));
        expect(result.formats![0].quality, '1080p');
        expect(result.formats![0].size, 104857600);
        expect(result.formats![1].quality, '720p');
        expect(result.formats![1].size, isNull); // optional field
      });

      test('returns jobId on 202 async response', () async {
        final service = _makeService({
          'POST /api/v1/extract': () => _json(202, {'jobId': 'job_xyz789'}),
        });

        final result = await service.extract('https://example.com/v');

        expect(result.isComplete, isFalse);
        expect(result.jobId, 'job_xyz789');
        expect(result.isFailed, isFalse);
      });

      test('returns error on 404 response', () async {
        // No handler → adapter returns 404
        final service = _makeService({});

        final result = await service.extract('https://example.com/v');

        expect(result.isComplete, isFalse);
        // After retries exhausted, should have an error or empty
        expect(result.isFailed || result.jobId == null, isTrue);
      });

      test('handles HLS format with replayHeaders', () async {
        final service = _makeService({
          'POST /api/v1/extract': () => _json(200, {
                'title': 'HLS Stream',
                'formats': [
                  {
                    'quality': '720p',
                    'ext': 'm3u8',
                    'url': 'https://cdn.example.com/stream.m3u8',
                    'isHLS': true,
                    'replayHeaders': {'Referer': 'https://example.com'},
                  }
                ],
              }),
        });

        final result = await service.extract('https://example.com/v');

        expect(result.isComplete, isTrue);
        final format = result.formats!.first;
        expect(format.isHLS, isTrue);
        expect(format.replayHeaders, {'Referer': 'https://example.com'});
      });
    });

    // ──────────────────────────────────────
    // pollResult()
    // ──────────────────────────────────────
    group('pollResult()', () {
      test('returns complete result when job status is "completed"', () async {
        final service = _makeService({
          'GET /api/v1/result/job_abc': () => _json(200, {
                'status': 'completed',
                'title': 'My Video',
                'formats': [
                  {'quality': '4K', 'ext': 'mp4', 'url': 'https://cdn.example.com/4k.mp4'},
                ],
              }),
        });

        final result = await service.pollResult('job_abc');

        expect(result.isComplete, isTrue);
        expect(result.title, 'My Video');
        expect(result.formats!.first.quality, '4K');
      });

      test('returns error result when job status is "failed"', () async {
        final service = _makeService({
          'GET /api/v1/result/job_fail': () => _json(200, {
                'status': 'failed',
                'error': 'Unsupported site',
              }),
        });

        final result = await service.pollResult('job_fail');

        expect(result.isComplete, isFalse);
        expect(result.isFailed, isTrue);
        expect(result.error, 'Unsupported site');
      });

      test('times out after max poll attempts when always returning "waiting"', () async {
        // Always returns "waiting" → should eventually timeout
        final service = _makeService({
          'GET /api/v1/result/job_wait': () => _json(200, {'status': 'waiting'}),
        });

        final result = await service.pollResult('job_wait');

        // Eventually should give up with a timeout error
        expect(result.isComplete, isFalse);
        expect(result.jobId, 'job_wait');
        expect(result.error, isNotNull);
      });
    });
  });
}
