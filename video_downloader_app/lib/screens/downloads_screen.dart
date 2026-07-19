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
    // This must not live in build() — build re-runs on every change, which
    // would stack duplicate listeners and fire multiple interstitials for a
    // single completed download.
    ref.listenManual<List<DownloadTask>>(downloadsListProvider, (previous, next) {
      final newlyCompleted = next.where((task) {
        final prevTask = previous?.firstWhere((p) => p.id == task.id, orElse: () => task);
        return task.status == 'completed' && prevTask?.status != 'completed';
      });

      if (newlyCompleted.isEmpty) return;

      // Re-read subscription at fire time so the ad gate reflects the
      // current Pro/Free state rather than whatever it was at registration.
      final subscription = ref.read(subscriptionProvider);
      if (FeatureGate.showAds(subscription)) {
        _adService.showInterstitialAd();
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
          debugPrint('BannerAd failed to load: $err');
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
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_download_outlined, size: 64, color: Colors.grey[700]),
                        const SizedBox(height: 16),
                        Text(
                          'No downloads yet',
                          style: TextStyle(color: Colors.grey[400], fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Files you download will appear here',
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: downloads.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final d = downloads[i];
                      final isRunning = d.status == 'running';
                      final isCompleted = d.status == 'completed';

                      // Estimate size display if running
                      final sizeStr = isCompleted ? "Completed" : "${d.progress.toStringAsFixed(0)}% • Estimating...";

                      return Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? const Color(0xFF1E293B) 
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? const Color(0xFF293244) 
                                : const Color(0xFFE5E7EB),
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Dynamic Thumbnail Preview
                              FutureBuilder<String>(
                                future: getExternalStorageDirectory().then((appDir) =>
                                    ThumbnailService.getThumbnailPath('${appDir!.path}/${d.title}')),
                                builder: (ctx, snapshot) {
                                  final hasThumb = snapshot.hasData && File(snapshot.data!).existsSync();
                                  return Container(
                                    width: 80,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).brightness == Brightness.dark
                                          ? const Color(0xFF151B2C)
                                          : const Color(0xFFE5E7EB),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: hasThumb
                                          ? Image.file(File(snapshot.data!), fit: BoxFit.cover)
                                          : Icon(
                                              isCompleted ? Icons.video_library : Icons.movie_creation_outlined,
                                              color: isCompleted ? const Color(0xFF06B6D4) : Colors.grey[500],
                                              size: 24,
                                            ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 12),
                              // Details Column
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Theme.of(context).brightness == Brightness.dark 
                                            ? const Color(0xFFF9FAFB) 
                                            : Colors.black87,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          isRunning ? "Tốc độ: ${d.speed}" : sizeStr,
                                          style: const TextStyle(
                                            color: Color(0xFF9CA3AF),
                                            fontSize: 12,
                                          ),
                                        ),
                                        if (isRunning) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF06B6D4).withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'HD',
                                              style: TextStyle(
                                                color: Color(0xFF06B6D4),
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ]
                                      ],
                                    ),
                                    if (isRunning) ...[
                                      const SizedBox(height: 8),
                                      LinearProgressIndicator(
                                        value: (d.progress / 100).clamp(0.0, 1.0),
                                        color: const Color(0xFF06B6D4),
                                        backgroundColor: const Color(0xFF293244),
                                        borderRadius: BorderRadius.circular(2),
                                        minHeight: 4,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Actions Column
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (isCompleted)
                                    const BouncyCheckmark(size: 22)
                                  else if (isRunning)
                                    const Icon(Icons.downloading, color: Color(0xFF06B6D4), size: 22)
                                  else
                                    const Icon(Icons.hourglass_empty, color: Colors.grey, size: 20),
                                  const SizedBox(height: 4),
                                  // Globe icon button to navigate back to web page
                                  IconButton(
                                    icon: const Icon(Icons.public, size: 18, color: Color(0xFF9CA3AF)),
                                    onPressed: () {
                                      final webController = ref.read(webViewControllerProvider);
                                      if (webController != null) {
                                        webController.loadUrl(urlRequest: URLRequest(url: WebUri(d.url)));
                                        ref.read(tabIndexProvider.notifier).setIndex(0); // Go to browser
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('No active browser session found')),
                                        );
                                      }
                                    },
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Open in Browser',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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
}
