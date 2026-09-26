import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';

void main() {
  test('one-video Pro access survives download task persistence', () {
    final task = DownloadTask(
      id: 'task-1',
      url: 'https://example.com/video.mp4',
      title: 'Video',
      progress: 25,
      status: DownloadStatus.paused,
      httpHeaders: const {'Referer': 'https://example.com/'},
      isAudioOnly: true,
      audioBitrate: '320k',
      hasOneVideoProAccess: true,
    );

    final record = DownloadTaskRecordCodec.toRecord(task, createdAt: 123);
    final restored = DownloadTaskRecordCodec.fromRecord(record);

    expect(record['one_video_pro_access'], 1);
    expect(restored.hasOneVideoProAccess, isTrue);
    expect(restored.httpHeaders, const {'Referer': 'https://example.com/'});
    expect(restored.isAudioOnly, isTrue);
    expect(restored.audioBitrate, '320k');
    expect(restored.id, 'task-1');
    expect(restored.status.value, DownloadStatus.paused);
  });
}
