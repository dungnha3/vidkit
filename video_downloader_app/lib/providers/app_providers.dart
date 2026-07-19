import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';

import 'package:video_downloader_app/services/adblock_manager.dart';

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

  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    double progress = 0,
    DownloadStatus status = DownloadStatus.queued, // Start as queued
    String speed = '0 KB/s',
  }) : progress = ValueNotifier(progress),
       status = ValueNotifier(status),
       speed = ValueNotifier(speed);
}

final downloadDaoProvider = Provider<DownloadDao>((ref) => DownloadDao());

final downloadsListProvider = NotifierProvider<DownloadsListNotifier, List<DownloadTask>>(DownloadsListNotifier.new);

class DownloadsListNotifier extends Notifier<List<DownloadTask>> {
  DownloadDao get _downloadsStorage => ref.read(downloadDaoProvider);
  
  static const _downloadChannel = MethodChannel('com.example.video_downloader_app/download');
  static const _progressChannel = EventChannel('com.example.video_downloader_app/progress');
  StreamSubscription? _progressSubscription;
  
  // IMPROVED: Maximum concurrent downloads (like competitors)
  static const int _maxConcurrentDownloads = 3;

  @override
  List<DownloadTask> build() {
    _loadFromDb();
    _initProgressReceiver();
    ref.onDispose(() {
      _progressSubscription?.cancel();
    });
    return [];
  }

  void _initProgressReceiver() {
    _progressSubscription = _progressChannel.receiveBroadcastStream().listen((event) {
      if (event is Map) {
        final double progress = (event['progress'] as num?)?.toDouble() ?? 0.0;
        final String status = event['status'] as String? ?? '';
        final String speed = event['speed'] as String? ?? '0 KB/s';

        // Find the active running or starting download task
        final activeTaskIndex = state.indexWhere(
          (t) => t.status.value == DownloadStatus.running || 
                 t.status.value == DownloadStatus.starting,
        );

        if (activeTaskIndex != -1) {
          final activeTaskId = state[activeTaskIndex].id;
          if (status.startsWith('Saved:') || progress >= 100.0) {
            markComplete(activeTaskId);
          } else if (status.startsWith('Error') || status.startsWith('Failed')) {
            markFailed(activeTaskId, status);
          } else {
            updateProgress(activeTaskId, progress, speed);
          }
        }
      }
    }, onError: (err) {
      debugPrint("Error listening to download progress EventChannel: $err");
    });
  }

  Future<void> _loadFromDb() async {
    final tasks = await _downloadsStorage.getAll();
    if (tasks.isNotEmpty) state = tasks;
  }

  // IMPROVED: Add with queue management
  void add(DownloadTask task) {
    state = [...state, task];
    _downloadsStorage.insert(task);
    
    // Automatically start if under concurrent limit
    _processQueue();
  }

  // IMPROVED: Smart queue processing
  void _processQueue() {
    final running = state.where((t) => 
      t.status.value == DownloadStatus.running || 
      t.status.value == DownloadStatus.starting
    ).length;
    
    if (running >= _maxConcurrentDownloads) return;
    
    // Find queued tasks and start them
    final queued = state.where((t) => t.status.value == DownloadStatus.queued).toList();
    final toStart = _maxConcurrentDownloads - running;
    
    for (var i = 0; i < toStart && i < queued.length; i++) {
      queued[i].status.value = DownloadStatus.starting;
      // Trigger native download start
      _startDownload(queued[i].id);
    }
  }

  // Native bridge to start download
  void _startDownload(String id) async {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    try {
      await _downloadChannel.invokeMethod('startDownload', {
        'url': task.url,
        'filename': task.title,
      });
      debugPrint('Successfully sent startDownload method call for URL: ${task.url}');
    } on PlatformException catch (e) {
      debugPrint('Failed to start download via MethodChannel: $e');
      markFailed(id, 'Platform error: ${e.message}');
    }
  }

  // Update progress (no list rebuild)
  void updateProgress(String id, double progress, [String speed = '0 KB/s']) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.progress.value = progress;
    task.status.value = DownloadStatus.running;
    task.speed.value = speed;
    _downloadsStorage.update(id, progress, 'running');
  }

  // Mark complete and process queue
  void markComplete(String id) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.progress.value = 100;
    task.status.value = DownloadStatus.completed;
    task.speed.value = '0 KB/s';
    _downloadsStorage.update(id, 100, 'completed');
    
    // IMPROVED: Start next queued download
    _processQueue();
  }

  // Mark failed and process queue
  void markFailed(String id, String error) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.progress.value = 0;
    task.status.value = DownloadStatus.failed;
    task.speed.value = error;
    _downloadsStorage.update(id, 0, 'failed');
    
    // IMPROVED: Start next queued download
    _processQueue();
  }

  // Pause download
  void pause(String id) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.status.value = DownloadStatus.paused;
    _downloadsStorage.update(id, task.progress.value, 'paused');
    
    // Process queue to start next
    _processQueue();
  }

  // Resume download (add to queue)
  void resume(String id) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.status.value = DownloadStatus.queued;
    _processQueue();
  }

  // Remove download
  void remove(String id) {
    state = state.where((t) => t.id != id).toList();
    _downloadsStorage.delete(id);
    _processQueue();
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
