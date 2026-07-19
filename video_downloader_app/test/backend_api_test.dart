import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:video_downloader_app/services/backend_api.dart';

/// A mock adapter that overrides Dio's HTTP client.
class _MockAdapter implements HttpClientAdapter {
  final Map<String, ResponseBody Function()> handlers;

  _MockAdapter(this.handlers);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<dynamic>? cancelFuture) async {
    // Dio PUTS the full resolved URL in options.path when we pass a full URL
    final uri = options.uri;
    final key = '${options.method} ${uri.path}';  // e.g. 'POST /api/v1/extract'
    final handler = handlers[key];
    if (handler != null) return handler();

    // Fallback: try full URI
    final fullKey = '${options.method} ${uri.toString()}';
    final fullHandler = handlers[fullKey];
    if (fullHandler != null) return fullHandler();

    return ResponseBody.fromString('Not Found', 404);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int status, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      'content-type': ['application/json; charset=utf-8'],
    },
  );
}

void main() {
  group('BackendApiService', () {
    test('extract returns formats on 200 sync response', () async {
      final adapter = _MockAdapter({
        'POST /api/v1/extract': () => _jsonResponse(200, {
              'title': 'Test Video',
              'formats': [
                {
                  'quality': '720p',
                  'ext': 'mp4',
                  'url': 'https://cdn.example.com/v.mp4',
                  'size': 1000000,
                  'isHLS': false,
                }
              ],
            }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BackendApiService(baseUrl: 'https://mock.api', dio: dio);

      final result = await service.extract('https://example.com/video');

      expect(result.isComplete, isTrue);
      expect(result.title, 'Test Video');
      expect(result.formats, hasLength(1));
      expect(result.formats![0].quality, '720p');
      expect(result.formats![0].ext, 'mp4');
    });

    test('extract returns jobId on 202 async response', () async {
      final adapter = _MockAdapter({
        'POST /api/v1/extract': () => _jsonResponse(202, {
              'jobId': 'job_abc123',
            }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BackendApiService(baseUrl: 'https://mock.api', dio: dio);

      final result = await service.extract('https://example.com/video');

      expect(result.isComplete, isFalse);
      expect(result.jobId, 'job_abc123');
    });

    test('pollResult returns completed formats', () async {
      final adapter = _MockAdapter({
        'GET /api/v1/result/job_abc': () => _jsonResponse(200, {
              'status': 'completed',
              'title': 'Completed Video',
              'formats': [
                {
                  'quality': '1080p',
                  'ext': 'mp4',
                  'url': 'https://cdn.example.com/final.mp4',
                  'size': 5000000,
                  'isHLS': false,
                }
              ],
            }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BackendApiService(baseUrl: 'https://mock.api', dio: dio);

      final result = await service.pollResult('job_abc');

      expect(result.isComplete, isTrue);
      expect(result.title, 'Completed Video');
      expect(result.formats![0].quality, '1080p');
    });

    test('pollResult returns jobId when still pending', () async {
      final adapter = _MockAdapter({
        'GET /api/v1/result/job_abc': () => _jsonResponse(200, {
              'status': 'waiting',
            }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BackendApiService(
        baseUrl: 'https://mock.api',
        dio: dio,
        pollInterval: const Duration(milliseconds: 1),
      );

      final result = await service.pollResult('job_abc');

      expect(result.isComplete, isFalse);
      expect(result.jobId, 'job_abc');
    });

    test('pollResult returns empty on failed job', () async {
      final adapter = _MockAdapter({
        'GET /api/v1/result/job_abc': () => _jsonResponse(200, {
              'status': 'failed',
              'code': 'NO_MEDIA_FOUND',
            }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BackendApiService(baseUrl: 'https://mock.api', dio: dio);

      final result = await service.pollResult('job_abc');

      expect(result.isComplete, isFalse);
      expect(result.jobId, isNull);
    });

    test('extract returns empty on network error', () async {
      final adapter = _MockAdapter({}); // no handler → 404
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BackendApiService(baseUrl: 'https://mock.api', dio: dio);

      final result = await service.extract('https://example.com/video');

      expect(result.isComplete, isFalse);
      expect(result.jobId, isNull);
    });
  });
}
