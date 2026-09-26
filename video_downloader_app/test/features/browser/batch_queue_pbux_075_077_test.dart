import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/batch_download_coordinator.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/services/download_dao.dart';

void main() {
  const items = [
    MediaItem(url: 'https://example.com/video.mp4', type: MediaType.video),
    MediaItem(url: 'https://example.com/song.mp3', type: MediaType.audio),
    MediaItem(url: 'https://example.com/photo.jpg', type: MediaType.image),
  ];

  test(
    'coordinator maps media types and continues after an insertion failure',
    () async {
      final tasks = <DownloadTask>[];
      final ids = <String>['id-1', 'id-2', 'id-3'];
      final result = await BatchDownloadCoordinator(
        nextTaskId: () => ids.removeAt(0),
        addTask: (task) async {
          if (task.mediaType == DownloadMediaType.audio) {
            throw StateError('injected');
          }
          tasks.add(task);
        },
      ).queue(items);

      expect(tasks.map((task) => task.mediaType), [
        DownloadMediaType.video,
        DownloadMediaType.image,
      ]);
      expect(result.accepted.map((item) => item.url), [
        items[0].url,
        items[2].url,
      ]);
      expect(result.failures.single.item.url, items[1].url);
    },
  );

  test(
    'coordinator preserves order and only consumes one id per item',
    () async {
      final seen = <DownloadTask>[];
      var next = 0;
      final result = await BatchDownloadCoordinator(
        nextTaskId: () => 'task-${next++}',
        addTask: (task) async => seen.add(task),
      ).queue(items);

      expect(result.failures, isEmpty);
      expect(seen.map((task) => task.id), ['task-0', 'task-1', 'task-2']);
      expect(seen.map((task) => task.title), [
        'video.mp4',
        'song.mp3',
        'photo.jpg',
      ]);
    },
  );

  test('task media type remains authoritative through codec', () {
    for (final type in DownloadMediaType.values) {
      final task = DownloadTask(
        id: type.name,
        url:
            'https://example.com/file.${type == DownloadMediaType.image ? 'jpg' : 'mp4'}',
        title: 'file',
        mediaType: type,
      );
      expect(
        DownloadTaskRecordCodec.fromRecord(
          DownloadTaskRecordCodec.toRecord(task, createdAt: 1),
        ).mediaType,
        type,
      );
    }
  });
}
