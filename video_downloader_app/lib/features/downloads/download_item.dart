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
        return const Icon(
          Icons.pause_circle_filled_rounded,
          color: Color(0xFFA8B0BA),
          size: 24,
        );
      default:
        return const Icon(
          Icons.hourglass_empty_rounded,
          color: Color(0xFFA8B0BA),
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
    switch (status) {
      case DownloadStatus.queued:
      case DownloadStatus.starting:
        if (isQueued) {
          return Text(
            AppLocalizations.of(context)?.downloadsWaitingMax ??
                'Waiting... (Max 3 concurrent downloads)',
            style: const TextStyle(fontSize: 11, color: Color(0xFFF59E0B)),
          );
        } else {
          return Text(
            AppLocalizations.of(context)?.downloadsStarting ?? 'Starting...',
            style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)),
          );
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
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFA8B0BA),
                fontFamily: 'Manrope',
              ),
              children: [
                const TextSpan(text: 'Tốc độ: '),
                TextSpan(
                  text: sParts[0].trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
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
            'Tốc độ: $speedStr',
            style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)),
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
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        );
      case DownloadStatus.completed:
        return const Text(
          'Hoàn thành',
          style: TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)),
        );
      case DownloadStatus.failed:
        return Text(
          'Lỗi: $speed',
          style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444)),
        );
      case DownloadStatus.paused:
        return Text(
          'Đã tạm dừng (${progress.toStringAsFixed(0)}%)',
          style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)),
        );
      default:
        return const Text(
          'Đang chờ...',
          style: TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)),
        );
    }
  }

  Future<File> _getFile(DownloadTask task) async {
    Directory dir;
    if (Platform.isAndroid) {
      final extDir = await getExternalStorageDirectory();
      dir = Directory('${extDir!.path}/Downloads');
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    final sanitized = task.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return File('${dir.path}/$sanitized');
  }

  Future<void> _openFile(BuildContext context, DownloadTask task) async {
    final file = await _getFile(task);
    if (await file.exists()) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(filePath: file.path, title: task.title),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy tệp tin video.')),
      );
    }
  }

  Future<void> _shareFile(BuildContext context, DownloadTask task) async {
    final file = await _getFile(task);
    if (await file.exists()) {
      await Share.shareXFiles([XFile(file.path)], text: task.title);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy tệp tin để chia sẻ.')),
      );
    }
  }

  Future<void> _moveToVault(
    BuildContext context,
    WidgetRef ref,
    DownloadTask task,
  ) async {
    final file = await _getFile(task);
    if (await file.exists()) {
      if (!await VaultService.hasPin()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vui lòng thiết lập mã PIN Vault trước.'),
            ),
          );
        }
        return;
      }
      if (!await VaultAccessController.instance.authenticateForOperation(
        context,
        operation: VaultOperation.move,
        title: 'Xác thực di chuyển vào Vault',
        routeName: '/vault/move-auth',
      )) {
        return;
      }
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: Color(0xFFFF3B30)),
        ),
      );
      try {
        await VaultService.moveToVault(file);
        ref.read(downloadsListProvider.notifier).remove(task.id);

        if (context.mounted) {
          Navigator.of(context).pop(); // dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Đã di chuyển video vào Thư mục bảo mật thành công!',
              ),
              backgroundColor: Color(0xFF22C55E),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.of(context).pop(); // dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.fileMoveFailed),
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy tệp tin video gốc.')),
      );
    }
  }

  Widget _buildQuickAction(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
    bool isDark,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0B0F19) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscription = ref.watch(subscriptionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        ref.read(downloadsListProvider.notifier).remove(task.id);
      },
      child: ValueListenableBuilder<DownloadStatus>(
        valueListenable: task.status,
        builder: (context, status, _) {
          final isCompleted = status == DownloadStatus.completed;
          final isQueued = status == DownloadStatus.queued;

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1E293B).withValues(alpha: 0.8)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isQueued
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.05)),
                width: isQueued ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0B0F19)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.transparent,
                    ),
                  ),
                  child: Icon(
                    Icons.movie,
                    color: Theme.of(context).colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<double>(
                        valueListenable: task.progress,
                        builder: (context, progress, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isQueued)
                                Container(
                                  decoration: BoxDecoration(
                                    boxShadow: [
                                      BoxShadow(
                                        color: isCompleted
                                            ? const Color(
                                                0xFF22C55E,
                                              ).withValues(alpha: 0.4)
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withValues(alpha: 0.4),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: progress / 100,
                                      backgroundColor: isDark
                                          ? const Color(0xFF0B0F19)
                                          : const Color(0xFFF3F4F6),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        isCompleted
                                            ? const Color(0xFF22C55E)
                                            : Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              ValueListenableBuilder<String>(
                                valueListenable: task.speed,
                                builder: (context, speed, _) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildStatusWidget(
                                        context,
                                        status,
                                        progress,
                                        speed,
                                        isQueued,
                                      ),

                                      if (status == DownloadStatus.running &&
                                          !subscription.isPro) ...[
                                        const SizedBox(height: 8),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.pushNamed(
                                              context,
                                              '/subscription',
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFFF59E0B,
                                              ).withValues(alpha: 0.15),
                                              border: Border.all(
                                                color: const Color(
                                                  0xFFF59E0B,
                                                ).withValues(alpha: 0.5),
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.bolt,
                                                  color: Color(0xFFF59E0B),
                                                  size: 14,
                                                ),
                                                const SizedBox(width: 4),
                                                const Text(
                                                  'Tăng tốc x8 với PRO',
                                                  style: TextStyle(
                                                    color: Color(0xFFF59E0B),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (isCompleted) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            _buildQuickAction(
                                              context,
                                              Icons.play_arrow_rounded,
                                              'Xem',
                                              () => _openFile(context, task),
                                              isDark,
                                            ),
                                            const SizedBox(width: 8),
                                            _buildQuickAction(
                                              context,
                                              Icons.share_rounded,
                                              'Chia sẻ',
                                              () => _shareFile(context, task),
                                              isDark,
                                            ),
                                            const SizedBox(width: 8),
                                            _buildQuickAction(
                                              context,
                                              Icons.lock_outline,
                                              'Bảo mật',
                                              () => _moveToVault(
                                                context,
                                                ref,
                                                task,
                                              ),
                                              isDark,
                                            ),
                                          ],
                                        ),
                                      ] else if (status ==
                                          DownloadStatus.failed) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            _buildQuickAction(
                                              context,
                                              Icons.refresh_rounded,
                                              'Thử lại',
                                              () => ref
                                                  .read(
                                                    downloadsListProvider
                                                        .notifier,
                                                  )
                                                  .resume(task.id),
                                              isDark,
                                            ),
                                            const SizedBox(width: 8),
                                            _buildQuickAction(
                                              context,
                                              Icons.delete_outline_rounded,
                                              'Xóa',
                                              () => ref
                                                  .read(
                                                    downloadsListProvider
                                                        .notifier,
                                                  )
                                                  .remove(task.id),
                                              isDark,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _buildStatusIcon(context, status),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
