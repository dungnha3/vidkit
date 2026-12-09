import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';

void main() {
  test('stream URL fragments and encoded extensions cannot bypass rejection', () {
    expect(BatchGrabber.parseResults([
      {'url': 'https://example.com/master.m3u8#video', 'type': 'video'},
      {'url': 'https://example.com/master%2Em3u8', 'type': 'video'},
      {'url': 'https://example.com/segment.ts#t=1', 'type': 'audio'},
      {'url': 'https://example.com/segment.m4s#t=1', 'type': 'video'},
    ]), isEmpty);
  });
  test('batch scan rejects non-list results and unsupported streams', () {
    expect(
      () => BatchGrabber.parseResults({'url': 'https://example.com/video.mp4'}),
      throwsA(isA<BatchScanException>()),
    );
    final items = BatchGrabber.parseResults([
      {'url': 'https://cdn.example.com/master.m3u8', 'type': 'video'},
      {'url': 'https://cdn.example.com/segment.ts', 'type': 'video'},
      {'url': 'https://cdn.example.com/photo.jpg', 'type': 'image'},
      {'url': 'https://cdn.example.com/song.mp3', 'type': 'audio'},
      {'url': 'https://cdn.example.com/video.mp4', 'type': 'video'},
    ]);
    expect(items.map((item) => item.type), [
      MediaType.image,
      MediaType.audio,
      MediaType.video,
    ]);
  });

  test('valid empty and fully filtered scans return empty', () {
    expect(BatchGrabber.parseResults(<dynamic>[]), isEmpty);
    expect(
      BatchGrabber.parseResults([
        {'url': 'blob:https://example.com/id', 'type': 'video'},
        {'url': 'http://private.example/video.mp4', 'type': 'video'},
        {'url': 'not a URL', 'type': 'video'},
      ]),
      isEmpty,
    );
  });

  test('fileName uses the already-decoded path segment exactly once', () {
    expect(
      const MediaItem(
        url: 'https://example.com/100%25.mp4',
        type: MediaType.video,
      ).fileName,
      '100%.mp4',
    );
    expect(
      const MediaItem(
        url: 'https://example.com/%2520.mp4',
        type: MediaType.video,
      ).fileName,
      '%20.mp4',
    );
    expect(
      const MediaItem(url: 'https://example.com/', type: MediaType.image).fileName,
      'example.com',
    );
  });
}
