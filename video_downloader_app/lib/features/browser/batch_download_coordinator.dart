import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

class BatchQueueFailure {
  const BatchQueueFailure(this.item);

  final MediaItem item;
}

class BatchQueueResult {
  const BatchQueueResult({
    required this.accepted,
    required this.failures,
    this.cancelled = false,
  });

  final List<MediaItem> accepted;
  final List<BatchQueueFailure> failures;
  final bool cancelled;

  bool get succeeded => failures.isEmpty && !cancelled;
}

/// Maps scanned media into durable queue tasks one item at a time.
/// A failed insertion does not abort the remaining selection; the sheet owns
/// retry of the returned failures.
class BatchDownloadCoordinator {
  const BatchDownloadCoordinator({
    required this.addTask,
    required this.nextTaskId,
    this.resolveReplayHeaders,
  });

  final Future<void> Function(DownloadTask task) addTask;
  final String Function() nextTaskId;
  final Future<Map<String, String>?> Function(MediaItem item)?
  resolveReplayHeaders;

  Future<BatchQueueResult> queue(List<MediaItem> items) async {
    final accepted = <MediaItem>[];
    final failures = <BatchQueueFailure>[];
    for (final item in items) {
      try {
        final replayHeaders = await resolveReplayHeaders?.call(item);
        final task = DownloadTask(
          id: nextTaskId(),
          url: item.url,
          title: item.fileName,
          httpHeaders: replayHeaders,
          mediaType: _mapType(item.type),
        );
        await addTask(task);
        accepted.add(item);
      } catch (_) {
        failures.add(BatchQueueFailure(item));
      }
    }
    return BatchQueueResult(
      accepted: List.unmodifiable(accepted),
      failures: List.unmodifiable(failures),
    );
  }

  static DownloadMediaType _mapType(MediaType type) => switch (type) {
    MediaType.video => DownloadMediaType.video,
    MediaType.audio => DownloadMediaType.audio,
    MediaType.image => DownloadMediaType.image,
  };
}
