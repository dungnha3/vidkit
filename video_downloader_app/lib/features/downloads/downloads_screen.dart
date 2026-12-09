import 'package:video_downloader_app/widgets/no_ads_button.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/social_features_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

part 'download_item.dart';

enum DownloadFilter { all, video, audio, image }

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
    _adService.addAdAuthorizationListener(_onAdAuthorizationChanged);
    _adService.loadInterstitialAd();
    _loadBannerAd();
  }

  void _onAdAuthorizationChanged() {
    if (!mounted) return;
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription) ||
        !_adService.adsMayBeRequested) {
      if (_bannerAd != null || _isBannerAdLoaded) {
        _bannerAd?.dispose();
        setState(() {
          _bannerAd = null;
          _isBannerAdLoaded = false;
        });
      }
    } else if (_bannerAd == null) {
      _loadBannerAd();
    }
  }

  void _loadBannerAd() {
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription)) return;

    _adService.loadBannerAd(
      owner: 'downloads',
      adSize: AdSize.banner,
      onAdLoaded: (ad, generation) {
        final currentSubscription =
            mounted ? ref.read(subscriptionProvider) : null;
        if (!mounted ||
            currentSubscription == null ||
            !FeatureGate.showBannerAds(currentSubscription) ||
            !_adService.isAdGenerationAuthorized(generation)) {
          ad.dispose();
          return;
        }
        _bannerAd?.dispose();
        setState(() {
          _bannerAd = ad;
          _isBannerAdLoaded = true;
        });
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
        debugPrint('Banner ad failed to load: $error');
      },
    );
  }

  Future<void> _clearCompletedDownloads() async {
    final l10n = AppLocalizations.of(context)!;
    final result =
        await ref.read(downloadsListProvider.notifier).clearCompleted();
    if (!mounted) return;
    if (result.clearedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.downloadsClearedCompletedMessage(result.clearedCount),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _adService.removeAdAuthorizationListener(_onAdAuthorizationChanged);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SubscriptionState>(subscriptionProvider, (_, next) {
      final shouldShow = FeatureGate.showBannerAds(next);
      if (!shouldShow && (_bannerAd != null || _isBannerAdLoaded)) {
        _bannerAd?.dispose();
        setState(() {
          _bannerAd = null;
          _isBannerAdLoaded = false;
        });
      } else if (shouldShow && _bannerAd == null) {
        _loadBannerAd();
      }
    });

    final downloads = ref.watch(downloadsListProvider);
    final subscription = ref.watch(subscriptionProvider);
    final l10n = AppLocalizations.of(context)!;
    final showAds = FeatureGate.showBannerAds(subscription);
    final colorScheme = Theme.of(context).colorScheme;

    // Filter tasks using their canonical persisted mediaType.
    final filteredDownloads = downloads.where((d) {
      return switch (_filterType) {
        DownloadFilter.all => true,
        DownloadFilter.audio => d.mediaType == DownloadMediaType.audio,
        DownloadFilter.video => d.mediaType == DownloadMediaType.video,
        DownloadFilter.image => d.mediaType == DownloadMediaType.image,
      };
    }).toList();

    final queued = downloads
        .where((d) => d.status.value == DownloadStatus.queued)
        .length;
    final completedTotal = downloads
        .where((d) => d.status.value == DownloadStatus.completed)
        .length;
    final failedTotal = downloads
        .where((d) => d.status.value == DownloadStatus.failed)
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
          l10n.navDownloads,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        actions: [
          const NoAdsButton(),
          PopupMenuButton<DownloadFilter>(
            key: const ValueKey('downloads-filter-button'),
            tooltip: l10n.filesFilterTooltip,
            icon: Icon(Icons.filter_list, color: colorScheme.onSurfaceVariant),
            onSelected: (filter) {
              setState(() {
                _filterType = filter;
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                key: const ValueKey('downloads-filter-all'),
                value: DownloadFilter.all,
                child: Text(l10n.filesFilterAll),
              ),
              PopupMenuItem(
                key: const ValueKey('downloads-filter-video'),
                value: DownloadFilter.video,
                child: Text(l10n.filesFilterVideo),
              ),
              PopupMenuItem(
                key: const ValueKey('downloads-filter-audio'),
                value: DownloadFilter.audio,
                child: Text(l10n.filesFilterAudio),
              ),
              PopupMenuItem(
                key: const ValueKey('downloads-filter-image'),
                value: DownloadFilter.image,
                child: Text(l10n.filesFilterImage),
              ),
            ],
          ),
          IconButton(
            tooltip: l10n.filesMoreOptions,
            icon: Icon(Icons.more_horiz, color: colorScheme.onSurfaceVariant),
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                builder: (sheetContext) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (completedTotal > 0)
                        ListTile(
                          leading: const Icon(Icons.clear_all),
                          title: Text(l10n.downloadsClearCompletedAction),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _clearCompletedDownloads();
                          },
                        ),
                      if (failedTotal > 0)
                        ListTile(
                          leading: const Icon(Icons.refresh),
                          title: Text(l10n.actionRetry),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            ref
                                .read(downloadsListProvider.notifier)
                                .retryAllFailed();
                          },
                        ),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: Text(l10n.filesSettings),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          Navigator.pushNamed(context, '/settings');
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: _buildQuickActionCard(
                    icon: Icons.assignment_outlined,
                    title: l10n.clipboardTitle,
                    sub: l10n.clipboardSub,
                    onTap: () async {
                      final text = (await ClipboardService.getClipboardText())
                          ?.trim();
                      final hasUrl =
                          text != null &&
                          text.isNotEmpty &&
                          ClipboardService.hasVideoUrl(text) &&
                          !LegalComplianceService.instance
                              .shouldBlockNavigation(text);
                      if (!context.mounted) return;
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
                    icon: hasRunning
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                    title: hasRunning ? l10n.pauseAll : l10n.resumeAll,
                    sub: l10n.queuedTasks(queued),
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
                  colors: [VidKitColors.navy, VidKitColors.navyRaised],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(UiRadius.card),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.electric_bolt_rounded,
                    color: VidKitColors.pro,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.settingsUpgradeProDescription,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/subscription'),
                    style: FilledButton.styleFrom(
                      backgroundColor: VidKitColors.pro,
                      foregroundColor: VidKitColors.ink,
                      minimumSize: const Size(48, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(UiRadius.control),
                      ),
                    ),
                    child: Text(
                      l10n.settingsUpgradeProTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: filteredDownloads.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(
                                alpha: 0.35,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colorScheme.primary.withValues(
                                  alpha: 0.25,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.cloud_download_outlined,
                              size: 56,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            downloads.isNotEmpty
                                ? l10n.filesFilteredEmpty(
                                    switch (_filterType) {
                                      DownloadFilter.audio =>
                                        l10n.filesFilterAudioName,
                                      DownloadFilter.image =>
                                        l10n.filesFilterImageName,
                                      _ => l10n.filesFilterVideoName,
                                    },
                                  )
                                : l10n.downloadsEmpty,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          if (downloads.isEmpty) ...[
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                l10n.downloadsEmptyDesc,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (downloads.isNotEmpty)
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _filterType = DownloadFilter.all;
                                });
                              },
                              child: Text(l10n.filesShowAll),
                            )
                          else
                            FilledButton.icon(
                              onPressed: () {
                                ref.read(tabIndexProvider.notifier).setIndex(0);
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(
                                    context,
                                  ).popUntil((route) => route.isFirst);
                                }
                              },
                              icon: const Icon(Icons.public, size: 18),
                              label: Text(l10n.guideBrowseAction),
                            ),
                        ],
                      ),
                    ),
                  )
                : Builder(
                    builder: (context) {
                      final activeDownloads = filteredDownloads
                          .where(
                            (d) => d.status.value != DownloadStatus.completed,
                          )
                          .toList();
                      final completedDownloads = filteredDownloads
                          .where(
                            (d) => d.status.value == DownloadStatus.completed,
                          )
                          .toList();

                      final listItems = <dynamic>[];
                      if (activeDownloads.isNotEmpty) {
                        listItems.add({
                          'title': l10n.downloadsActive,
                          'count': activeDownloads.length,
                          'isCompletedSection': false,
                        });
                        listItems.addAll(activeDownloads);
                      }
                      if (completedDownloads.isNotEmpty) {
                        if (listItems.isNotEmpty) listItems.add('DIVIDER');
                        listItems.add({
                          'title': l10n.downloadsDoneTitle,
                          'count': completedDownloads.length,
                          'isCompletedSection': true,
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
                              showClearAction:
                                  item['isCompletedSection'] == true,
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
    required IconData icon,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(UiRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(UiRadius.card),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UiRadius.card),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: colorScheme.primary, size: 22),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sub,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String label,
    int count, {
    bool showClearAction = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showClearAction)
            Wrap(
              spacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  key: const ValueKey('downloads-open-library-action'),
                  onPressed: () {
                    ref.read(tabIndexProvider.notifier).setIndex(2);
                  },
                  icon: const Icon(Icons.video_library_outlined, size: 16),
                  label: Text(l10n.downloadsOpenLibraryAction),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(48, 40),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('downloads-clear-completed-button'),
                  onPressed: _clearCompletedDownloads,
                  icon: const Icon(Icons.clear_all, size: 16),
                  label: Text(l10n.downloadsClearCompletedAction),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(48, 40),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
