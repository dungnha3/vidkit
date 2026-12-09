import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/services/download_engine.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/review_service.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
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
  publishing,
  deleting,
}

enum DownloadRecoveryPhase {
  none,
  converting,
  readyToPublish,
  publicationPrepared,
  deleting,
}

class DownloadActionResult {
  const DownloadActionResult.success() : succeeded = true, error = null;
  const DownloadActionResult.failure(this.error) : succeeded = false;

  final bool succeeded;
  final Object? error;
}

class DownloadBatchActionResult {
  const DownloadBatchActionResult({
    required this.succeededCount,
    required this.failedCount,
  });

  final int succeededCount;
  final int failedCount;
}

class RetryFailedDownloadsResult {
  const RetryFailedDownloadsResult({
    this.retriedCount = 0,
    this.failedCount = 0,
  });

  final int retriedCount;
  final int failedCount;
}

class ClearCompletedDownloadsResult {
  const ClearCompletedDownloadsResult({
    this.clearedCount = 0,
    this.failedCount = 0,
  });

  final int clearedCount;
  final int failedCount;
}

class DownloadState {
  const DownloadState({
    this.progress = 0,
    this.status = DownloadStatus.ready,
    this.speed = '0 KB/s',
  });
  final double progress;
  final DownloadStatus status;
  final String speed;
}

final downloadProvider =
    NotifierProvider<DownloadProgressNotifier, DownloadState>(
      DownloadProgressNotifier.new,
    );

final downloadLibraryRevisionProvider =
    NotifierProvider<DownloadLibraryRevisionNotifier, int>(
      DownloadLibraryRevisionNotifier.new,
    );

class DownloadLibraryRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void markChanged() => state++;
}

class DownloadProgressNotifier extends Notifier<DownloadState> {
  @override
  DownloadState build() => const DownloadState();

  void update(
    double progress,
    DownloadStatus status, [
    String speed = '0 KB/s',
  ]) {
    state = DownloadState(progress: progress, status: status, speed: speed);
  }

  void reset() => state = const DownloadState();
}

// --- Downloads List with Queue Management ---

// IMPROVED: Use ValueNotifier for mutable progress/status to avoid list rebuilds
class DownloadTask {
  // last error (set on failure)

  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    double progress = 0,
    DownloadStatus status = DownloadStatus.queued,
    String speed = '0 KB/s',
    this.filePath,
    this.errorMessage,
    Map<String, String>? httpHeaders,
    DownloadMediaType? mediaType,
    bool isAudioOnly = false,
    this.audioBitrate = '128k',
    this.hasOneVideoProAccess = false,
    int bytesReceived = 0,
    int totalBytes = 0,
    this.recoveryPhase = DownloadRecoveryPhase.none,
    this.pendingOutputPath,
    this.publicationId,
    this.publicationPath,
  }) : httpHeaders = httpHeaders == null
           ? null
           : Map<String, String>.unmodifiable(httpHeaders),
       mediaType =
           mediaType ??
           (isAudioOnly ? DownloadMediaType.audio : DownloadMediaType.video),
       progress = ValueNotifier(progress),
       status = ValueNotifier(status),
       speed = ValueNotifier(speed),
       bytesReceived = ValueNotifier(bytesReceived),
       totalBytes = ValueNotifier(totalBytes);
  final String id;
  final String url;
  final String title;
  final ValueNotifier<double> progress;
  final ValueNotifier<DownloadStatus> status;
  final ValueNotifier<String> speed;
  final ValueNotifier<int> bytesReceived;
  final ValueNotifier<int> totalBytes;

  // Resume support fields (persisted to DownloadDao)
  String? filePath; // local saved path (set on completion)
  String? errorMessage;
  Map<String, String>? httpHeaders;

  /// Persisted/publication media kind. This is authoritative for newly
  /// discovered batch items and remains non-null for legacy tasks.
  final DownloadMediaType mediaType;

  /// Compatibility view retained for existing audio/video call sites.
  bool get isAudioOnly => mediaType == DownloadMediaType.audio;
  final String audioBitrate;
  final bool hasOneVideoProAccess;
  DownloadRecoveryPhase recoveryPhase;
  String? pendingOutputPath;
  String? publicationId;
  String? publicationPath;
  bool isWaitingForWifi = false;
}

final downloadDaoProvider = Provider<DownloadDao>((ref) => DownloadDao());
final downloadEngineProvider = Provider<MultiThreadDownloadEngine>(
  (ref) => MultiThreadDownloadEngine(),
);

final downloadsListProvider =
    NotifierProvider<DownloadsListNotifier, List<DownloadTask>>(
      DownloadsListNotifier.new,
    );

class DownloadsListNotifier extends Notifier<List<DownloadTask>> {
  DownloadDao get _dao => ref.read(downloadDaoProvider);
  NotificationService get _notifications =>
      ref.read(notificationServiceProvider);
  AppLocalizations get _l10n => lookupAppLocalizations(
    ref.mounted ? ref.read(localeProvider) : const Locale('en'),
  );

  static const int _maxConcurrentDownloads = 3;
  

  MultiThreadDownloadEngine get _engine => ref.read(downloadEngineProvider);
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  AppLifecycleListener? _lifecycleListener;
  bool? _wifiOnlyEnabled;
  bool? _isOnWifi;
  final Map<String, int> _operationGeneration = {};
  final Set<String> _startOperations = {};
  int _connectivityGeneration = 0;
  Future<void>? _restoration;
  Future<void> _foregroundServiceChain = Future<void>.value();
  Future<void> get whenRestored => _restoration ?? Future<void>.value();

  @visibleForTesting
  Future<void> get whenForegroundSynced => _foregroundServiceChain;

  @override
  List<DownloadTask> build() {
    ref.listen<bool>(persistentNotificationEnabledProvider, (previous, next) {
      if (previous != next) _updateNotification();
    });
    ref.listen<Locale>(localeProvider, (previous, next) {
      if (previous != next) _updateNotification();
    });
    ref.listen<AsyncValue<bool>>(wifiOnlyDownloadProvider, (previous, next) {
      next.whenData((enabled) {
        _wifiOnlyEnabled = enabled;
        _applyWifiPolicy();
      });
    }, fireImmediately: true);

    if (!kIsWeb) {
      FlutterForegroundTask.addTaskDataCallback(_handleForegroundTaskData);
    }

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChanged,
    );
    _lifecycleListener = AppLifecycleListener(onResume: _refreshConnectivity);
    ref.onDispose(() {
      if (!kIsWeb) {
        FlutterForegroundTask.removeTaskDataCallback(_handleForegroundTaskData);
      }
      _connectivitySubscription?.cancel();
      _lifecycleListener?.dispose();
    });
    unawaited(_refreshConnectivity());

    if (!kIsWeb) {
      _restoration = _loadFromDb();
    }
    return [];
  }

  void _handleForegroundTaskData(Object data) {
    if (data is Map && data['type'] == 'foreground_timeout') {
      unawaited(pauseAll());
      _enqueueForegroundOp(() async {
        try {
          if (await FlutterForegroundTask.isRunningService) {
            await FlutterForegroundTask.stopService();
          }
        } catch (_) {}
      });
    }
  }

  @visibleForTesting
  Future<void> handleForegroundTaskDataForTesting(Object data) async {
    if (data is Map && data['type'] == 'foreground_timeout') {
      await pauseAll();
      await _foregroundServiceChain;
    }
  }

  bool _hasActiveForegroundWork() {
    return state.any((task) {
      final status = task.status.value;
      return status == DownloadStatus.running ||
          status == DownloadStatus.starting ||
          status == DownloadStatus.converting ||
          status == DownloadStatus.publishing ||
          status == DownloadStatus.deleting ||
          (status == DownloadStatus.queued &&
              (_wifiOnlyEnabled != true || _isOnWifi == true));
    });
  }

  Future<void> _enqueueForegroundOp(Future<void> Function() action) {
    final next = _foregroundServiceChain
        .then((_) => action())
        .catchError((_) {});
    _foregroundServiceChain = next;
    return next;
  }

  Future<void> _ensureForegroundServiceStarted(
    DownloadTask task,
    int generation,
  ) {
    if (kIsWeb) return Future<void>.value();
    return _enqueueForegroundOp(() async {
      if (!ref.mounted || !_ownsStart(task, generation)) return;
      try {
        final isRunning = await FlutterForegroundTask.isRunningService;
        if (!ref.mounted || !_ownsStart(task, generation)) return;
        if (!isRunning) {
          await FlutterForegroundTask.startService(
            notificationTitle: _l10n.downloadsNotificationDownloadingTitle,
            notificationText: task.title,
            callback: startCallback,
          );
        } else {
          await FlutterForegroundTask.updateService(
            notificationTitle: _l10n.downloadsNotificationDownloadingTitle,
            notificationText: task.title,
          );
        }
      } catch (error) {
        debugPrint('Foreground service start/update failed: $error');
      }
    });
  }

  void _syncForegroundServiceStopIfIdle() {
    if (kIsWeb || _hasActiveForegroundWork()) return;
    _enqueueForegroundOp(() async {
      if (!ref.mounted || _hasActiveForegroundWork()) return;
      try {
        final isRunning = await FlutterForegroundTask.isRunningService;
        if (!isRunning || !ref.mounted || _hasActiveForegroundWork()) return;
        await FlutterForegroundTask.stopService();
      } catch (error) {
        debugPrint('Foreground service stop failed: $error');
      }
    });
  }

  // ==========================================
  // DB RESTORE ON STARTUP
  // ==========================================

  Future<void> _loadFromDb() async {
    late final List<DownloadTask> dbTasks;
    try {
      dbTasks = await _dao.getAll();
    } catch (error) {
      debugPrint('Unable to restore downloads: $error');
      return;
    }
    if (!ref.mounted) return;
    await ref
        .read(subscriptionProvider.notifier)
        .reconcileVideoProPassReservation(dbTasks.map((task) => task.id));
    if (!ref.mounted) return;
    state = dbTasks;
    if (dbTasks.isEmpty) return;

    for (final task in dbTasks) {
      if (task.status.value == DownloadStatus.completed &&
          task.totalBytes.value <= 0 &&
          task.filePath != null) {
        try {
          final file = File(task.filePath!);
          if (await file.exists()) {
            task.totalBytes.value = await file.length();
          }
        } catch (_) {}
      }
    }

    final deletedDuringRecovery = <String>{};
    for (final task in dbTasks) {
      if (task.recoveryPhase != DownloadRecoveryPhase.none) {
        final result = await _recoverTaskCommit(task);
        if (!result.succeeded) {
          task.status.value = DownloadStatus.failed;
          task.errorMessage = result.error.toString();
        } else if (task.recoveryPhase == DownloadRecoveryPhase.deleting) {
          deletedDuringRecovery.add(task.id);
        }
      } else if (task.status.value == DownloadStatus.running ||
          task.status.value == DownloadStatus.starting ||
          task.status.value == DownloadStatus.converting) {
        task.status.value = DownloadStatus.queued;
        task.errorMessage = null;
        try {
          await _persistTask(task);
        } catch (error) {
          task.status.value = DownloadStatus.failed;
          task.errorMessage = error.toString();
        }
      }
    }
    if (deletedDuringRecovery.isNotEmpty && ref.mounted) {
      state = state
          .where((task) => !deletedDuringRecovery.contains(task.id))
          .toList();
    }
    _updateNotification();
    _processQueue();
  }

  // ==========================================
  // PUBLIC API
  // ==========================================

  Future<void> _persistTask(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) {
    return _dao.persistTaskLifecycle(task, statusOverride: statusOverride);
  }

  int _generationFor(String id) => _operationGeneration[id] ?? 0;

  int _invalidateGeneration(String id) {
    final next = _generationFor(id) + 1;
    _operationGeneration[id] = next;
    return next;
  }

  bool _ownsStart(DownloadTask task, int generation) {
    return ref.mounted &&
        (task.status.value == DownloadStatus.starting ||
            (task.status.value == DownloadStatus.queued &&
                _startOperations.contains(task.id))) &&
        _generationFor(task.id) == generation &&
        (_wifiOnlyEnabled != true || _isOnWifi == true);
  }

  Future<void> add(DownloadTask task) async {
    // Do not let a user-created task race the asynchronous startup restore.
    // Without this barrier, a late `_loadFromDb()` completion can replace the
    // in-memory list and silently discard tasks added during app startup.
    await whenRestored;
    if (!ref.mounted) return;

    if (state.any((t) => t.id == task.id)) {
      throw StateError('A task with ID "${task.id}" already exists');
    }
    await _dao.insert(task);
    if (!ref.mounted) return;
    if (state.any((t) => t.id == task.id)) {
      return;
    }
    state = [...state, task];
    _processQueue();
  }

  /// Applies a durable library-file mutation to the in-memory task list after
  /// the coordinator has persisted the corresponding DAO and playlist changes.
  void applyFileMutation(String oldPath, String? newPath) {
    var changed = false;
    for (final task in state) {
      if (task.filePath != oldPath) continue;
      task.filePath = newPath;
      task.errorMessage = newPath == null
          ? 'File is no longer available in the library'
          : null;
      changed = true;
    }
    if (changed && ref.mounted) state = [...state];
  }

  void _updateNotification() {
    final isNotificationEnabled = ref.read(
      persistentNotificationEnabledProvider,
    );
    if (!isNotificationEnabled) {
      _ignoreNotificationFailure(_notifications.cancelPersistentNotification());
      return;
    }

    final active = state
        .where(
          (t) =>
              t.status.value == DownloadStatus.running ||
              t.status.value == DownloadStatus.starting ||
              t.status.value == DownloadStatus.converting ||
              t.status.value == DownloadStatus.publishing,
        )
        .toList();
    if (active.isEmpty) {
      _ignoreNotificationFailure(_notifications.cancelPersistentNotification());
    } else {
      final activeTitles = active.map((t) {
        final status = t.status.value;
        if (status == DownloadStatus.converting ||
            status == DownloadStatus.publishing) {
          return _l10n.downloadsNotificationProcessing(t.title);
        }
        final progress = t.progress.value.clamp(0, 100).round();
        return '${t.title} ($progress%)';
      }).toList();
      _ignoreNotificationFailure(
        _notifications.showPersistentNotification(
          activeDownloads: activeTitles,
        ),
      );
    }
    _syncForegroundServiceStopIfIdle();
  }

  void _ignoreNotificationFailure(Future<void> operation) {
    unawaited(operation.catchError((_) {}));
  }

  void _processQueue() {
    if (_wifiOnlyEnabled == null) return;
    if (_wifiOnlyEnabled! && _isOnWifi != true) {
      _markQueuedTasksWaitingForWifi();
      _syncForegroundServiceStopIfIdle();
      return;
    }

    final running = state
        .where(
          (t) =>
              t.status.value == DownloadStatus.running ||
              t.status.value == DownloadStatus.starting,
        )
        .length;

    if (running >= _maxConcurrentDownloads) return;

    final queued = state
        .where((t) => t.status.value == DownloadStatus.queued)
        .toList();
    if (queued.isEmpty) {
      _syncForegroundServiceStopIfIdle();
      return;
    }
    final toStart = _maxConcurrentDownloads - running;

    for (var i = 0; i < toStart && i < queued.length; i++) {
      final task = queued[i];
      if (!_startOperations.add(task.id)) continue;

      // Reserve the concurrency slot synchronously. `starting` means the task
      // owns one of the active slots while permission/destination/native setup
      // is still in progress. This also prevents a second `_processQueue()`
      // call from starting more than the configured concurrency cap.
      task.isWaitingForWifi = false;
      task.speed.value = '0 KB/s';
      task.status.value = DownloadStatus.starting;
      _updateNotification();

      unawaited(
        _startNativeDownload(task).whenComplete(() {
          _startOperations.remove(task.id);
        }),
      );
    }
  }

  void _handleConnectivityChanged(List<ConnectivityResult> results) {
    _connectivityGeneration++;
    _isOnWifi = results.contains(ConnectivityResult.wifi);
    _applyWifiPolicy();
  }

  Future<void> _refreshConnectivity() async {
    final requestGeneration = ++_connectivityGeneration;
    try {
      final results = await _connectivity.checkConnectivity();
      if (requestGeneration != _connectivityGeneration) return;
      _isOnWifi = results.contains(ConnectivityResult.wifi);
      _applyWifiPolicy();
    } catch (error) {
      debugPrint('Unable to check connectivity: $error');
    }
  }

  void _applyWifiPolicy() {
    final wifiOnlyEnabled = _wifiOnlyEnabled;
    if (wifiOnlyEnabled == null) return;

    if (wifiOnlyEnabled && _isOnWifi != true) {
      for (final task in state) {
        final status = task.status.value;
        if (status == DownloadStatus.running ||
            status == DownloadStatus.starting) {
          _engine.cancel(task.id);
          _invalidateGeneration(task.id);
          task.status.value = DownloadStatus.queued;
          _persistBestEffort(task);
        }
      }
      _markQueuedTasksWaitingForWifi();
      _updateNotification();
      return;
    }

    for (final task in state) {
      if (task.status.value == DownloadStatus.queued && task.isWaitingForWifi) {
        task.isWaitingForWifi = false;
        task.speed.value = '0 KB/s';
      }
    }
    _processQueue();
  }

  void _markQueuedTasksWaitingForWifi() {
    for (final task in state) {
      if (task.status.value == DownloadStatus.queued) {
        task.isWaitingForWifi = true;
        task.speed.value = _l10n.downloadsWaitingWifi;
      }
    }
  }

  void _persistBestEffort(DownloadTask task) {
    unawaited(_persistTask(task).catchError((_) {}));
  }

  Future<void> _startNativeDownload(DownloadTask task) async {
    final generation = _generationFor(task.id);
    try {
      if (await downloadFileStore.requiresLegacyWritePermission()) {
        final permission = await Permission.storage.request();
        if (!permission.isGranted) {
          throw FileSystemException(_l10n.downloadsStoragePermissionRequired);
        }
      }
      if (!_ownsStart(task, generation)) return;
      final destination = await downloadFileStore.destinationFor(
        title: task.title,
        sourceUrl: task.url,
        mediaType: task.mediaType,
      );
      if (!_ownsStart(task, generation)) return;
      task.status.value = DownloadStatus.starting;
      task.filePath = destination.path;
      await _persistTask(task);
      if (!_ownsStart(task, generation)) return;

      final subscription = ref.read(subscriptionProvider);
      final maxThreads = FeatureGate.maxDownloadChunks(
        subscription,
        hasOneVideoProAccess: task.hasOneVideoProAccess,
      );

      // Gọi Engine mới tải đa luồng
      await _ensureForegroundServiceStarted(task, generation);

      if (!_ownsStart(task, generation)) {
        _syncForegroundServiceStopIfIdle();
        return;
      }

      unawaited(
        _engine
            .startDownload(
              taskId: task.id,
              url: task.url,
              savePath: task.filePath!,
              maxThreads: maxThreads,
              headers: task.httpHeaders,
              onProgress: (status) {
                if (!ref.mounted || _generationFor(task.id) != generation) {
                  return;
                }

                if (status.isFailed) {
                  task.status.value = DownloadStatus.failed;
                  task.errorMessage =
                      status.error ?? _l10n.downloadsNetworkInterrupted;
                  task.speed.value = _l10n.downloadsInterruptedTapRetry;
                  _persistBestEffort(task);
                  if (ref.read(persistentNotificationEnabledProvider)) {
                    _ignoreNotificationFailure(
                      _notifications.showCompletionNotification(
                        _l10n.downloadsNotificationInterruptedTitle,
                        _l10n.downloadsNotificationInterruptedBody(task.title),
                      ),
                    );
                  }
                  _updateNotification();
                  _processQueue();
                } else if (status.isCompleted) {
                  unawaited(
                    _handleDownloadCompletion(task).catchError((Object error) async {
                      await _failCompletedFile(
                        task,
                        _l10n.downloadsCompletionError('$error'),
                      );
                    }),
                  );
                } else {
                  task.status.value = DownloadStatus.running;
                  task.progress.value = status.progress;
                  task.bytesReceived.value = status.bytesReceived;
                  task.totalBytes.value = status.totalBytes;

                  // Format UI speed
                  final speedPrefix = status.boostSpeed.isNotEmpty
                      ? '${status.baseSpeed} ${status.boostSpeed}'
                      : status.baseSpeed;
                  task.speed.value = status.isMerging
                      ? _l10n.downloadsPublishing
                      : status.eta.isNotEmpty
                      ? '$speedPrefix • ${status.eta}'
                      : speedPrefix;

                  _persistBestEffort(task);
                  _updateNotification();
                }
              },
            )
            .catchError((Object error) async {
              if (!ref.mounted || _generationFor(task.id) != generation) return;
              await _failCompletedFile(
                task,
                _l10n.downloadsInterruptedError('$error'),
              );
            }),
      );
    } catch (e) {
      debugPrint('DownloadEngine: failed to start task ${task.id}: $e');
      if (!ref.mounted || _generationFor(task.id) != generation) return;
      task.status.value = DownloadStatus.failed;
      task.errorMessage = e.toString();
      try {
        await _persistTask(task);
      } catch (_) {}
      _updateNotification();
      _processQueue();
    }
  }

  Future<void> _handleDownloadCompletion(DownloadTask task) async {
    if (task.filePath == null) {
      await _failCompletedFile(task, _l10n.downloadsFileNotFoundError);
      return;
    }
    if (task.recoveryPhase == DownloadRecoveryPhase.none &&
        task.mediaType == DownloadMediaType.audio &&
        !DownloadFileStore.isAudio(task.filePath!)) {
      final inputPath = task.filePath!;
      final outputPath = AudioExtractor.outputPathFor(inputPath, format: 'mp3');
      task.recoveryPhase = DownloadRecoveryPhase.converting;
      task.pendingOutputPath = outputPath;
      task.status.value = DownloadStatus.converting;
      task.speed.value = _l10n.downloadsConverting;
      _updateNotification();
      try {
        await _persistTask(task);
      } catch (error) {
        await _failCompletedFile(
          task,
          _l10n.downloadsPersistConversionError('$error'),
        );
        return;
      }

      final newPath = await AudioExtractor.extract(
        inputPath,
        format: 'mp3',
        bitrate: task.audioBitrate,
        onProgress: (percent) {
          if (!ref.mounted) return;
          task.progress.value = percent.toDouble();
          task.speed.value = _l10n.downloadsConvertingProgress(percent);
          _persistBestEffort(task);
        },
      );
      if (!ref.mounted) return;
      if (newPath == null) {
        await _failCompletedFile(
          task,
          _l10n.downloadsConversionFailed,
        );
        return;
      }

      task.filePath = newPath;
      task.pendingOutputPath = null;
      task.recoveryPhase = DownloadRecoveryPhase.readyToPublish;
      try {
        await _persistTask(task);
      } catch (error) {
        task.filePath = inputPath;
        task.recoveryPhase = DownloadRecoveryPhase.converting;
        task.pendingOutputPath = outputPath;
        task.status.value = DownloadStatus.failed;
        task.errorMessage = _l10n.downloadsPersistConversionError('$error');
        _persistBestEffort(task);
        _processQueue();
        return;
      }
      task.status.value = DownloadStatus.publishing;
      _updateNotification();
      try {
        final oldFile = File(inputPath);
        if (await oldFile.exists()) await oldFile.delete();
      } catch (_) {
        // The converted output is now durable; an orphan input is harmless
        // and is cleaned by the normal staging cleanup path.
      }
    }

    await _completePublication(task);
  }

  Future<DownloadActionResult> _completePublication(
    DownloadTask task, {
    int collisionAttempts = 0,
  }) async {
    final sourcePath = task.filePath;
    if (sourcePath == null) {
      final error = FileSystemException(_l10n.downloadsFileNotFoundError);
      await _failCompletedFile(task, error.toString());
      return DownloadActionResult.failure(error);
    }

    PreparedDownloadPublication? prepared;
    if (task.recoveryPhase == DownloadRecoveryPhase.none) {
      task.recoveryPhase = DownloadRecoveryPhase.readyToPublish;
      try {
        await _persistTask(task);
      } catch (error) {
        await _failCompletedFile(
          task,
          _l10n.downloadsPersistPublishError('$error'),
        );
        return DownloadActionResult.failure(error);
      }
    }
    if (task.recoveryPhase == DownloadRecoveryPhase.publicationPrepared) {
      if (task.publicationId == null || task.publicationPath == null) {
        final error = StateError('Publication identity is incomplete');
        await _failCompletedFile(task, error.toString());
        return DownloadActionResult.failure(error);
      }
      prepared = PreparedDownloadPublication(
        id: task.publicationId!,
        path: task.publicationPath!,
      );
      try {
        final probe = await downloadFileStore.inspectPublication(prepared);
        if (probe.state == DownloadPublicationState.published) {
          task.filePath = probe.path ?? prepared.path;
          final result = await _persistCompleted(task);
          if (result.succeeded) {
            await _deleteDistinctPrivateSource(sourcePath, task.filePath!);
          }
          return result;
        }
        if (probe.state == DownloadPublicationState.missing) {
          final error = StateError('Prepared publication is missing');
          await _failCompletedFile(task, error.toString());
          return DownloadActionResult.failure(error);
        }
      } catch (error) {
        await _failCompletedFile(
          task,
          _l10n.downloadsVerifyFileError('$error'),
        );
        return DownloadActionResult.failure(error);
      }
    } else if (task.recoveryPhase == DownloadRecoveryPhase.readyToPublish) {
      try {
        prepared = await downloadFileStore.preparePublication(
          File(sourcePath),
          mediaType: task.mediaType,
        );
        task.publicationId = prepared.id;
        task.publicationPath = prepared.path;
        task.recoveryPhase = DownloadRecoveryPhase.publicationPrepared;
        await _persistTask(task, statusOverride: DownloadStatus.publishing);
        task.status.value = DownloadStatus.publishing;
        _updateNotification();
      } catch (error) {
        if (prepared != null) {
          try {
            await downloadFileStore.abandonPublication(prepared);
          } catch (_) {}
        }
        task.recoveryPhase = DownloadRecoveryPhase.readyToPublish;
        await _failCompletedFile(
          task,
          _l10n.downloadsPrepareDestinationError('$error'),
        );
        return DownloadActionResult.failure(error);
      }
    } else {
      final error = StateError('Unsupported completion recovery phase');
      await _failCompletedFile(task, error.toString());
      return DownloadActionResult.failure(error);
    }

    try {
      final published = await downloadFileStore.commitPublication(
        File(sourcePath),
        prepared,
        mediaType: task.mediaType,
      );
      task.filePath = published.path;
      return _persistCompleted(task);
    } catch (error) {
      final oldPublication =
          (task.publicationId != null && task.publicationPath != null)
          ? PreparedDownloadPublication(
              id: task.publicationId!,
              path: task.publicationPath!,
            )
          : null;
      if (oldPublication != null) {
        // A platform commit may have made the destination durable before a
        // later bookkeeping/query step failed. Re-inspect the exact identity
        // before abandoning it, otherwise retrying would create a duplicate
        // public file.
        try {
          final probe = await downloadFileStore.inspectPublication(
            oldPublication,
          );
          if (probe.state == DownloadPublicationState.published) {
            task.filePath = probe.path ?? oldPublication.path;
            final result = await _persistCompleted(task);
            if (result.succeeded) {
              await _deleteDistinctPrivateSource(sourcePath, task.filePath!);
            }
            return result;
          }
        } catch (_) {
          // Continue with the safe abandon/failure path below.
        }
        try {
          await downloadFileStore.abandonPublication(oldPublication);
        } catch (_) {}
        task.recoveryPhase = DownloadRecoveryPhase.readyToPublish;
        task.publicationId = null;
        task.publicationPath = null;
      }
      if (error is DownloadPublicationCollision && collisionAttempts < 3) {
        try {
          // The source remains private and complete. Persist the new recovery
          // phase before selecting another candidate so a crash cannot leave
          // a stale, already-colliding publication identity authoritative.
          await _persistTask(task, statusOverride: DownloadStatus.publishing);
        } catch (persistError) {
          await _failCompletedFile(
            task,
            _l10n.downloadsPersistPublishError('$persistError'),
          );
          return DownloadActionResult.failure(persistError);
        }
        return _completePublication(
          task,
          collisionAttempts: collisionAttempts + 1,
        );
      }
      await _failCompletedFile(
        task,
        _l10n.downloadsSaveToDeviceError('$error'),
      );
      return DownloadActionResult.failure(error);
    }
  }

  Future<DownloadActionResult> _persistCompleted(DownloadTask task) async {
    final previousPhase = task.recoveryPhase;
    final previousPendingOutput = task.pendingOutputPath;
    final previousPublicationId = task.publicationId;
    final previousPublicationPath = task.publicationPath;
    final previousHttpHeaders = task.httpHeaders;
    if (task.filePath != null &&
        (task.totalBytes.value <= 0 ||
            task.mediaType == DownloadMediaType.audio)) {
      try {
        final completedFile = File(task.filePath!);
        if (await completedFile.exists()) {
          task.totalBytes.value = await completedFile.length();
        }
      } catch (_) {}
    }
    task.progress.value = 100;
    task.bytesReceived.value = task.totalBytes.value;
    task.recoveryPhase = DownloadRecoveryPhase.none;
    task.pendingOutputPath = null;
    task.publicationId = null;
    task.publicationPath = null;
    // Request replay credentials are only needed while a transfer can still
    // resume. Do not retain cookies/authorization in completed download
    // history after the public file has been committed successfully.
    task.httpHeaders = null;
    task.errorMessage = null;
    try {
      await _persistTask(task, statusOverride: DownloadStatus.completed);
    } catch (error) {
      task.recoveryPhase = previousPhase == DownloadRecoveryPhase.none
          ? DownloadRecoveryPhase.publicationPrepared
          : previousPhase;
      task.pendingOutputPath = previousPendingOutput;
      task.publicationId = previousPublicationId;
      task.publicationPath = previousPublicationPath;
      task.httpHeaders = previousHttpHeaders;
      task.status.value = DownloadStatus.failed;
      task.errorMessage = _l10n.downloadsPersistCompleteError('$error');
      _persistBestEffort(task);
      _processQueue();
      return DownloadActionResult.failure(error);
    }

    task.status.value = DownloadStatus.completed;
    task.speed.value = _l10n.downloadsCompleted;
    if (ref.read(persistentNotificationEnabledProvider)) {
      _ignoreNotificationFailure(
        _notifications.showCompletionNotification(
          _l10n.downloadsNotificationCompletedTitle,
          task.title,
        ),
      );
    }
    _updateNotification();
    if (!ref.mounted) return const DownloadActionResult.success();
    ref.read(downloadLibraryRevisionProvider.notifier).markChanged();
    ReviewService.requestReviewIfNeeded();
    _processQueue();
    return const DownloadActionResult.success();
  }

  Future<void> _deleteDistinctPrivateSource(
    String sourcePath,
    String publishedPath,
  ) async {
    if (sourcePath == publishedPath) return;
    final source = File(sourcePath);
    try {
      if (await source.exists()) await source.delete();
    } catch (_) {
      // Completed state is already durable; cleanup can be retried without
      // re-copying or re-queuing the published file.
    }
  }

  Future<DownloadActionResult> _recoverTaskCommit(DownloadTask task) async {
    switch (task.recoveryPhase) {
      case DownloadRecoveryPhase.converting:
        if (task.filePath == null || !await File(task.filePath!).exists()) {
          final error = StateError('Conversion input is missing');
          await _failCompletedFile(task, error.toString());
          return DownloadActionResult.failure(error);
        }
        task.status.value = DownloadStatus.converting;
        _updateNotification();
        final input = task.filePath!;
        final output =
            task.pendingOutputPath ??
            AudioExtractor.outputPathFor(input, format: 'mp3');
        task.pendingOutputPath = output;
        try {
          await _persistTask(task);
          final result = await AudioExtractor.extract(
            input,
            format: 'mp3',
            bitrate: task.audioBitrate,
          );
          if (result == null) throw StateError('Audio conversion failed');
          task.filePath = result;
          task.pendingOutputPath = null;
          task.recoveryPhase = DownloadRecoveryPhase.readyToPublish;
          await _persistTask(task);
          task.status.value = DownloadStatus.publishing;
          _updateNotification();
          if (await File(input).exists()) await File(input).delete();
        } catch (error) {
          await _failCompletedFile(
            task,
            _l10n.downloadsRecoverConversionError('$error'),
          );
          return DownloadActionResult.failure(error);
        }
        return _completePublication(task);
      case DownloadRecoveryPhase.readyToPublish:
      case DownloadRecoveryPhase.publicationPrepared:
        return _completePublication(task);
      case DownloadRecoveryPhase.deleting:
        return prepareDiscard(task.id);
      case DownloadRecoveryPhase.none:
        return DownloadActionResult.failure(
          StateError('No completion recovery is pending'),
        );
    }
  }

  Future<void> _failCompletedFile(DownloadTask task, String message) async {
    task.status.value = DownloadStatus.failed;
    task.errorMessage = message;
    task.speed.value = _l10n.downloadsSaveFailedTapRetry;
    try {
      await _persistTask(task, statusOverride: DownloadStatus.failed);
    } catch (_) {
      // Storage failure persists. In-memory state is already 'failed';
      // the durable record cannot be updated here. Recovery metadata remains
      // in memory and will be persisted on the next explicit retry.
    }
    if (ref.read(persistentNotificationEnabledProvider)) {
      _ignoreNotificationFailure(
        _notifications.showCompletionNotification(
          _l10n.downloadsNotificationSaveFailedTitle,
          task.title,
        ),
      );
    }
    _updateNotification();
    _processQueue();
  }

  @visibleForTesting
  Future<void> handleCompletionForTesting(DownloadTask task) =>
      _handleDownloadCompletion(task);

  @visibleForTesting
  void updateNotificationForTesting() => _updateNotification();

  @visibleForTesting
  void handleConnectivityForTesting(List<ConnectivityResult> results) {
    _handleConnectivityChanged(results);
  }

  // Update progress (called from progress listener or internally)
  void updateProgress(String id, double progress, [String speed = '0 KB/s']) {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    task.progress.value = progress;
    task.status.value = DownloadStatus.running;
    task.speed.value = speed;
    _dao.update(id, progress, 'running');
    _updateNotification();
  }

  void markComplete(String id) {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    task.progress.value = 100;
    task.status.value = DownloadStatus.completed;
    if (ref.read(persistentNotificationEnabledProvider)) {
      _ignoreNotificationFailure(
        _notifications.showCompletionNotification(
          _l10n.downloadsNotificationCompletedTitle,
          task.title,
        ),
      );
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
    _updateNotification();
    _processQueue();
  }

  Future<DownloadActionResult> pause(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return const DownloadActionResult.failure('Task missing');
    final status = task.status.value;
    if (status != DownloadStatus.running &&
        status != DownloadStatus.starting &&
        status != DownloadStatus.queued) {
      return const DownloadActionResult.failure('Task is not active');
    }
    try {
      await _persistTask(task, statusOverride: DownloadStatus.paused);
      _invalidateGeneration(id);
      _engine.cancel(id);
      await _engine.waitForSettlement(id);
      task.status.value = DownloadStatus.paused;
      task.speed.value = _l10n.downloadsPaused;
      _updateNotification();
      _processQueue();
      return const DownloadActionResult.success();
    } catch (error) {
      return DownloadActionResult.failure(error);
    }
  }

  Future<DownloadActionResult> resume(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null ||
        (task.status.value != DownloadStatus.paused &&
            task.status.value != DownloadStatus.failed)) {
      return const DownloadActionResult.failure('Task is not resumable');
    }
    if (task.recoveryPhase != DownloadRecoveryPhase.none) {
      return _recoverTaskCommit(task);
    }
    final priorStatus = task.status.value;
    final priorError = task.errorMessage;
    final priorSpeed = task.speed.value;
    try {
      task.errorMessage = null;
      task.speed.value = _l10n.downloadsWaiting;
      await _persistTask(task, statusOverride: DownloadStatus.queued);
      task.status.value = DownloadStatus.queued;
      _processQueue();
      return const DownloadActionResult.success();
    } catch (error) {
      task.status.value = priorStatus;
      task.errorMessage = priorError;
      task.speed.value = priorSpeed;
      return DownloadActionResult.failure(error);
    }
  }

  Future<void> remove(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task != null && !Platform.environment.containsKey('FLUTTER_TEST')) {
      _engine.cancel(id);
    }
    _invalidateGeneration(id);
    state = state.where((t) => t.id != id).toList();
    unawaited(_dao.delete(id).catchError((_) {}));
    _processQueue();
  }

  /// Removes only the task record. The downloaded file is deliberately kept.
  Future<void> clearRecord(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return;
    try {
      await _dao.delete(id);
      if (!ref.mounted) return;
      state = state.where((candidate) => candidate.id != id).toList();
      _invalidateGeneration(id);
      _processQueue();
    } catch (error) {
      task.errorMessage = error.toString();
    }
  }

  Future<DownloadActionResult> prepareDiscard(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task == null) return const DownloadActionResult.failure('Task missing');
    if (task.status.value == DownloadStatus.completed &&
        task.recoveryPhase == DownloadRecoveryPhase.none) {
      try {
        await _dao.delete(id);
        return const DownloadActionResult.success();
      } catch (error) {
        return DownloadActionResult.failure(error);
      }
    }

    task.recoveryPhase = DownloadRecoveryPhase.deleting;
    task.status.value = DownloadStatus.deleting;
    try {
      await _persistTask(task);
      _invalidateGeneration(id);
      if (task.publicationId != null && task.publicationPath != null) {
        await downloadFileStore.abandonPublication(
          PreparedDownloadPublication(
            id: task.publicationId!,
            path: task.publicationPath!,
          ),
        );
      }
      final target = task.filePath;
      if (target != null) {
        await _engine.cancelAndDiscard(id, target);
      }
      final output = task.pendingOutputPath;
      if (output != null && _isOwnedConversionOutput(task, output)) {
        final outputFile = File(output);
        if (await outputFile.exists()) await outputFile.delete();
      }
      await _dao.delete(id);
      return const DownloadActionResult.success();
    } catch (error) {
      task.recoveryPhase = DownloadRecoveryPhase.deleting;
      task.status.value = DownloadStatus.failed;
      task.errorMessage = _l10n.downloadsDiscardError('$error');
      _persistBestEffort(task);
      _processQueue();
      return DownloadActionResult.failure(error);
    }
  }

  bool _isOwnedConversionOutput(DownloadTask task, String outputPath) {
    final inputPath = task.filePath;
    if (inputPath == null || inputPath.isEmpty) return false;
    return AudioExtractor.outputPathFor(inputPath, format: 'mp3') == outputPath;
  }

  void commitDiscardInMemory(String id) {
    if (!ref.mounted) return;
    state = state.where((candidate) => candidate.id != id).toList();
    _invalidateGeneration(id);
    _processQueue();
  }

  Future<DownloadBatchActionResult> pauseAll() async {
    var succeeded = 0;
    var failed = 0;
    final tasks = state
        .where((task) {
          final s = task.status.value;
          return s == DownloadStatus.running ||
              s == DownloadStatus.starting ||
              s == DownloadStatus.queued;
        })
        .toList(growable: false);
    for (final task in tasks) {
      final result = await pause(task.id);
      if (result.succeeded) {
        succeeded++;
      } else {
        failed++;
      }
    }
    return DownloadBatchActionResult(
      succeededCount: succeeded,
      failedCount: failed,
    );
  }

  Future<DownloadBatchActionResult> resumeAll() async {
    var succeeded = 0;
    var failed = 0;
    final tasks = state
        .where((task) => task.status.value == DownloadStatus.paused)
        .toList(growable: false);
    for (final task in tasks) {
      final result = await resume(task.id);
      if (result.succeeded) {
        succeeded++;
      } else {
        failed++;
      }
    }
    return DownloadBatchActionResult(
      succeededCount: succeeded,
      failedCount: failed,
    );
  }

  Future<ClearCompletedDownloadsResult> clearCompleted() async {
    var clearedCount = 0;
    var failedCount = 0;
    final completedTasks = state
        .where((t) => t.status.value == DownloadStatus.completed)
        .toList(growable: false);

    for (final task in completedTasks) {
      try {
        await _dao.delete(task.id);
        if (ref.mounted) {
          state = state.where((candidate) => candidate.id != task.id).toList();
        }
        clearedCount++;
      } catch (_) {
        failedCount++;
      }
    }
    if (clearedCount > 0) _processQueue();
    return ClearCompletedDownloadsResult(
      clearedCount: clearedCount,
      failedCount: failedCount,
    );
  }

  Future<RetryFailedDownloadsResult> retryAllFailed() async {
    var retriedCount = 0;
    var failedCount = 0;
    final failedTasks = state
        .where((task) => task.status.value == DownloadStatus.failed)
        .toList(growable: false);

    for (final task in failedTasks) {
      try {
        final result = task.recoveryPhase == DownloadRecoveryPhase.none
            ? await resume(task.id)
            : await _recoverTaskCommit(task);
        if (result.succeeded) {
          retriedCount++;
        } else {
          failedCount++;
        }
      } catch (_) {
        failedCount++;
      }
    }
    if (retriedCount > 0) _processQueue();
    return RetryFailedDownloadsResult(
      retriedCount: retriedCount,
      failedCount: failedCount,
    );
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
  return list
      .where(
        (t) =>
            t.status.value == DownloadStatus.running ||
            t.status.value == DownloadStatus.starting,
      )
      .length;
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
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    if (isTimeout) {
      FlutterForegroundTask.sendDataToMain({'type': 'foreground_timeout'});
      try {
        await FlutterForegroundTask.stopService();
      } catch (_) {}
    }
  }

  @override
  void onReceiveData(Object data) {}

  @override
  void onNotificationButtonPressed(String id) {}

  @override
  void onNotificationPressed() => FlutterForegroundTask.launchApp();
}


