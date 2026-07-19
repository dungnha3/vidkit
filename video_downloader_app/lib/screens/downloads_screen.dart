import '../services/default_browser_service.dart';
import '../services/settings_service.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/feedback_dialog.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/app_providers.dart';
import '../providers/subscription_provider.dart';
import '../services/ad_service.dart';
import '../services/feature_gate.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../widgets/micro_animations.dart';
import '../services/thumbnail_service.dart';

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
            _adService.showInterstitialAd();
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

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Downloads', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            if (queued > 0)
              Text(
                '$running downloading • $queued waiting',
                style: const TextStyle(fontSize: 12, color: Color(0xFFA8B0BA)),
              ),
          ],
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 20),
            onPressed: () => FeedbackDialog.show(context),
            tooltip: 'Phản hồi',
          ),
        ],
      ),
      body: Column(
        children: [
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
                        Text('No downloads yet', style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 16)),
                        Text('Your downloaded videos will appear here.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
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
}

class _DownloadItem extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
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
                            // IMPROVED: Hide progress bar for queued items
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
                                return Text(
                                  _getStatusText(status, progress, speed),
                                  style: TextStyle(
                                    fontSize: 11, 
                                    color: isQueued ? const Color(0xFFF59E0B) : const Color(0xFFA8B0BA),
                                  ),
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
              // IMPROVED: Add animated status icon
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
