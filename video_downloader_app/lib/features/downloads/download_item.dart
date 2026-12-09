part of 'downloads_screen.dart';

class _DownloadItem extends ConsumerWidget {
  const _DownloadItem({required this.task});
  final DownloadTask task;

  // IMPROVED: Helper to get icon, color, and text based on status


  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    return '${(mb / 1024).toStringAsFixed(1)} GB';
  }

  IconData _mediaTypeIcon(DownloadMediaType type) {
    return switch (type) {
      DownloadMediaType.audio => Icons.music_note_rounded,
      DownloadMediaType.image => Icons.image_outlined,
      DownloadMediaType.video => Icons.movie_outlined,
    };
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
    if (!context.mounted) return;
    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.downloadsPlaybackFileMissing,
          ),
        ),
      );
      return;
    }
    if (task.mediaType == DownloadMediaType.image) {
      final l10n = AppLocalizations.of(context)!;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                automaticallyImplyLeading: false,
                title: Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  IconButton(
                    tooltip: l10n.actionShare,
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _shareTask(context, task);
                    },
                    icon: const Icon(Icons.share_outlined),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      dialogContext,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.65,
                ),
                child: InteractiveViewer(
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Padding(
                      padding: const EdgeInsets.all(UiSpacing.section),
                      child: Text(l10n.downloadsPlaybackFileMissing),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(filePath: file.path, title: task.title),
      ),
    );
  }

  Future<void> _shareTask(BuildContext context, DownloadTask task) async {
    final file = await _getFile(task);
    if (!context.mounted) return;
    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.downloadsShareFileMissing,
          ),
        ),
      );
      return;
    }
    await SocialFeaturesService.instance.showShareSheet(
      context,
      filePath: file.path,
      title: task.title,
    );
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



  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return ValueListenableBuilder<DownloadStatus>(
      valueListenable: task.status,
      builder: (context, status, _) {
        final isCompleted = status == DownloadStatus.completed;
        final isRunning = status == DownloadStatus.running;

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
                  isCompleted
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
          child: Container(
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
                      Center(
                        child: Icon(
                          _mediaTypeIcon(task.mediaType),
                          color: colorScheme.onSurfaceVariant,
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
                                  color: Colors.black.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Icon(
                                    task.mediaType == DownloadMediaType.image
                                        ? Icons.visibility_outlined
                                        : Icons.play_arrow,
                                    color: Colors.white,
                                    size: 22,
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                    height: 1.2,
                                  ),
                            ),
                          ),
                          if (status == DownloadStatus.running ||
                              status == DownloadStatus.starting ||
                              status == DownloadStatus.queued)
                            IconButton(
                              key: ValueKey('download-pause-${task.id}'),
                              tooltip: l10n.actionPause,
                              onPressed: () => ref
                                  .read(downloadsListProvider.notifier)
                                  .pause(task.id),
                              icon: Icon(
                                Icons.pause_rounded,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              padding: EdgeInsets.zero,
                            )
                          else if (status == DownloadStatus.paused)
                            IconButton(
                              key: ValueKey('download-resume-${task.id}'),
                              tooltip: l10n.actionResume,
                              onPressed: () => ref
                                  .read(downloadsListProvider.notifier)
                                  .resume(task.id),
                              icon: Icon(
                                Icons.play_arrow_rounded,
                                color: colorScheme.primary,
                                size: 22,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              padding: EdgeInsets.zero,
                            )
                          else if (status == DownloadStatus.failed)
                            IconButton(
                              key: ValueKey('download-retry-${task.id}'),
                              tooltip: l10n.actionRetry,
                              onPressed: () => ref
                                  .read(downloadsListProvider.notifier)
                                  .resume(task.id),
                              icon: Icon(
                                Icons.refresh_rounded,
                                color: colorScheme.error,
                                size: 20,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              padding: EdgeInsets.zero,
                            ),
                          PopupMenuButton<String>(
                            key: ValueKey('download-menu-${task.id}'),
                            tooltip: l10n.filesFileOptions(task.title),
                            icon: Icon(
                              Icons.more_horiz,
                              color: colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            onSelected: (action) async {
                              final notifier = ref.read(
                                downloadsListProvider.notifier,
                              );
                              switch (action) {
                                case 'open':
                                  await _openFile(context, task);
                                  break;
                                case 'share':
                                  await _shareTask(context, task);
                                  break;
                                case 'pause':
                                  await notifier.pause(task.id);
                                  break;
                                case 'resume':
                                  await notifier.resume(task.id);
                                  break;
                                case 'remove':
                                  await _confirmDiscard(context, ref, task);
                                  break;
                              }
                            },
                            itemBuilder: (_) => [
                              if (isCompleted) ...[
                                PopupMenuItem(
                                  value: 'open',
                                  child: Text(
                                    task.mediaType == DownloadMediaType.image
                                        ? l10n.filesActionViewImage
                                        : l10n.actionOpen,
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'share',
                                  child: Text(l10n.actionShare),
                                ),
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text(l10n.downloadsClearTaskRecord),
                                ),
                              ] else ...[
                                if (status == DownloadStatus.running ||
                                    status == DownloadStatus.starting ||
                                    status == DownloadStatus.queued)
                                  PopupMenuItem(
                                    value: 'pause',
                                    child: Text(l10n.actionPause),
                                  )
                                else if (status == DownloadStatus.paused)
                                  PopupMenuItem(
                                    value: 'resume',
                                    child: Text(l10n.actionResume),
                                  )
                                else if (status == DownloadStatus.failed)
                                  PopupMenuItem(
                                    value: 'resume',
                                    child: Text(l10n.actionRetry),
                                  ),
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text(l10n.downloadsCancelTask),
                                ),
                              ],
                            ],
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
                                      size: 14,
                                      color: VidKitColors.success,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _formatBytes(task.totalBytes.value),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color:
                                                colorScheme.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                    ),
                                  ],
                                );
                              }

                              var speedStr = speed;
                              var etaStr = '';
                              if (speed.contains(' • ')) {
                                final parts = speed.split(' • ');
                                speedStr = parts[0];
                                if (parts.length > 1) etaStr = parts[1].trim();
                              } else if (speed.isEmpty && isRunning) {
                                speedStr = l10n.downloadsStarting;
                              }

                              final (
                                String statusLabel,
                                Color statusColor,
                                String trailingLabel,
                                bool showBar,
                                Color barColor,
                              ) = switch (status) {
                                DownloadStatus.paused => (
                                  l10n.downloadsPausedProgress(
                                    progress.round(),
                                  ),
                                  colorScheme.onSurfaceVariant,
                                  '',
                                  progress > 0,
                                  colorScheme.onSurfaceVariant,
                                ),
                                DownloadStatus.failed => (
                                  (task.errorMessage ?? '').trim().isNotEmpty
                                      ? l10n.downloadsFailedDetail(
                                          task.errorMessage!.trim(),
                                        )
                                      : l10n.downloadsFailed,
                                  colorScheme.error,
                                  '',
                                  progress > 0,
                                  colorScheme.error,
                                ),
                                DownloadStatus.converting => (
                                  speedStr.isNotEmpty
                                      ? speedStr
                                      : l10n.downloadsConverting,
                                  colorScheme.primary,
                                  '${progress.round()}%',
                                  true,
                                  colorScheme.primary,
                                ),
                                DownloadStatus.publishing => (
                                  l10n.downloadsPublishing,
                                  colorScheme.primary,
                                  '${progress.round()}%',
                                  true,
                                  colorScheme.primary,
                                ),
                                DownloadStatus.starting => (
                                  l10n.downloadsStarting,
                                  colorScheme.primary,
                                  '',
                                  true,
                                  colorScheme.primary,
                                ),
                                DownloadStatus.queued => (
                                  task.isWaitingForWifi
                                      ? l10n.downloadsWaitingWifi
                                      : l10n.downloadsWaiting,
                                  colorScheme.onSurfaceVariant,
                                  '',
                                  false,
                                  colorScheme.primary,
                                ),
                                DownloadStatus.running => (
                                  speedStr,
                                  colorScheme.primary,
                                  etaStr.isEmpty
                                      ? '${progress.round()}%'
                                      : '${progress.round()}% • $etaStr',
                                  true,
                                  colorScheme.primary,
                                ),
                                DownloadStatus.completed => (
                                  l10n.downloadsCompleted,
                                  VidKitColors.success,
                                  '',
                                  false,
                                  VidKitColors.success,
                                ),
                                DownloadStatus.deleting => (
                                  l10n.downloadsCancelTask,
                                  colorScheme.error,
                                  '',
                                  false,
                                  colorScheme.error,
                                ),
                                DownloadStatus.ready => (
                                  l10n.downloadsWaiting,
                                  colorScheme.onSurfaceVariant,
                                  '',
                                  false,
                                  colorScheme.primary,
                                ),
                              };

                              return Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          statusLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: statusColor,
                                          ),
                                        ),
                                      ),
                                      if (trailingLabel.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          trailingLabel,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (showBar) ...[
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
                                            color: barColor,
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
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
          ),
        );
      },
    );
  }
}

