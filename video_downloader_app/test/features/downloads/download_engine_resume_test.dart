import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/services/download_engine.dart';

void _writeTestResumeMetadata(
  String savePath, {
  required String sourceUrl,
  required int totalBytes,
  required int threadCount,
  required String validator,
}) {
  File('$savePath.resume.json').writeAsStringSync(
    jsonEncode({
      'version': 1,
      'sourceUrl': sourceUrl,
      'totalBytes': totalBytes,
      'threadCount': threadCount,
      'validator': validator,
    }),
  );
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions options,
    Future<void>? cancelFuture,
  )
  handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

Dio _dioWith(HttpClientAdapter adapter) => Dio()..httpClientAdapter = adapter;

Response<dynamic> _metadata({
  required String url,
  required int totalBytes,
  required bool acceptsRanges,
}) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: url),
    statusCode: 200,
    headers: Headers.fromMap({
      Headers.contentLengthHeader: ['$totalBytes'],
      if (acceptsRanges) 'accept-ranges': ['bytes'],
      if (acceptsRanges) 'etag': ['"test-validator"'],
    }),
  );
}

Future<void> _waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      fail('Condition was not met before timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  test('single-thread resume appends only the missing byte range', () async {
    final root = await Directory.systemTemp.createTemp('engine-resume-single-');
    addTearDown(() => root.delete(recursive: true));
    final savePath = '${root.path}${Platform.pathSeparator}clip.mp4';
    await File('$savePath.download').writeAsBytes([0, 1, 2]);
    _writeTestResumeMetadata(
      savePath,
      sourceUrl: 'https://example.com/clip.mp4',
      totalBytes: 6,
      threadCount: 1,
      validator: '"test-validator"',
    );
    final adapter = _RecordingAdapter((options, _) async {
      return ResponseBody.fromBytes(
        [3, 4, 5],
        206,
        headers: {
          Headers.contentLengthHeader: ['3'],
          'content-range': ['bytes 3-5/6'],
        },
      );
    });
    final engine = MultiThreadDownloadEngine(
      dio: _dioWith(adapter),
      createDio: () => _dioWith(adapter),
      resolveDownloadUrl: (uri, _, _) async => (
        uri,
        _metadata(url: uri.toString(), totalBytes: 6, acceptsRanges: true),
      ),
      freeBytesForPath: (_) async => 1024 * 1024 * 1024,
    );

    await engine.startDownload(
      taskId: 'single',
      url: 'https://example.com/clip.mp4',
      savePath: savePath,
      maxThreads: 1,
      onProgress: (_) {},
    );

    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.headers['Range'], 'bytes=3-5');
    expect(await File(savePath).readAsBytes(), [0, 1, 2, 3, 4, 5]);
  });

  test(
    'multi-thread resume requests only missing bytes in each part',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'engine-resume-parts-',
      );
      addTearDown(() => root.delete(recursive: true));
      final savePath = '${root.path}${Platform.pathSeparator}clip.mp4';
      await File('$savePath.part0').writeAsBytes([0, 1]);
      await File('$savePath.part1').writeAsBytes([3]);
      _writeTestResumeMetadata(
        savePath,
        sourceUrl: 'https://example.com/clip.mp4',
        totalBytes: 6,
        threadCount: 2,
        validator: '"test-validator"',
      );
      final adapter = _RecordingAdapter((options, _) async {
        final range = options.headers['Range']! as String;
        final match = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range)!;
        final start = int.parse(match.group(1)!);
        final end = int.parse(match.group(2)!);
        return ResponseBody.fromBytes(
          [for (var byte = start; byte <= end; byte++) byte],
          206,
          headers: {
            Headers.contentLengthHeader: ['${end - start + 1}'],
            'content-range': ['bytes $start-$end/6'],
          },
        );
      });
      final engine = MultiThreadDownloadEngine(
        dio: _dioWith(adapter),
        createDio: () => _dioWith(adapter),
        resolveDownloadUrl: (uri, _, _) async => (
          uri,
          _metadata(url: uri.toString(), totalBytes: 6, acceptsRanges: true),
        ),
        freeBytesForPath: (_) async => 1024 * 1024 * 1024,
      );

      await engine.startDownload(
        taskId: 'multi',
        url: 'https://example.com/clip.mp4',
        savePath: savePath,
        maxThreads: 2,
        onProgress: (_) {},
      );

      expect(
        adapter.requests.map((request) => request.headers['Range']).toSet(),
        {'bytes=2-2', 'bytes=4-5'},
      );
      expect(await File(savePath).readAsBytes(), [0, 1, 2, 3, 4, 5]);
    },
  );

  test('single-thread resume safely restarts when Range is ignored', () async {
    final root = await Directory.systemTemp.createTemp(
      'engine-range-fallback-',
    );
    addTearDown(() => root.delete(recursive: true));
    final savePath = '${root.path}${Platform.pathSeparator}clip.mp4';
    await File('$savePath.download').writeAsBytes([0, 1, 2]);
    _writeTestResumeMetadata(
      savePath,
      sourceUrl: 'https://example.com/clip.mp4',
      totalBytes: 6,
      threadCount: 1,
      validator: '"test-validator"',
    );
    var requestCount = 0;
    final adapter = _RecordingAdapter((options, _) async {
      requestCount++;
      if (requestCount == 1) {
        return ResponseBody.fromBytes(
          [0, 1, 2, 3, 4, 5],
          200,
          headers: {
            Headers.contentLengthHeader: ['6'],
          },
        );
      }
      return ResponseBody.fromBytes(
        [0, 1, 2, 3, 4, 5],
        200,
        headers: {
          Headers.contentLengthHeader: ['6'],
        },
      );
    });
    final engine = MultiThreadDownloadEngine(
      dio: _dioWith(adapter),
      resolveDownloadUrl: (uri, _, _) async => (
        uri,
        _metadata(url: uri.toString(), totalBytes: 6, acceptsRanges: true),
      ),
      freeBytesForPath: (_) async => 1024 * 1024 * 1024,
    );

    await engine.startDownload(
      taskId: 'fallback',
      url: 'https://example.com/clip.mp4',
      savePath: savePath,
      maxThreads: 1,
      onProgress: (_) {},
    );

    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.first.headers['Range'], 'bytes=3-5');
    expect(adapter.requests.last.headers['Range'], isNull);
    expect(await File(savePath).readAsBytes(), [0, 1, 2, 3, 4, 5]);
  });

  test('cancel preserves received bytes for a later resume', () async {
    final root = await Directory.systemTemp.createTemp('engine-cancel-');
    addTearDown(() => root.delete(recursive: true));
    final savePath = '${root.path}${Platform.pathSeparator}clip.mp4';
    final adapter = _RecordingAdapter((options, cancelFuture) async {
      final controller = StreamController<Uint8List>();
      controller.onListen = () {
        controller.add(Uint8List.fromList([0, 1]));
        cancelFuture?.whenComplete(controller.close);
      };
      return ResponseBody(
        controller.stream,
        200,
        headers: {
          Headers.contentLengthHeader: ['6'],
        },
      );
    });
    final engine = MultiThreadDownloadEngine(
      dio: _dioWith(adapter),
      createDio: () => _dioWith(adapter),
      resolveDownloadUrl: (uri, _, _) async => (
        uri,
        _metadata(url: uri.toString(), totalBytes: 6, acceptsRanges: false),
      ),
      freeBytesForPath: (_) async => 1024 * 1024 * 1024,
    );

    final download = engine.startDownload(
      taskId: 'cancel',
      url: 'https://example.com/clip.mp4',
      savePath: savePath,
      maxThreads: 1,
      onProgress: (_) {},
    );
    await _waitFor(() {
      final partial = File('$savePath.download');
      return partial.existsSync() && partial.lengthSync() == 2;
    });
    engine.cancel('cancel');
    await download;

    expect(await File('$savePath.download').readAsBytes(), [0, 1]);
    expect(File(savePath).existsSync(), isFalse);
  });
  test('startDownload prevents duplicate taskId ownership', () async {
    final root = await Directory.systemTemp.createTemp('engine-dup-');
    addTearDown(() => root.delete(recursive: true));
    final savePath = "${root.path}${Platform.pathSeparator}clip.mp4";

    final completer = Completer<void>();
    final adapter = _RecordingAdapter((options, cancelFuture) async {
      await completer.future;
      return ResponseBody.fromBytes(
        [0, 1, 2],
        200,
        headers: {
          Headers.contentLengthHeader: ['3'],
        },
      );
    });

    final engine = MultiThreadDownloadEngine(
      dio: _dioWith(adapter),
      createDio: () => _dioWith(adapter),
      resolveDownloadUrl: (uri, _, _) async => (
        uri,
        _metadata(url: uri.toString(), totalBytes: 3, acceptsRanges: false),
      ),
      freeBytesForPath: (_) async => 1024 * 1024 * 1024,
    );

    final firstDownload = engine.startDownload(
      taskId: 'dup-test',
      url: 'https://example.com/clip.mp4',
      savePath: savePath,
      maxThreads: 1,
      onProgress: (_) {},
    );

    await expectLater(
      () => engine.startDownload(
        taskId: 'dup-test',
        url: 'https://example.com/clip.mp4',
        savePath: savePath,
        maxThreads: 1,
        onProgress: (_) {},
      ),
      throwsStateError,
    );

    completer.complete();
    await firstDownload;
    expect(await File(savePath).readAsBytes(), [0, 1, 2]);

    final secondSavePath = "${root.path}${Platform.pathSeparator}clip2.mp4";
    final secondDownload = engine.startDownload(
      taskId: 'dup-test',
      url: 'https://example.com/clip.mp4',
      savePath: secondSavePath,
      maxThreads: 1,
      onProgress: (_) {},
    );
    await secondDownload;
    expect(await File(secondSavePath).readAsBytes(), [0, 1, 2]);
  });
}
