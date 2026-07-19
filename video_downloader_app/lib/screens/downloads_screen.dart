import '../services/default_browser_service.dart';
import '../services/settings_service.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        if (task.status.value == DownloadStatus.completed && prevTask.status.value != DownloadStatus.completed) {
          final subscription = ref.read(subscriptionProvider);
          if (FeatureGate.showAds(subscription)) {
            _adService.showInterstitialAd();
          }
        }
      }
    });
  }

  void _loadBannerAd() {
    // Logic to load banner ad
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

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Downloads', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 1,
      ),
      body: Column(
        children: [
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
  
  // FIXED: Helper to get icon and color based on status
  Widget _buildStatusIcon(DownloadStatus status) {
    switch (status) {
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


  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DownloadStatus>(
      valueListenable: task.status,
      builder: (context, status, _) {
        final isCompleted = status == DownloadStatus.completed;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF293244),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.movie, color: Colors.grey),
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
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress / 100,
                                backgroundColor: const Color(0xFF293244),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isCompleted ? const Color(0xFF22C55E) : const Color(0xFF06B6D4),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            ValueListenableBuilder<String>(
                              valueListenable: task.speed,
                              builder: (context, speed, _) {
                                final sizeStr = isCompleted ? "Completed" : "\%";
                                return Text(
                                  status == DownloadStatus.running ? "Speed: \" : sizeStr,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)),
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
              // FIXED: Add animated status icon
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

