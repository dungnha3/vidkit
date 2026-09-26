import 'package:video_downloader_app/widgets/no_ads_button.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/widgets/flat_ui.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

part 'download_item.dart';

enum DownloadFilter { all, video, audio }

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  BannerAd? _bannerAd;
  DownloadFilter _filterType = DownloadFilter.all;

  bool _isBannerAdLoaded = false;
  late final AdService _adService;

  @override
  void initState() {
    super.initState();
    _adService = ref.read(adServiceProvider);
    _adService.loadInterstitialAd();
    _loadBannerAd();

    ref.listenManual<List<DownloadTask>>(downloadsListProvider, (
      previous,
      next,
    ) {
      for (final task in next) {
        final prevTask = previous?.firstWhere(
          (p) => p.id == task.id,
          orElse: () => task,
        );
        if (task.status.value == DownloadStatus.completed &&
            (prevTask?.status.value ?? DownloadStatus.queued) !=
                DownloadStatus.completed) {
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
      owner: 'downloads',
      adSize: AdSize.banner,
      onAdLoaded: (ad, generation) {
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
    final onSurfaceColor = Theme.of(context).colorScheme.primary;

    // IMPROVED: Separate downloads by status

    // Apply filter
    final filteredDownloads = downloads.where((d) {
      if (_filterType == DownloadFilter.all) return true;
      final isAudio =
          d.url.toLowerCase().contains('.mp3') ||
          (d.filePath ?? "").toLowerCase().endsWith('.mp3');
      if (_filterType == DownloadFilter.audio) return isAudio;
      if (_filterType == DownloadFilter.video) return !isAudio;
      return true;
    }).toList();

    final queued = downloads
        .where((d) => d.status.value == DownloadStatus.queued)
        .length;

    // Check active states for Resume All / Pause All

    final hasRunning = downloads.any(
      (d) =>
          d.status.value == DownloadStatus.running ||
          d.status.value == DownloadStatus.starting ||
          d.status.value == DownloadStatus.queued,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.navDownloads,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: onSurfaceColor,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ??
            Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          const NoAdsButton(),
          PopupMenuButton<DownloadFilter>(
            icon: Icon(Icons.filter_list, color: onSurfaceColor),
            onSelected: (filter) {
              setState(() {
                _filterType = filter;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: DownloadFilter.all,
                child: Text('Tất cả'),
              ),
              const PopupMenuItem(
                value: DownloadFilter.video,
                child: Text('Video'),
              ),
              const PopupMenuItem(
                value: DownloadFilter.audio,
                child: Text('Âm thanh (MP3)'),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.menu, color: onSurfaceColor),
            onPressed: () {
              // Show menu
              showModalBottomSheet(
                context: context,
                builder: (context) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.settings),
                        title: const Text('Cài đặt'),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/settings');
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Quick actions grid matching Figma (Clipboard and Pause/Resume All)
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            padding: const EdgeInsets.only(
              left: 20,
              right: 20,
              top: 12,
              bottom: 20,
            ),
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
                      final hasUrl =
                          text != null &&
                          text.isNotEmpty &&
                          ClipboardService.hasVideoUrl(text);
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
                    title: hasRunning
                        ? AppLocalizations.of(context)!.pauseAll
                        : AppLocalizations.of(context)!.resumeAll,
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

          if (!subscription.isPro && hasRunning)
            Container(
              margin: const EdgeInsets.only(left: 20, right: 20, bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2C3E50), Color(0xFF3498DB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.electric_bolt_rounded,
                    color: Color(0xFFF59E0B),
                    size: 24,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)?.settingsUpgradeProDescription ??
                          'Tip: Upgrade to Pro to boost download speed up to 8x!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/subscription'),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text(
                      'Xem ngay',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Main list container
          Expanded(
            child: filteredDownloads.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFA9BBFF,
                            ).withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(
                                0xFFA9BBFF,
                              ).withValues(alpha: 0.15),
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
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            AppLocalizations.of(context)?.downloadsEmptyDesc ??
                                'Videos you download from the browser will appear and be managed here.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF717182),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00B074),
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            elevation: 2,
                          ),
                          onPressed: () {
                            Navigator.of(
                              context,
                            ).pushNamedAndRemoveUntil('/', (route) => false);
                          },
                          icon: const Icon(Icons.public, size: 18),
                          label: const Text(
                            'Duyệt Web & Tải Video Ngay',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      ),
                    ),
                  )
                : Builder(
                    builder: (context) {
                      final activeDownloads = downloads
                          .where(
                            (d) => d.status.value != DownloadStatus.completed,
                          )
                          .toList();
                      final completedDownloads = downloads
                          .where(
                            (d) => d.status.value == DownloadStatus.completed,
                          )
                          .toList();

                      final listItems = <dynamic>[];
                      if (activeDownloads.isNotEmpty) {
                        listItems.add({
                          'title':
                              AppLocalizations.of(context)?.downloadsActive ??
                              'DOWNLOADING',
                          'count': activeDownloads.length,
                        });
                        listItems.addAll(activeDownloads);
                      }
                      if (completedDownloads.isNotEmpty) {
                        if (listItems.isNotEmpty) listItems.add('DIVIDER');
                        listItems.add({
                          'title':
                              AppLocalizations.of(
                                context,
                              )?.downloadsDoneTitle ??
                              'COMPLETED',
                          'count': completedDownloads.length,
                        });
                        listItems.addAll(completedDownloads);
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.only(
                          bottom: 110,
                          left: 20,
                          right: 20,
                        ),
                        itemCount: listItems.length,
                        itemBuilder: (context, index) {
                          final item = listItems[index];
                          if (item is Map) {
                            return _buildSectionHeader(
                              item['title'] as String,
                              item['count'] as int,
                            );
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
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFFA9BBFF), size: 20),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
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
