part of 'downloads_screen.dart';

class _DownloadItem extends ConsumerWidget {
  const _DownloadItem({required this.task});
  final DownloadTask task;

  // IMPROVED: Helper to get icon, color, and text based on status
  Widget _buildStatusIcon(BuildContext context, DownloadStatus status) {
    switch (status) {
      case DownloadStatus.queued:
        return const Icon(Icons.schedule, color: Color(0xFFF59E0B), size: 24);
      case DownloadStatus.starting:
        return SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Theme.of(context).colorScheme.primary,
          ),
        );
      case DownloadStatus.running:
        return SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Theme.of(context).colorScheme.primary,
          ),
        );
      case DownloadStatus.completed:
        return const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF10B981),
          size: 24,
        );
      case DownloadStatus.failed:
        return const Icon(
          Icons.error_outline_rounded,
          color: Color(0xFFEF4444),
          size: 24,
        );
      case DownloadStatus.paused:
        return Icon(
          Icons.pause_circle_filled_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 24,
        );
      default:
        return Icon(
          Icons.hourglass_empty_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 24,
        );
    }
  }

  Widget _buildStatusWidget(
    BuildContext context,
    DownloadStatus status,
    double progress,
    String speed,
    bool isQueued,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final supportingStyle = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );
    switch (status) {
      case DownloadStatus.queued:
      case DownloadStatus.starting:
        if (isQueued) {
          return Text(
            task.isWaitingForWifi
                ? l10n.downloadsWaitingWifi
                : l10n.downloadsWaitingMax,
            style: supportingStyle?.copyWith(color: const Color(0xFFF59E0B)),
          );
        } else {
          return Text(l10n.downloadsStarting, style: supportingStyle);
        }
      case DownloadStatus.running:
        String speedStr = speed;
        String etaStr = '';
        if (speed.contains(' • ')) {
          final parts = speed.split(' • ');
          speedStr = parts[0];
          if (parts.length > 1) etaStr = parts[1];
        }

        Widget speedWidget;
        if (speedStr.contains('+')) {
          final sParts = speedStr.split('+');
          speedWidget = RichText(
            text: TextSpan(
              style: supportingStyle,
              children: [
                TextSpan(text: l10n.downloadsSpeedPrefix),
                TextSpan(
                  text: sParts[0].trim(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const TextSpan(
                  text: ' + ',
                  style: TextStyle(
                    color: Color(0xFFF59E0B),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(
                  text: sParts[1].trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
          );
        } else {
          speedWidget = Text(
            '${l10n.downloadsSpeedPrefix}$speedStr',
            style: supportingStyle,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            speedWidget,
            if (etaStr.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                etaStr,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        );
      case DownloadStatus.completed:
        return Text(l10n.downloadsCompleted, style: supportingStyle);
      case DownloadStatus.failed:
        return Text(
          l10n.downloadsFailedDetail(speed),
          style: supportingStyle?.copyWith(color: colorScheme.error),
        );
      case DownloadStatus.paused:
        return Text(
          l10n.downloadsPausedProgress(progress.round()),
          style: supportingStyle,
        );
      default:
        return Text(l10n.downloadsWaiting, style: supportingStyle);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    return '${(mb / 1024).toStringAsFixed(1)} GB';
  }

  Future<File?> _getFile(DownloadTask task) async {
    return downloadFileStore.existingFileFor(
      recordedPath: task.filePath,
      title: task.title,
      sourceUrl: task.url,
      mediaType: task.mediaType,
    );
  }

  Future<void> _openFile(BuildContext context, DownloadTask task) async {
    final file = await _getFile(task);
    if (file != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(filePath: file.path, title: task.title),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.downloadsPlaybackFileMissing,
          ),
        ),
      );
    }
  }

  Future<void> _shareFile(BuildContext context, DownloadTask task) async {
    final file = await _getFile(task);
    if (file != null) {
      await Share.shareXFiles([XFile(file.path)], text: task.title);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.downloadsShareFileMissing,
          ),
        ),
      );
    }
  }

  Future<bool> _confirmDiscard(
    BuildContext context,
    WidgetRef ref,
    DownloadTask task,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    if (task.status.value != DownloadStatus.completed ||
        task.recoveryPhase != DownloadRecoveryPhase.none) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.downloadsDiscardTitle),
          content: Text(l10n.downloadsDiscardMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.downloadsDiscardConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return false;
    }
    final result = await ref
        .read(downloadsListProvider.notifier)
        .prepareDiscard(task.id);
    if (!result.succeeded && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.downloadsDiscardFailed)));
    }
    return result.succeeded;
  }

  Future<void> _discardFromAction(
    BuildContext context,
    WidgetRef ref,
    DownloadTask task,
  ) async {
    if (await _confirmDiscard(context, ref, task) && context.mounted) {
      ref.read(downloadsListProvider.notifier).commitDiscardInMemory(task.id);
    }
  }

  Widget _buildQuickAction(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.control),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(UiRadius.control),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.related,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: colorScheme.primary),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.clear, color: colorScheme.onError),
            const SizedBox(width: 8),
            Text(
              task.status.value == DownloadStatus.completed
                  ? l10n.downloadsClearTaskRecord
                  : l10n.downloadsCancelTask,
              style: TextStyle(color: colorScheme.onError),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) => _confirmDiscard(context, ref, task),
      onDismissed: (_) => ref
          .read(downloadsListProvider.notifier)
          .commitDiscardInMemory(task.id),
      child: ValueListenableBuilder<DownloadStatus>(
        valueListenable: task.status,
        builder: (context, status, _) {
          final isCompleted = status == DownloadStatus.completed;
          final isRunning = status == DownloadStatus.running;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colorScheme.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: Icon(
                          Icons.movie_outlined,
                          color: Color(0xFF9AA4BD),
                          size: 22,
                        ),
                      ),
                      if (isCompleted)
                        Positioned.fill(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _openFile(context, task),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.play_arrow,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF111827),
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => _confirmDiscard(context, ref, task),
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.only(left: 4, bottom: 4),
                              child: Icon(
                                Icons.more_horiz,
                                color: Color(0xFF9AA4BD),
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ValueListenableBuilder<double>(
                        valueListenable: task.progress,
                        builder: (context, progress, _) {
                          return ValueListenableBuilder<String>(
                            valueListenable: task.speed,
                            builder: (context, speed, _) {
                              if (isCompleted) {
                                return Row(
                                  children: [
                                    const Icon(
                                      Icons.check,
                                      size: 12,
                                      color: Color(0xFF17A673),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _formatBytes(task.totalBytes.value),
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF6B7690),
                                      ),
                                    ),
                                  ],
                                );
                              }

                              String speedStr = speed;
                              String etaStr = '';
                              if (speed.contains(' • ')) {
                                final parts = speed.split(' • ');
                                speedStr = parts[0];
                                if (parts.length > 1) etaStr = parts[1];
                              } else if (speed.isEmpty && isRunning) {
                                speedStr = 'Starting...';
                              }

                              return Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isRunning
                                            ? speedStr
                                            : l10n.downloadsWaiting,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                          color: isRunning
                                              ? const Color(0xFF2F6BFF)
                                              : const Color(0xFF9AA4BD),
                                        ),
                                      ),
                                      Text(
                                        isRunning
                                            ? '${progress.round()}% • $etaStr'
                                            : '',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF9AA4BD),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    height: 6,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: colorScheme.outlineVariant,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: (progress / 100).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF2F6BFF),
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

