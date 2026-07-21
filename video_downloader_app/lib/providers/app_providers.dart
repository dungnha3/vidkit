import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';

import 'package:video_downloader_app/services/adblock_manager.dart';

import 'package:video_downloader_app/services/analytics_service.dart';

import '../services/download_dao.dart';

// --- Programmatic Tab & Web controller Navigation ---
class TabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int value) => state = value;
}

final tabIndexProvider = NotifierProvider<TabIndexNotifier, int>(TabIndexNotifier.new);

class WebViewControllerNotifier extends Notifier<InAppWebViewController?> {
  @override
  InAppWebViewController? build() => null;

  void setController(InAppWebViewController? controller) => state = controller;
}

final webViewControllerProvider = NotifierProvider<WebViewControllerNotifier, InAppWebViewController?>(WebViewControllerNotifier.new);

// --- Detected Media ---
final detectedMediaProvider = NotifierProvider<DetectedMediaNotifier, List<String>>(DetectedMediaNotifier.new);

class DetectedMediaNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => [];

  void add(String url) {
    if (!state.contains(url)) {
      state = [...state, url];
    }
  }

  void clear() => state = [];
}

// --- Download Progress & Status ---

enum DownloadStatus {
  ready,
  starting,
  running,
  completed,
  failed,
  paused,
  queued, // NEW: Waiting in queue
}

class DownloadState {
  final double progress;
  final DownloadStatus status;
  final String speed;

  const DownloadState({
    this.progress = 0,
    this.status = DownloadStatus.ready,
    this.speed = '0 KB/s'
  });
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
class DownloadTask {
  final String id;
  final String url;
  final String title;
  final ValueNotifier<double> progress;
  final ValueNotifier<DownloadStatus> status;
  final ValueNotifier<String> speed;

  // Resume support fields (persisted to DownloadDao)
  String? nativeTaskId;  // flutter_downloader task ID
  String? filePath;      // local saved path (set on completion)
  String? errorMessage;  // last error (set on failure)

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
  })  : progress = ValueNotifier(progress),
        status = ValueNotifier(status),
        speed = ValueNotifier(speed);
}

final downloadDaoProvider = Provider<DownloadDao>((ref) => DownloadDao());

final downloadsListProvider =
    NotifierProvider<DownloadsListNotifier, List<DownloadTask>>(
        DownloadsListNotifier.new);

/// Port name used by flutter_downloader's isolate to send progress back to UI isolate.
const _kDownloadPortName = 'downloader_send_port';

class DownloadsListNotifier extends Notifier<List<DownloadTask>> {
  DownloadDao get _dao => ref.read(downloadDaoProvider);

  static const int _maxConcurrentDownloads = 3;

  // Receive port that listens for progress from flutter_downloader isolate
  final ReceivePort _port = ReceivePort();
  
  final Map<String, int> _totalSizes = {}; // Maps nativeTaskId -> total bytes
  final Map<String, DateTime> _lastTimes = {}; // Maps nativeTaskId -> last callback time
  final Map<String, double> _lastProgresses = {}; // Maps nativeTaskId -> last progress pct

  @override
  List<DownloadTask> build() {
    if (!kIsWeb) {
      _registerDownloaderPort();
      _loadFromDb();
      ref.onDispose(_cleanup);
    }
    return [];
  }

  // ==========================================
  // FLUTTER_DOWNLOADER SETUP
  // ==========================================

  void _registerDownloaderPort() {
    if (kIsWeb) return; // native isolate API not available on web
    // Remove any stale registration from a previous run
    IsolateNameServer.removePortNameMapping(_kDownloadPortName);
    IsolateNameServer.registerPortWithName(_port.sendPort, _kDownloadPortName);

    _port.listen((dynamic data) {
      if (data is List && data.length == 3) {
        final nativeTaskId = data[0] as String;
        final statusRaw = data[1] as int;
        final progress = data[2] as int;
        _onDownloaderCallback(nativeTaskId, statusRaw, progress);
      }
    });

    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      try {
        FlutterDownloader.registerCallback(downloadCallback);
      } catch (e) {
        debugPrint('Failed to register download callback (expected in tests): $e');
      }
    }
  }

  /// Top-level / static callback required by flutter_downloader (runs in isolate).
  /// Sends data back to main isolate via IsolateNameServer.
  @pragma('vm:entry-point')
  static void downloadCallback(String id, int status, int progress) {
    final send = IsolateNameServer.lookupPortByName(_kDownloadPortName);
    send?.send([id, status, progress]);
  }

  void _onDownloaderCallback(String nativeTaskId, int statusRaw, int progress) {
    // Find our DownloadTask by native task ID
    final task = state.firstWhereOrNull((t) => t.nativeTaskId == nativeTaskId);
    if (task == null) return;

    final dlStatus = DownloadTaskStatus.fromInt(statusRaw);

    if (dlStatus == DownloadTaskStatus.running) {
      final pct = progress.toDouble();
      task.progress.value = pct;
      task.status.value = DownloadStatus.running;
      
      // Calculate download speed
      final now = DateTime.now();
      final lastTime = _lastTimes[nativeTaskId];
      final lastPct = _lastProgresses[nativeTaskId] ?? 0.0;
      final totalSize = _totalSizes[nativeTaskId];
      
      _lastTimes[nativeTaskId] = now;
      _lastProgresses[nativeTaskId] = pct;
      
      if (lastTime != null) {
        final elapsedMs = now.difference(lastTime).inMilliseconds;
        if (elapsedMs > 500) { // Calculate speed at most every 500ms
          final deltaPct = pct - lastPct;
          if (deltaPct > 0) {
            if (totalSize != null) {
              final bytesDownloaded = (deltaPct / 100.0) * totalSize;
              final bytesPerSec = (bytesDownloaded / elapsedMs) * 1000.0;
              
              // Format speed in MB/s or KB/s
              String speedText;
              if (bytesPerSec >= 1024 * 1024) {
                speedText = '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
              } else if (bytesPerSec >= 1024) {
                speedText = '${(bytesPerSec / 1024).toStringAsFixed(0)} KB/s';
              } else {
                speedText = '${bytesPerSec.toStringAsFixed(0)} B/s';
              }
              task.speed.value = speedText;
            } else {
              // Estimate speed based on percentage increase per second
              final pctPerSec = (deltaPct / elapsedMs) * 1000.0;
              task.speed.value = '${pctPerSec.toStringAsFixed(1)}%/s';
            }
          }
        }
      } else {
        task.speed.value = 'Đang tải...';
      }
      
      _dao.update(task.id, pct, 'running', nativeTaskId: nativeTaskId);
    } else if (dlStatus == DownloadTaskStatus.complete) {
      task.progress.value = 100;
      task.status.value = DownloadStatus.completed;
      task.speed.value = '0 KB/s';
      _dao.update(task.id, 100, 'completed', nativeTaskId: nativeTaskId);
      _processQueue();
    } else if (dlStatus == DownloadTaskStatus.failed) {
      task.progress.value = 0;
      task.status.value = DownloadStatus.failed;
      task.speed.value = 'Download failed';
      task.errorMessage = 'flutter_downloader reported failure';
      _dao.update(task.id, 0, 'failed',
          nativeTaskId: nativeTaskId,
          errorMessage: task.errorMessage);
      _processQueue();
    } else if (dlStatus == DownloadTaskStatus.paused) {
      task.status.value = DownloadStatus.paused;
      _dao.update(task.id, task.progress.value, 'paused',
          nativeTaskId: nativeTaskId);
    } else if (dlStatus == DownloadTaskStatus.canceled) {
      task.status.value = DownloadStatus.failed;
      _dao.update(task.id, 0, 'failed', nativeTaskId: nativeTaskId);
      _processQueue();
    }
  }

  void _cleanup() {
    IsolateNameServer.removePortNameMapping(_kDownloadPortName);
    _port.close();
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

    try {
      final nativeTasks = await FlutterDownloader.loadTasks();
      if (!ref.mounted) return;
      if (nativeTasks != null && nativeTasks.isNotEmpty) {
        final nativeMap = {for (var t in nativeTasks) t.taskId: t};
        for (final task in dbTasks) {
          if (task.nativeTaskId != null) {
            final nt = nativeMap[task.nativeTaskId!];
            if (nt != null) {
              // Sync status from native downloader
              if (nt.status == DownloadTaskStatus.complete) {
                task.status.value = DownloadStatus.completed;
                task.progress.value = 100;
              } else if (nt.status == DownloadTaskStatus.running) {
                task.status.value = DownloadStatus.running;
                task.progress.value = nt.progress.toDouble();
              } else if (nt.status == DownloadTaskStatus.paused) {
                task.status.value = DownloadStatus.paused;
                task.progress.value = nt.progress.toDouble();
              } else if (nt.status == DownloadTaskStatus.failed) {
                task.status.value = DownloadStatus.failed;
              } else if (nt.status == DownloadTaskStatus.enqueued) {
                task.status.value = DownloadStatus.queued;
              }
            } else {
              // Task no longer exists in native background, mark as failed/paused
              if (task.status.value == DownloadStatus.running || 
                  task.status.value == DownloadStatus.starting) {
                task.status.value = DownloadStatus.failed;
                task.errorMessage = 'Bị gián đoạn do khởi động lại';
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Sync native tasks error: $e');
    }

    if (!ref.mounted) return;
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
      final wifiOnly = ref.read(wifiOnlyDownloadProvider);
      if (!ref.mounted) return;
      final nativeTaskId = await FlutterDownloader.enqueue(
        url: task.url,
        savedDir: dir.path,
        fileName: _sanitizeFilename(task.title),
        showNotification: true,
        openFileFromNotification: true,
        requiresStorageNotLow: false,
        requiresWifi: wifiOnly,
      );
      if (!ref.mounted) return;

      if (nativeTaskId != null) {
        task.nativeTaskId = nativeTaskId;
        task.status.value = DownloadStatus.starting;
        await _dao.update(task.id, 0, 'starting', nativeTaskId: nativeTaskId);
        
        // Fetch content-length of the file in background for accurate speed calculation
        unawaited(() async {
          try {
            final dio = Dio();
            final response = await dio.head(task.url);
            final contentLength = int.tryParse(response.headers.value('content-length') ?? '');
            if (contentLength != null && contentLength > 0) {
              _totalSizes[nativeTaskId] = contentLength;
            }
          } catch (_) {}
        }());

        if (!ref.mounted) return;
        debugPrint('DownloadEngine: enqueued ${task.url} → nativeId=$nativeTaskId');
      } else {
        throw Exception('FlutterDownloader.enqueue returned null');
      }
    } catch (e) {
      debugPrint('DownloadEngine: failed to start ${task.url}: $e');
      task.status.value = DownloadStatus.failed;
      task.errorMessage = e.toString();
      if (!ref.mounted) return;
      await _dao.update(task.id, 0, 'failed', errorMessage: task.errorMessage);
      if (!ref.mounted) return;
      _processQueue();
    }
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
    if (task.nativeTaskId != null && !Platform.environment.containsKey('FLUTTER_TEST')) {
      await FlutterDownloader.pause(taskId: task.nativeTaskId!);
    }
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

    if (task.nativeTaskId != null) {
      // flutter_downloader resume returns a new task ID
      final newNativeId = await FlutterDownloader.resume(taskId: task.nativeTaskId!);
      if (newNativeId != null) {
        task.nativeTaskId = newNativeId;
        task.status.value = DownloadStatus.starting;
        await _dao.update(id, task.progress.value, 'starting',
            nativeTaskId: newNativeId);
        return;
      }
    }
    // Fallback: re-enqueue from scratch
    task.status.value = DownloadStatus.queued;
    task.nativeTaskId = null;
    _processQueue();
  }

  Future<void> remove(String id) async {
    final task = state.firstWhereOrNull((t) => t.id == id);
    if (task != null && task.nativeTaskId != null && !Platform.environment.containsKey('FLUTTER_TEST')) {
      await FlutterDownloader.cancel(taskId: task.nativeTaskId!);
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
        if (task.nativeTaskId != null && !Platform.environment.containsKey('FLUTTER_TEST')) {
          try {
            await FlutterDownloader.pause(taskId: task.nativeTaskId!);
          } catch (_) {}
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

// --- Service Providers ---
final adServiceProvider = Provider<AdService>((ref) => AdService.instance);
final purchaseServiceProvider = Provider<PurchaseService>((ref) => PurchaseService(ref));

// --- Chameleon State & Preferences Providers ---
class ChameleonModeNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    state = await SettingsService.isChameleonUnlocked();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setChameleonUnlocked(value);
  }
}

final chameleonModeProvider = NotifierProvider<ChameleonModeNotifier, bool>(ChameleonModeNotifier.new);

class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    state = await SettingsService.isOnboardingCompleted();
  }

  Future<void> setCompleted(bool value) async {
    state = value;
    await SettingsService.setOnboardingCompleted(value);
  }
}

final onboardingCompletedProvider = NotifierProvider<OnboardingCompletedNotifier, bool>(OnboardingCompletedNotifier.new);

class ClipboardSniffingNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isClipboardSniffingEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setClipboardSniffingEnabled(value);
  }
}

final clipboardSniffingProvider = NotifierProvider<ClipboardSniffingNotifier, bool>(ClipboardSniffingNotifier.new);

class AdBlockerEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isAdBlockerEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setAdBlockerEnabled(value);
  }
}

final adBlockerEnabledProvider = NotifierProvider<AdBlockerEnabledNotifier, bool>(AdBlockerEnabledNotifier.new);

class AdBlockDisabledDomainsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    state = await SettingsService.getAdBlockDisabledDomains();
  }

  Future<void> addDomain(String domain) async {
    if (!state.contains(domain)) {
      state = [...state, domain];
      await SettingsService.saveAdBlockDisabledDomains(state);
    }
  }

  Future<void> removeDomain(String domain) async {
    if (state.contains(domain)) {
      state = state.where((d) => d != domain).toList();
      await SettingsService.saveAdBlockDisabledDomains(state);
    }
  }
}

final adBlockDisabledDomainsProvider = NotifierProvider<AdBlockDisabledDomainsNotifier, List<String>>(AdBlockDisabledDomainsNotifier.new);

class PopupBlockDisabledDomainsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    state = await SettingsService.getPopupDisabledDomains();
  }

  Future<void> addDomain(String domain) async {
    if (!state.contains(domain)) {
      state = [...state, domain];
      await SettingsService.savePopupDisabledDomains(state);
    }
  }

  Future<void> removeDomain(String domain) async {
    if (state.contains(domain)) {
      state = state.where((d) => d != domain).toList();
      await SettingsService.savePopupDisabledDomains(state);
    }
  }
}

final popupBlockDisabledDomainsProvider = NotifierProvider<PopupBlockDisabledDomainsNotifier, List<String>>(PopupBlockDisabledDomainsNotifier.new);

// AdGuard-style AdBlocker Provider
final adBlockManagerProvider = Provider<AdBlockManager>((ref) => AdBlockManager());

class AnalyticsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    return AnalyticsService.instance.analyticsEnabled;
  }

  Future<void> toggle(bool value) async {
    await AnalyticsService.instance.setAnalyticsEnabled(value);
    state = value;
  }
}

final analyticsEnabledProvider = NotifierProvider<AnalyticsEnabledNotifier, bool>(AnalyticsEnabledNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final modeStr = await SettingsService.getThemeMode();
    switch (modeStr) {
      case 'light':
        state = ThemeMode.light;
        break;
      case 'dark':
        state = ThemeMode.dark;
        break;
      default:
        state = ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    String modeStr;
    switch (mode) {
      case ThemeMode.light:
        modeStr = 'light';
        break;
      case ThemeMode.dark:
        modeStr = 'dark';
        break;
      default:
        modeStr = 'system';
    }
    await SettingsService.setThemeMode(modeStr);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class RecentSitesEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isRecentSitesEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setRecentSitesEnabled(value);
  }
}

final recentSitesEnabledProvider = NotifierProvider<RecentSitesEnabledNotifier, bool>(RecentSitesEnabledNotifier.new);

class WifiOnlyDownloadNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    state = await SettingsService.isWifiOnlyDownloadEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setWifiOnlyDownloadEnabled(value);
  }
}

final wifiOnlyDownloadProvider = NotifierProvider<WifiOnlyDownloadNotifier, bool>(WifiOnlyDownloadNotifier.new);

class SaveToGalleryNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isSaveToGalleryEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setSaveToGalleryEnabled(value);
  }
}

final saveToGalleryProvider = NotifierProvider<SaveToGalleryNotifier, bool>(SaveToGalleryNotifier.new);
