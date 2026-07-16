import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/download_dao.dart';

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

  const DownloadState({this.progress = 0, this.status = 'Ready'});
}

final downloadProvider = NotifierProvider<DownloadProgressNotifier, DownloadState>(DownloadProgressNotifier.new);

class DownloadProgressNotifier extends Notifier<DownloadState> {
  @override
  DownloadState build() => const DownloadState();

  void update(double progress, String status) {
    state = DownloadState(progress: progress, status: status);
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

  DownloadTask({required this.id, required this.url, required this.title, this.progress = 0, this.status = 'pending'});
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

  void updateProgress(String id, double progress) {
    state = state.map((t) =>
      t.id == id
          ? DownloadTask(id: t.id, url: t.url, title: t.title, progress: progress, status: 'running')
          : t
    ).toList();
    _dao.update(id, progress, 'running');
  }

  void markComplete(String id) {
    state = state.map((t) =>
      t.id == id
          ? DownloadTask(id: t.id, url: t.url, title: t.title, progress: 100, status: 'completed')
          : t
    ).toList();
    _dao.update(id, 100, 'completed');
  }
}
