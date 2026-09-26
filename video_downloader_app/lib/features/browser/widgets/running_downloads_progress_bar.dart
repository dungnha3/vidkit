import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

class RunningDownloadsProgressBar extends ConsumerStatefulWidget {
  const RunningDownloadsProgressBar({super.key});

  @override
  ConsumerState<RunningDownloadsProgressBar> createState() =>
      _RunningDownloadsProgressBarState();
}

class _RunningDownloadsProgressBarState
    extends ConsumerState<RunningDownloadsProgressBar> {
  final List<VoidCallback> _listeners = [];
  List<DownloadTask> _observedTasks = [];

  @override
  void dispose() {
    _cleanupListeners();
    super.dispose();
  }

  void _cleanupListeners() {
    for (var i = 0; i < _observedTasks.length; i++) {
      if (i < _listeners.length) {
        _observedTasks[i].progress.removeListener(_listeners[i]);
        _observedTasks[i].status.removeListener(_listeners[i]);
      }
    }
    _listeners.clear();
    _observedTasks.clear();
  }

  @override
  Widget build(BuildContext context) {
    final downloads = ref.watch(downloadsListProvider);
    final runningTasks = downloads
        .where(
          (t) =>
              t.status.value == DownloadStatus.running ||
              t.status.value == DownloadStatus.starting,
        )
        .toList();

    // Check if observed tasks list has changed
    var listChanged = runningTasks.length != _observedTasks.length;
    if (!listChanged) {
      for (var i = 0; i < runningTasks.length; i++) {
        if (runningTasks[i].id != _observedTasks[i].id) {
          listChanged = true;
          break;
        }
      }
    }

    if (listChanged) {
      _cleanupListeners();
      _observedTasks = List.from(runningTasks);
      for (final task in _observedTasks) {
        void listener() {
          if (mounted) setState(() {});
        }

        task.progress.addListener(listener);
        task.status.addListener(listener);
        _listeners.add(listener);
      }
    }

    if (runningTasks.isEmpty) {
      return const SizedBox.shrink();
    }

    // Calculate average progress
    double totalProgress = 0;
    for (final task in runningTasks) {
      totalProgress += task.progress.value.clamp(0, 100);
    }
    final avgProgress = totalProgress / (runningTasks.length * 100);
    final progressPercent = (avgProgress * 100).round();
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return LinearProgressIndicator(
      value: avgProgress,
      backgroundColor: colorScheme.surfaceContainerHighest,
      valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
      semanticsLabel: l10n.browserRunningDownloadsLabel(runningTasks.length),
      semanticsValue: '$progressPercent%',
    );
  }
}
