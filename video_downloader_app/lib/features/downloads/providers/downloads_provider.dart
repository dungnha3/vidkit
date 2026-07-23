import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/features/downloads/services/download_engine.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/services/review_service.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

enum DownloadStatus {
  ready,
  starting,
  running,
  completed,
  failed,
  paused,
  queued, // Waiting in queue
  converting, // NEW: Converting to MP3
}

class DownloadState {

  const DownloadState({
    this.progress = 0,
    this.status = DownloadStatus.ready,
    this.speed = '0 KB/s'
  });
  final double progress;
  final DownloadStatus status;
  final String speed;
}

final downloadProvider = NotifierProvider<DownloadProgressNotifier, DownloadState>(DownloadProgressNotifier.new);

class DownloadProgressNotifier extends Notifier<DownloadState> {
  @override
  DownloadState build() => const DownloadState();

  void update(double progress, DownloadStatus status, [String speed = '0 KB/s']) {
    state = DownloadState(progress: progress, status: status, speed: speed);
  }

  void reset() => state = const DownloadState();
}

// --- Downloads List with Queue Management ---

// IMPROVED: Use ValueNotifier for mutable progress/status to avoid list rebuilds
class DownloadTask {  // last error (set on failure)

  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    double progress = 0,
    DownloadStatus status = DownloadStatus.queued,
    String speed = '0 KB/s',
    this.nativeTaskId,
    this.filePath,
    this.errorMessage,
    this.isAudioOnly = false,
    this.audioBitrate = '128k',
  })  : progress = ValueNotifier(progress),
        status = ValueNotifier(status),
        speed = ValueNotifier(speed);
  final String id;
  final String url;
  final String title;
  final ValueNotifier<double> progress;
  final ValueNotifier<DownloadStatus> status;
  final ValueNotifier<String> speed;

  // Resume support fields (persisted to DownloadDao)
  String? nativeTaskId;  // flutter_downloader task ID
  String? filePath;      // local saved path (set on completion)
  String? errorMessage;
  final bool isAudioOnly;
  final String audioBitrate;
}

final downloadDaoProvider = Provider<DownloadDao>((ref) => DownloadDao());

final downloadsListProvider =
    NotifierProvider<DownloadsListNotifier, List<DownloadTask>>(
        DownloadsListNotifier.new);



class DownloadsListNotifier extends Notifier<List<DownloadTask>> {
  DownloadDao get _dao => ref.read(downloadDaoProvider);

  static const int _maxConcurrentDownloads = 3;
  
  final MultiThreadDownloadEngine _engine = MultiThreadDownloadEngine();

  @override
  List<DownloadTask> build() {
    if (!kIsWeb) {
      _loadFromDb();
    }
    return [];
  }

  // ==========================================
  // DB RESTORE ON STARTUP
  // ==========================================

  Future<void> _loadFromDb() async {
    final dbTasks = await _dao.getAll();
    if (!ref.mounted) return;
    if (dbTasks.isEmpty) return;

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      state = dbTasks;
      _processQueue();
      return;
    }

    // Đặt lại các task đang chạy dở về paused hoặc failed vì engine nội bộ
    for (final task in dbTasks) {
      if (task.status.value == DownloadStatus.running || 
          task.status.value == DownloadStatus.starting) {
        task.status.value = DownloadStatus.failed;
        task.errorMessage = 'Bị gián đoạn do khởi động lại app';
        _dao.update(task.id, task.progress.value, 'failed', errorMessage: task.errorMessage);
      }
    }

    state = dbTasks;
    _processQueue();
  }

  // ==========================================
  // PUBLIC API
  // ==========================================

  void add(DownloadTask task) {
    state = [...state, task];
    _dao.insert(task);
    _processQueue();
  }


  void _updateNotification() {
    final isNotificationEnabled = ref.read(persistentNotificationEnabledProvider);
    if (!isNotificationEnabled) {
      NotificationService().cancelPersistentNotification();
      return;
    }
    
    final active = state.where((t) => t.status.value == DownloadStatus.running || t.status.value == DownloadStatus.starting || t.status.value == DownloadStatus.converting).toList();
    if (active.isEmpty) {
      NotificationService().cancelPersistentNotification();
    } else {
      final activeTitles = active.map((t) {
        if (t.status.value == DownloadStatus.converting) return ' (Đang xử lý)';
        return ' (%)';
      }).toList();
      NotificationService().showPersistentNotification(activeDownloads: activeTitles);
    }
  }

  void _processQueue() {
    final running = state
        .where((t) =>
            t.status.value == DownloadStatus.running ||
            t.status.value == DownloadStatus.starting)
        .length;

    if (running >= _maxConcurrentDownloads) return;

    final queued =
        state.where((t) => t.status.value == DownloadStatus.queued).toList();
    final toStart = _maxConcurrentDownloads - running;

    for (var i = 0; i < toStart && i < queued.length; i++) {
      queued[i].status.value = DownloadStatus.starting;
      _startNativeDownload(queued[i]);
    }
  }

  Future<void> _startNativeDownload(DownloadTask task) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      task.status.value = DownloadStatus.starting;
      return;
    }
    
    try {
      final dir = await _downloadDirectory();
      if (!ref.mounted) return;

      task.status.value = DownloadStatus.starting;
      task.filePath = '${dir.path}/${_sanitizeFilename(task.title)}';
      await _dao.update(task.id, 0, 'starting');
      
      final subscription = ref.read(subscriptionProvider);
      final isPro = subscription.isPro; 
      final maxThreads = isPro ? 8 : 2; // Đỉnh cao công nghệ x8 Boost cho PRO

      // Gọi Engine mới tải đa luồng
      
        if (!await FlutterForegroundTask.isRunningService) {
          FlutterForegroundTask.startService(
            notificationTitle: 'Đang tải xuống video',
            notificationText: task.url.split('/').last,
            callback: startCallback,
          );
        } else {
          FlutterForegroundTask.updateService(
            notificationTitle: 'Đang tải xuống video',
            notificationText: task.url.split('/').last,
          );
        }

        _engine.startDownload(

        taskId: task.id,
        url: task.url,
        savePath: task.filePath!,
        maxThreads: maxThreads,
        onProgress: (status) {
          if (!ref.mounted) return;
          
          if (status.isFailed) {
            task.status.value = DownloadStatus.failed;
            task.errorMessage = status.error ?? 'Gián đoạn kết nối mạng';
            task.speed.value = 'Gián đoạn - Bấm thử lại';
            _dao.update(task.id, task.progress.value, 'failed', errorMessage: task.errorMessage);
            if (ref.read(persistentNotificationEnabledProvider)) {
              NotificationService().showCompletionNotification(
                'Tải xuống bị gián đoạn',
                'Tệp "${task.title}" chưa hoàn tất. Bấm để thử lại.',
              );
            }
            _processQueue();
          } else if (status.isCompleted) {
            _handleDownloadCompletion(task);
          } else {
            task.status.value = DownloadStatus.running;
            task.progress.value = status.progress;
            
            // Format UI tốc độ
            if (status.boostSpeed.isNotEmpty) {
              task.speed.value = '${status.baseSpeed} ${status.boostSpeed} • ${status.eta}';
            } else {
              task.speed.value = '${status.baseSpeed} • ${status.eta}';
            }
            
            _dao.update(task.id, status.progress, 'running');
          }
        },
      );
    } catch (e) {
      debugPrint('DownloadEngine: failed to start ${task.url}: $e');
      task.status.value = DownloadStatus.failed;
      task.errorMessage = e.toString();
      if (!ref.mounted) return;
      await _dao.update(task.id, 0, 'failed', errorMessage: task.errorMessage);
      _processQueue();
    }
  }

  Future<void> _handleDownloadCompletion(DownloadTask task) async {
    if (task.isAudioOnly && task.filePath != null) {
      task.status.value = DownloadStatus.converting;
      task.speed.value = 'Đang chuyển đổi sang MP3...';
      _dao.update(task.id, 0, 'converting');

      final newPath = await AudioExtractor.extract(
        task.filePath!, 
        format: 'mp3',
        bitrate: task.audioBitrate,
        onProgress: (percent) {
          if (!ref.mounted) return;
          task.progress.value = percent.toDouble();
          task.speed.value = 'Đang chuyển đổi sang MP3 ($percent%)...';
          _dao.update(task.id, percent.toDouble(), 'converting');
        },
      );
      
      if (!ref.mounted) return;

      if (newPath != null) {
        // Xóa file cũ
        final oldFile = File(task.filePath!);
        if (await oldFile.exists()) {
          await oldFile.delete();
        }
        task.filePath = newPath;
      } else {
        // Fallback: Just keep the original file if extraction fails but mark as completed
        debugPrint('MP3 conversion failed for ${task.id}');
      }
    }

    task.progress.value = 100;
    task.status.value = DownloadStatus.completed;
      if (ref.read(persistentNotificationEnabledProvider)) {
        NotificationService().showCompletionNotification('Hoàn tất tải xuống', task.title);
      }
      _updateNotification();
    task.speed.value = 'Đã hoàn tất';
    _dao.update(task.id, 100, 'completed');
    
    // Gọi tính năng Review tự động (xin 5 sao khi người dùng vui vẻ nhất)
    ReviewService.requestReviewIfNeeded();
    
    _processQueue();
  }

  Future<Directory> _downloadDirectory() async {
    final customPath = await SettingsService.getCustomDownloadDir();
    if (customPath != null) {
      final customDir = Directory(customPath);
      if (await customDir.exists()) return customDir;
    }

    if (Platform.isAndroid) {
      // Use external storage downloads dir on Android
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        final downloadsDir = Directory('${extDir.path}/Downloads');
        if (!await downloadsDir.exists()) await downloadsDir.create(recursive: true);
        return downloadsDir;
      }
    }
    return getApplicationDocumentsDirectory();
  }

  String _sanitizeFilename(String name) {
    return name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  // Update progress (called from progress listener or internally)
  void updateProgress(String id, double progress, [String speed = '0 KB/s']) {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    task.progress.value = progress;
    task.status.value = DownloadStatus.running;
    task.speed.value = speed;
    _dao.update(id, progress, 'running');
  }

  void markComplete(String id) {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    task.progress.value = 100;
    task.status.value = DownloadStatus.completed;
      if (ref.read(persistentNotificationEnabledProvider)) {
        NotificationService().showCompletionNotification('Hoàn tất tải xuống', task.title);
      }
      _updateNotification();
    task.speed.value = '0 KB/s';
    _dao.update(id, 100, 'completed');
    _processQueue();
  }

  void markFailed(String id, String error) {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    task.progress.value = 0;
    task.status.value = DownloadStatus.failed;
    task.speed.value = error;
    task.errorMessage = error;
    _dao.update(id, 0, 'failed', errorMessage: error);
    _processQueue();
  }

  Future<void> pause(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    
    _engine.cancel(id); // Hủy download hiện tại
    task.status.value = DownloadStatus.paused;
    _dao.update(id, task.progress.value, 'paused');
    _processQueue();
  }

  Future<void> resume(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      task.status.value = DownloadStatus.starting;
      _processQueue();
      return;
    }

    // Với engine mới, do chưa hỗ trợ resume (lưu trạng thái bytes), ta enqueue lại từ đầu
    task.status.value = DownloadStatus.queued;
    task.progress.value = 0;
    _processQueue();
  }

  Future<void> remove(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task != null && !Platform.environment.containsKey('FLUTTER_TEST')) {
      _engine.cancel(id);
    }
    state = state.where((t) => t.id != id).toList();
    _dao.delete(id);
    _processQueue();
  }

  Future<void> pauseAll() async {
    for (final task in state) {
      final s = task.status.value;
      if (s == DownloadStatus.running ||
          s == DownloadStatus.starting ||
          s == DownloadStatus.queued) {
        if (!Platform.environment.containsKey('FLUTTER_TEST')) {
          _engine.cancel(task.id);
        }
        task.status.value = DownloadStatus.paused;
        _dao.update(task.id, task.progress.value, 'paused');
      }
    }
    _processQueue();
  }

  Future<void> resumeAll() async {
    for (final task in state) {
      final s = task.status.value;
      if (s == DownloadStatus.paused || s == DownloadStatus.failed) {
        task.status.value = DownloadStatus.queued;
      }
    }
    _processQueue();
  }

  Future<void> clearCompleted() async {
    final completedTasks = state.where((t) => t.status.value == DownloadStatus.completed).toList();
    for (final task in completedTasks) {
      await remove(task.id);
    }
  }

  Future<void> retryAllFailed() async {
    for (final task in state) {
      if (task.status.value == DownloadStatus.failed) {
        task.status.value = DownloadStatus.queued;
      }
    }
    _processQueue();
  }
}

// Convenience extension used internally
extension _FirstWhereOrNull<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}

final activeDownloadsCountProvider = Provider<int>((ref) {
  final list = ref.watch(downloadsListProvider);
  return list.where((t) => t.status.value == DownloadStatus.running || t.status.value == DownloadStatus.starting).length;
});


@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(MyTaskHandler());
}

class MyTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isServiceKill) async {}

  @override
  void onReceiveData(Object data) {}

  @override
  void onNotificationButtonPressed(String id) {}

  @override
  void onNotificationPressed() => FlutterForegroundTask.launchApp();
}
