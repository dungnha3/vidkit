import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';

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

// --- Downloads List ---

// FIXED: Use ValueNotifier for mutable progress/status to avoid list rebuilds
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
    double initialProgress = 0,
    DownloadStatus initialStatus = DownloadStatus.starting,
    String initialSpeed = '0 KB/s',
  }) : progress = ValueNotifier(initialProgress),
       status = ValueNotifier(initialStatus),
       speed = ValueNotifier(initialSpeed);
}


final downloadDaoProvider = Provider<DownloadDao>((ref) => DownloadDao());

final downloadsListProvider = NotifierProvider<DownloadsListNotifier, List<DownloadTask>>(DownloadsListNotifier.new);

class DownloadsListNotifier extends Notifier<List<DownloadTask>> {
  DownloadDao get _downloadsStorage => ref.read(downloadDaoProvider);

  @override
  List<DownloadTask> build() {
    _loadFromDb();
    return [];
  }

  Future<void> _loadFromDb() async {
    final tasks = await _downloadsStorage.getAll();
    if (tasks.isNotEmpty) state = tasks;
  }

  void add(DownloadTask task) {
    state = [...state, task];
    _downloadsStorage.insert(task);
  }

  // FIXED: Update notifiers directly, no list rebuild
  void updateProgress(String id, double progress, [String speed = '0 KB/s']) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.progress.value = progress;
    task.status.value = DownloadStatus.running;
    task.speed.value = speed;
    _downloadsStorage.update(id, progress, 'running');
  }

  // FIXED: Update notifiers directly, no list rebuild
  void markComplete(String id) {
    final task = state.firstWhere((t) => t.id == id, orElse: () => throw Exception('Task not found'));
    task.progress.value = 100;
    task.status.value = DownloadStatus.completed;
    task.speed.value = '0 KB/s';
    _downloadsStorage.update(id, 100, 'completed');
  }
}

// --- Service Providers ---
final adServiceProvider = Provider<AdService>((ref) => AdService());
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
