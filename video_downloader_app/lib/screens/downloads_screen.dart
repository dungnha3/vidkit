import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../widgets/feedback_dialog.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../providers/app_providers.dart';
import '../providers/subscription_provider.dart';
import '../services/ad_service.dart';
import '../services/feature_gate.dart';
import '../services/vault_service.dart';
import '../widgets/micro_animations.dart';
import 'player_screen.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../services/clipboard_service.dart';
import '../providers/tabs_provider.dart';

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
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tải xuống', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            if (queued > 0)
              Text(
                '$running đang tải • $queued đang chờ',
                style: const TextStyle(fontSize: 12, color: Color(0xFFA8B0BA)),
              ),
          ],
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 1,
        actions: [
          if (downloads.isNotEmpty) ...[
            IconButton(
              icon: Icon(Icons.pause_circle_outline, color: hasRunning ? Colors.white : Colors.white24, size: 20),
              onPressed: hasRunning ? () => ref.read(downloadsListProvider.notifier).pauseAll() : null,
              tooltip: 'Tạm dừng tất cả',
            ),
            IconButton(
              icon: Icon(Icons.play_circle_outline, color: hasPausedOrFailed ? Colors.white : Colors.white24, size: 20),
              onPressed: hasPausedOrFailed ? () => ref.read(downloadsListProvider.notifier).resumeAll() : null,
              tooltip: 'Tiếp tục tất cả',
            ),
          ],
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 20),
            onPressed: () => FeedbackDialog.show(context),
            tooltip: 'Phản hồi',
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick action bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF111827),
              border: Border(bottom: BorderSide(color: Color(0xFF1F2937), width: 1)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  _buildQuickActionChip(
                    context,
                    icon: Icons.content_paste_go,
                    label: 'Tải từ Clipboard',
                    enabled: true,
                    onTap: () async {
                      final text = await ClipboardService.getClipboardText();
                      final hasUrl = text != null && ClipboardService.hasVideoUrl(text);
                      Navigator.pushNamed(
                        context,
                        '/paste-download',
                        arguments: hasUrl ? text : null,
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildQuickActionChip(
                    context,
                    icon: Icons.play_arrow,
                    label: 'Tiếp tục tất cả',
                    enabled: hasPausedOrFailed,
                    onTap: () => ref.read(downloadsListProvider.notifier).resumeAll(),
                  ),
                  const SizedBox(width: 8),
                  _buildQuickActionChip(
                    context,
                    icon: Icons.pause,
                    label: 'Tạm dừng tất cả',
                    enabled: hasRunning,
                    onTap: () => ref.read(downloadsListProvider.notifier).pauseAll(),
                  ),
                ],
              ),
            ),
          ),

          // IMPROVED: Queue info banner
          if (queued > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFF06B6D4), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tải tối đa 3 video cùng lúc. $queued video đang chờ...',
                      style: const TextStyle(color: Color(0xFFA8B0BA), fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          
          Expanded(
            child: downloads.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.download_done_rounded, size: 64, color: Color(0xFF6B7280)),
                        SizedBox(height: 16),
                        const Text('Chưa có video nào đang tải', style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 16)),
                        const Text('Các tiến trình tải video của bạn sẽ xuất hiện tại đây.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: downloads.length,
                    itemBuilder: (context, index) {
                      return _DownloadItem(task: downloads[index]);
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

  Widget _buildQuickActionChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFF1E293B) : const Color(0xFF151B2C).withOpacity(0.5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? const Color(0xFF293244) : Colors.white12, 
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon, 
              size: 16, 
              color: enabled ? const Color(0xFF06B6D4) : Colors.white30,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: enabled ? Colors.white : Colors.white30,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadItem extends ConsumerWidget {
  final DownloadTask task;

  const _DownloadItem({required this.task});
  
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
        return const BouncyCheckmark(size: 24, color: Color(0xFF22C55E));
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
              content: Text('Đã di chuyển video vào Vault thành công!'),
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

  Widget _buildQuickAction(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0F19),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF06B6D4)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<DownloadStatus>(
      valueListenable: task.status,
      builder: (context, status, _) {
        final isCompleted = status == DownloadStatus.completed;
        final isQueued = status == DownloadStatus.queued;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B).withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isQueued 
                  ? const Color(0xFFF59E0B).withOpacity(0.5) 
                  : Colors.white.withOpacity(0.06),
              width: isQueued ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0F19),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.05),
                    width: 1,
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
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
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
                                  backgroundColor: const Color(0xFF0B0F19),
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
                                            () => _openFile(context, task)
                                          ),
                                          const SizedBox(width: 8),
                                          _buildQuickAction(
                                            context, 
                                            Icons.share_rounded, 
                                            'Chia sẻ', 
                                            () => _shareFile(context, task)
                                          ),
                                          const SizedBox(width: 8),
                                          _buildQuickAction(
                                            context, 
                                            Icons.lock_outline, 
                                            'Bảo mật', 
                                            () => _moveToVault(context, ref, task)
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
    );
  }
}
