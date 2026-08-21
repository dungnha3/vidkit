import 'package:video_downloader_app/widgets/no_ads_button.dart';
import 'dart:io';

import 'package:flutter/material.dart';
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
    final onSurfaceColor = Theme.of(context).colorScheme.primary;

    // IMPROVED: Separate downloads by status

    // Apply filter
    final filteredDownloads = downloads.where((d) {
      if (_filterType == DownloadFilter.all) return true;
      final isAudio = d.url.toLowerCase().contains('.mp3') || (d.filePath ?? "").toLowerCase().endsWith('.mp3');
      if (_filterType == DownloadFilter.audio) return isAudio;
      if (_filterType == DownloadFilter.video) return !isAudio;
      return true;
    }).toList();

    final queued = downloads.where((d) => d.status.value == DownloadStatus.queued).length;

    // Check active states for Resume All / Pause All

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
                  const Icon(Icons.electric_bolt_rounded, color: Color(0xFFF59E0B), size: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)?.downloadsProTip ?? 'Tip: Upgrade to Pro to boost download speed up to 8x!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/subscription'),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text('Xem ngay', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),

          // Main list container
          Expanded(
            child: filteredDownloads.isEmpty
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
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            AppLocalizations.of(context)?.downloadsEmptyDesc ?? 'Videos you download from the browser will appear and be managed here.',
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
                            Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                          },
                          icon: const Icon(Icons.public, size: 18),
                          label: const Text('Duyệt Web & Tải Video Ngay', style: TextStyle(fontWeight: FontWeight.bold)),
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
                        listItems.add({'title': AppLocalizations.of(context)?.downloadsActive ?? 'DOWNLOADING', 'count': activeDownloads.length});
                        listItems.addAll(activeDownloads);
                      }
                      if (completedDownloads.isNotEmpty) {
                        if (listItems.isNotEmpty) listItems.add('DIVIDER');
                        listItems.add({'title': AppLocalizations.of(context)?.downloadsDoneTitle ?? 'COMPLETED', 'count': completedDownloads.length});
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
          child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary),
        );
      case DownloadStatus.running:
        return SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary),
        );
      case DownloadStatus.completed:
        return const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 24);
      case DownloadStatus.failed:
        return const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 24);
      case DownloadStatus.paused:
        return const Icon(Icons.pause_circle_filled_rounded, color: Color(0xFFA8B0BA), size: 24);
      default:
        return const Icon(Icons.hourglass_empty_rounded, color: Color(0xFFA8B0BA), size: 24);
    }
  }

  Widget _buildStatusWidget(BuildContext context, DownloadStatus status, double progress, String speed, bool isQueued) {
    switch (status) {
      case DownloadStatus.queued:
      case DownloadStatus.starting:
        if (isQueued) {
          return Text(AppLocalizations.of(context)?.downloadsWaitingMax ?? 'Waiting... (Max 3 concurrent downloads)', style: const TextStyle(fontSize: 11, color: Color(0xFFF59E0B)));
        } else {
          return Text(AppLocalizations.of(context)?.downloadsStarting ?? 'Starting...', style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)));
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
              style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA), fontFamily: 'Manrope'),
              children: [
                const TextSpan(text: 'Tốc độ: '),
                TextSpan(text: sParts[0].trim(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                const TextSpan(text: ' + ', style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold)),
                TextSpan(text: sParts[1].trim(), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFF59E0B))),
              ]
            )
          );
        } else {
          speedWidget = Text('Tốc độ: $speedStr', style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            speedWidget,
            if (etaStr.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(etaStr, style: const TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
            ]
          ],
        );
      case DownloadStatus.completed:
        return const Text('Hoàn thành', style: TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)));
      case DownloadStatus.failed:
        return Text('Lỗi: $speed', style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444)));
      case DownloadStatus.paused:
        return Text('Đã tạm dừng (${progress.toStringAsFixed(0)}%)', style: const TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)));
      default:
        return const Text('Đang chờ...', style: TextStyle(fontSize: 11, color: Color(0xFFA8B0BA)));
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
            Icon(icon, size: 12, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 10, color: isDark ? Colors.white70 : Colors.black87)),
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
                  child: Icon(Icons.movie, color: Theme.of(context).colorScheme.primary, size: 28),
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
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(context).colorScheme.primary),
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
                                          ? const Color(0xFF22C55E).withValues(alpha: 0.4) 
                                          : Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: progress / 100,
                                      backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF3F4F6),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        isCompleted ? const Color(0xFF22C55E) : Theme.of(context).colorScheme.primary,
                                      ),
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
                                      _buildStatusWidget(context, status, progress, speed, isQueued),

                                      if (status == DownloadStatus.running && !subscription.isPro) ...[
                                        const SizedBox(height: 8),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.pushNamed(context, '/subscription');
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                                              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.bolt, color: Color(0xFFF59E0B), size: 14),
                                                const SizedBox(width: 4),
                                                const Text(
                                                  'Tăng tốc x8 với PRO',
                                                  style: TextStyle(color: Color(0xFFF59E0B), fontSize: 10, fontWeight: FontWeight.bold),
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
