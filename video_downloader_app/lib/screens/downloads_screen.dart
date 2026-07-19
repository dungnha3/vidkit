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

    // Register the "show interstitial on download complete" listener ONCE.
    ref.listenManual<List<DownloadTask>>(downloadsListProvider, (previous, next) {
      // Find tasks that just completed
      for (final task in next) {
        final prevTask = previous?.firstWhere((p) => p.id == task.id);
        if (task.status.value == DownloadStatus.completed && prevTask?.status.value != DownloadStatus.completed) {
          final subscription = ref.read(subscriptionProvider);
          if (FeatureGate.showAds(subscription)) {
            _adService.showInterstitialAd();
          }
        }
      }
    });
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: AdService.bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isBannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('BannerAd failed to load: \');
          ad.dispose();
          setState(() {
            _isBannerAdLoaded = false;
          });
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch the list of tasks. This will only rebuild when tasks are added/removed.
    final downloads = ref.watch(downloadsListProvider); 
    final subscription = ref.watch(subscriptionProvider);
    final showAds = FeatureGate.showAds(subscription);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Downloads',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: downloads.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.download_done, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No downloads yet',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: downloads.length,
                    itemBuilder: (context, index) {
                      // Each item in the list is now a _DownloadItem widget.
                      // This widget will listen to its own task's notifiers,
                      // preventing the entire list from rebuilding.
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

// FIXED: Extracted into a dedicated widget to isolate rebuilds.
class _DownloadItem extends StatelessWidget {
  final DownloadTask task;

  const _DownloadItem({required this.task});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final onSurfaceColor = isLight ? Colors.black87 : const Color(0xFFF9FAFB);

    // This widget listens to the notifiers inside the DownloadTask.
    // Only this small widget will rebuild on progress/status change.
    return ValueListenableBuilder<DownloadStatus>(
      valueListenable: task.status,
      builder: (context, status, _) {
        final isRunning = status == DownloadStatus.running;
        final isCompleted = status == DownloadStatus.completed;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isLight ? Colors.white : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            boxShadow: isLight
                ? [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 5,
                    )
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: isLight ? Colors.grey[200] : const Color(0xFF293244),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: isCompleted
                    ? const BouncyCheckmark(size: 32)
                    : const Icon(Icons.movie, color: Colors.grey),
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
                        color: onSurfaceColor,
                      ),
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
                                backgroundColor: isLight ? Colors.grey[300] : const Color(0xFF293244),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isCompleted ? Colors.green : const Color(0xFF06B6D4),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            ValueListenableBuilder<String>(
                              valueListenable: task.speed,
                              builder: (context, speed, _) {
                                final sizeStr = isCompleted ? "Completed" : "\%";
                                return Text(
                                  isRunning ? "Speed: \" : sizeStr,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF),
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
            ],
          ),
        );
      },
    );
  }
}
