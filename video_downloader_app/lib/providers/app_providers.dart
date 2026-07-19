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

// --- Download Progress ---
class DownloadState {
  final double progress;
  final String status;
  final String speed;

  const DownloadState({this.progress = 0, this.status = 'Ready', this.speed = '0 KB/s'});
}

final downloadProvider = NotifierProvider<DownloadProgressNotifier, DownloadState>(DownloadProgressNotifier.new);

class DownloadProgressNotifier extends Notifier<DownloadState> {
  @override
  DownloadState build() => const DownloadState();

  void update(double progress, String status, [String speed = '0 KB/s']) {
    state = DownloadState(progress: progress, status: status, speed: speed);
  }

  void reset() => state = const DownloadState();
}

// --- Downloads List ---
class DownloadTask {
  final String id;
  final String url;
  final String title;
  final double progress;
  final String status;
  final String speed;

  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    this.progress = 0,
    this.status = 'pending',
    this.speed = '0 KB/s',
  });
}

final downloadDaoProvider = Provider<DownloadDao>((ref) => DownloadDao());

final downloadsListProvider = NotifierProvider<DownloadsListNotifier, List<DownloadTask>>(DownloadsListNotifier.new);

class DownloadsListNotifier extends Notifier<List<DownloadTask>> {
  DownloadDao get _dao => ref.read(downloadDaoProvider);

  @override
  List<DownloadTask> build() {
    _loadFromDb();
    return [];
  }

  Future<void> _loadFromDb() async {
    final tasks = await _dao.getAll();
    if (tasks.isNotEmpty) state = tasks;
  }

  void add(DownloadTask task) {
    state = [...state, task];
    _dao.insert(task);
  }

  void updateProgress(String id, double progress, [String speed = '0 KB/s']) {
    state = state.map((t) =>
      t.id == id
          ? DownloadTask(
              id: t.id,
              url: t.url,
              title: t.title,
              progress: progress,
              status: 'running',
              speed: speed,
            )
          : t
    ).toList();
    _dao.update(id, progress, 'running');
  }

  void markComplete(String id) {
    state = state.map((t) =>
      t.id == id
          ? DownloadTask(
              id: t.id,
              url: t.url,
              title: t.title,
              progress: 100,
              status: 'completed',
              speed: '0 KB/s',
            )
          : t
    ).toList();
    _dao.update(id, 100, 'completed');
  }
}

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


