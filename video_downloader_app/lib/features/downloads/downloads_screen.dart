import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/widgets/micro_animations.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  late final AdService _adService;

  @override
  void initState() {
    super.initState();
    _adService = ref.read(adServiceProvider);
    _adService.loadInterstitialAd();
    _loadBannerAd();

    ref.listenManual<List<DownloadTask>>(downloadsListProvider, (previous, next) {
      for (final task in next) {
        final prevTask = previous?.firstWhere((p) => p.id == task.id, orElse: () => task);
        if (task.status.value == DownloadStatus.completed && (prevTask?.status.value ?? DownloadStatus.queued) != DownloadStatus.completed) {
          final subscription = ref.read(subscriptionProvider);
          if (FeatureGate.showAds(subscription)) {
            _adService.showInterstitialAd(subscription: subscription);
          }
        }
      }
    });
  }

  void _loadBannerAd() {
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription)) return;

    _adService.loadBannerAd(
      adSize: AdSize.banner,
      onAdLoaded: (ad) {
        if (mounted) {
          setState(() {
            _bannerAd = ad as BannerAd;
            _isBannerAdLoaded = true;
          });
        }
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
        debugPrint('Banner ad failed to load: $error');
      },
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final downloads = ref.watch(downloadsListProvider);
    final subscription = ref.watch(subscriptionProvider);
    final showAds = FeatureGate.showAds(subscription);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? Colors.white : Colors.black87;

    // IMPROVED: Separate downloads by status
    final running = downloads.where((d) => 
      d.status.value == DownloadStatus.running || 
      d.status.value == DownloadStatus.starting
    ).length;
    final queued = downloads.where((d) => d.status.value == DownloadStatus.queued).length;

    // Check active states for Resume All / Pause All
    final hasPausedOrFailed = downloads.any((d) =>
      d.status.value == DownloadStatus.paused ||
      d.status.value == DownloadStatus.failed
    );
    final hasRunning = downloads.any((d) =>
      d.status.value == DownloadStatus.running ||
      d.status.value == DownloadStatus.starting ||
      d.status.value == DownloadStatus.queued
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.navDownloads,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: onSurfaceColor, letterSpacing: -0.5),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () => ref.read(tabIndexProvider.notifier).setIndex(0),
            child: Text(
              AppLocalizations.of(context)!.navBrowser,
              style: TextStyle(
                color: Color(0xFFA9BBFF),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Quick actions grid matching Figma (Clipboard and Pause/Resume All)
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 20),
            child: Row(
              children: [
                Expanded(
                  child: _buildQuickActionCard(
                    isDark: isDark,
                    icon: Icons.assignment_outlined,
                    title: AppLocalizations.of(context)!.clipboardTitle,
                    sub: AppLocalizations.of(context)!.clipboardSub,
                    onTap: () async {
                      final text = await ClipboardService.getClipboardText();
                      final hasUrl = text != null && text.isNotEmpty && ClipboardService.hasVideoUrl(text);
                      Navigator.pushNamed(
                        context,
                        '/paste-download',
                        arguments: hasUrl ? text : null,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickActionCard(
                    isDark: isDark,
                    icon: Icons.pause_circle_outline,
                    title: hasRunning ? AppLocalizations.of(context)!.pauseAll : AppLocalizations.of(context)!.resumeAll,
                    sub: AppLocalizations.of(context)!.queuedTasks(queued),
                    onTap: () {
                      if (hasRunning) {
                        ref.read(downloadsListProvider.notifier).pauseAll();
                      } else {
                        ref.read(downloadsListProvider.notifier).resumeAll();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          // Main list container
          Expanded(
            child: downloads.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: const Color(0xFFA9BBFF).withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFA9BBFF).withValues(alpha: 0.15),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.cloud_download_outlined,
                            size: 64,
                            color: Color(0xFFA9BBFF),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          AppLocalizations.of(context)!.downloadsEmpty,
                          style: TextStyle(
                            color: onSurfaceColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            'Các video bạn tải từ trình duyệt sẽ xuất hiện và được quản lý tại đây.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF717182),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Builder(
                    builder: (context) {
                      final activeDownloads = downloads.where((d) => d.status.value != DownloadStatus.completed).toList();
                      final completedDownloads = downloads.where((d) => d.status.value == DownloadStatus.completed).toList();
                      
                      final listItems = <dynamic>[];
                      if (activeDownloads.isNotEmpty) {
                        listItems.add({'title': 'ĐANG TẢI', 'count': activeDownloads.length});
                        listItems.addAll(activeDownloads);
                      }
                      if (completedDownloads.isNotEmpty) {
                        listItems.add({'title': 'HOÀN TẤT', 'count': completedDownloads.length});
                        listItems.addAll(completedDownloads);
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.only(bottom: 110, left: 20, right: 20),
                        itemCount: listItems.length,
                        itemBuilder: (context, index) {
                          final item = listItems[index];
                          if (item is Map) {
                            return _buildSectionHeader(item['title'] as String, item['count'] as int);
                          } else if (item is DownloadTask) {
                            return _DownloadItem(task: item);
                          }
                          return const SizedBox.shrink();
                        },
                      );
                    },
                  ),
          ),
          if (showAds && _isBannerAdLoaded && _bannerAd != null)
            Container(
              alignment: Alignment.center,
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required bool isDark,
    required IconData icon,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF101722) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: const Color(0xFFA9BBFF),
              size: 20,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sub,
              style: TextStyle(
                color: isDark ? const Color(0xFF717182) : Colors.grey[600],
                fontSize: 9,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'monospace',
              color: Color(0xFF717182),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF1B2230),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Color(0xFF717182),
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadItem extends ConsumerWidget {

  const _DownloadItem({required this.task});
  final DownloadTask task;
  
  // IMPROVED: Helper to get icon, color, and text based on status
  Widget _buildStatusIcon(DownloadStatus status) {
    switch (status) {
      case DownloadStatus.queued:
        return const Icon(Icons.schedule, color: Color(0xFFF59E0B), size: 24);
      case DownloadStatus.starting:
        return const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
        );
      case DownloadStatus.running:
        return const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
        );
      case DownloadStatus.completed:
        return const BouncyCheckmark();
      case DownloadStatus.failed:
        return const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 24);
      case DownloadStatus.paused:
        return const Icon(Icons.pause_circle_filled_rounded, color: Color(0xFFA8B0BA), size: 24);
      default:
        return const Icon(Icons.hourglass_empty_rounded, color: Color(0xFFA8B0BA), size: 24);
    }
  }

  String _getStatusText(DownloadStatus status, double progress, String speed) {
    switch (status) {
      case DownloadStatus.queued:
        return 'Đang chờ... (Tải tối đa 3 video cùng lúc)';
      case DownloadStatus.starting:
        return 'Đang bắt đầu...';
      case DownloadStatus.running:
        return 'Tốc độ: $speed';
      case DownloadStatus.completed:
        return 'Hoàn thành';
      case DownloadStatus.failed:
        return 'Lỗi: $speed'; // speed field contains error message
      case DownloadStatus.paused:
        return 'Đã tạm dừng (${progress.toStringAsFixed(0)}%)';
      default:
        return 'Đang chờ...';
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
          builder: (_) => PlayerScreen(
            filePath: file.path,
            title: task.title,
          ),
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

  Future<void> _moveToVault(BuildContext context, WidgetRef ref, DownloadTask task) async {
    final file = await _getFile(task);
    if (await file.exists()) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B30))),
      );
      try {
        await VaultService.moveToVault(file);
        ref.read(downloadsListProvider.notifier).remove(task.id);
        
        if (context.mounted) {
          Navigator.of(context).pop(); // dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã di chuyển video vào Thư mục bảo mật thành công!'),
              backgroundColor: Color(0xFF22C55E),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.of(context).pop(); // dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi di chuyển: $e')),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy tệp tin video gốc.')),
      );
    }
  }

  Widget _buildQuickAction(BuildContext context, IconData icon, String label, VoidCallback onTap, bool isDark) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0B0F19) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF06B6D4)),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 10, color: isDark ? Colors.white70 : Colors.black87)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              color: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.8) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isQueued 
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.5) 
                    : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05)),
                width: isQueued ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.transparent,
                    ),
                  ),
                  child: const Icon(Icons.movie, color: Color(0xFF06B6D4), size: 28),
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
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<double>(
                        valueListenable: task.progress,
                        builder: (context, progress, _) {
                          return Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isQueued)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress / 100,
                                    backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF3F4F6),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      isCompleted ? const Color(0xFF22C55E) : const Color(0xFF06B6D4),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              ValueListenableBuilder<String>(
                                valueListenable: task.speed,
                                builder: (context, speed, _) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _getStatusText(status, progress, speed),
                                        style: TextStyle(
                                          fontSize: 11, 
                                          color: isQueued ? const Color(0xFFF59E0B) : const Color(0xFFA8B0BA),
                                        ),
                                      ),
                                      if (isCompleted) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            _buildQuickAction(
                                              context, 
                                              Icons.play_arrow_rounded, 
                                              'Xem', 
                                              () => _openFile(context, task),
                                              isDark
                                            ),
                                            const SizedBox(width: 8),
                                            _buildQuickAction(
                                              context, 
                                              Icons.share_rounded, 
                                              'Chia sẻ', 
                                              () => _shareFile(context, task),
                                              isDark
                                            ),
                                            const SizedBox(width: 8),
                                            _buildQuickAction(
                                              context, 
                                              Icons.lock_outline, 
                                              'Bảo mật', 
                                              () => _moveToVault(context, ref, task),
                                              isDark
                                            ),
                                          ],
                                        ),
                                      ] else if (status == DownloadStatus.failed) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            _buildQuickAction(
                                              context, 
                                              Icons.refresh_rounded, 
                                              'Thử lại', 
                                              () => ref.read(downloadsListProvider.notifier).resume(task.id),
                                              isDark
                                            ),
                                            const SizedBox(width: 8),
                                            _buildQuickAction(
                                              context, 
                                              Icons.delete_outline_rounded, 
                                              'Xóa', 
                                              () => ref.read(downloadsListProvider.notifier).remove(task.id),
                                              isDark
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
                  child: _buildStatusIcon(status),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
