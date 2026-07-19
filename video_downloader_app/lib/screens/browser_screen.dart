import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../providers/app_providers.dart';
import '../services/adblock_manager.dart';
import '../services/backend_api.dart';
import '../providers/history_provider.dart';
import '../providers/bookmarks_provider.dart';
import '../services/battery_service.dart';
import '../services/batch_grabber.dart';
import '../services/feature_gate.dart';
import '../providers/subscription_provider.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import '../widgets/batch_download_sheet.dart';
import '../widgets/micro_animations.dart';
import 'history_screen.dart';
import 'bookmarks_screen.dart';
import 'subscription_screen.dart';
import '../providers/tabs_provider.dart';
import '../models/tab_instance.dart';
import '../services/thumbnail_service.dart';

class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  static const _channel = MethodChannel('com.example.video_downloader_app/download');
  static const _progressChannel = EventChannel('com.example.video_downloader_app/progress');

  InAppWebViewController? _webViewController;
  final _urlController = TextEditingController();
  StreamSubscription? _progressSubscription;
  Timer? _backendExtractTimer; // Debounce timer for backend extraction
  final BackendApiService _backendApi = BackendApiService();
  late final AdService _adService;
  bool _backendExtractAttempted = false;

  bool _canGoBack = false;
  bool _canGoForward = false;
  bool _isLoading = false;
  bool _isDesktopMode = false;
  String _pageTitle = '';
  bool _showTabSwitcher = false;

  bool isBlockedDomain(String url) {
    // Placeholder implementation
    return false;
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final tabs = ref.read(tabsProvider);
      if (tabs.isEmpty) {
        ref.read(tabsProvider.notifier).addTab();
      }
    });
    _adService = ref.read(adServiceProvider);
    _adService.loadRewardedAd();
    _progressSubscription = _progressChannel.receiveBroadcastStream().listen((data) {
      if (data is Map) {
        final progress = (data['progress'] as num?)?.toDouble() ?? 0;
        final status = data['status'] as String? ?? '';
        final speed = data['speed'] as String? ?? '0 KB/s';
        ref.read(downloadProvider.notifier).update(progress, status, speed);
        // Also update the downloads list (latest task gets progress)
        final tasks = ref.read(downloadsListProvider);
        if (tasks.isNotEmpty) {
          final last = tasks.last;
          if (progress >= 100) {
            ref.read(downloadsListProvider.notifier).markComplete(last.id);
            if (status.startsWith('Saved: ')) {
              final path = status.replaceFirst('Saved: ', '');
              ThumbnailService.generateThumbnail(path);
            }
          } else {
            ref.read(downloadsListProvider.notifier).updateProgress(last.id, progress, speed);
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _progressSubscription?.cancel();
    super.dispose();
  }

  void _startDownload(String url, String filename) {
    final taskId = DateTime.now().millisecondsSinceEpoch.toString();
    ref.read(downloadsListProvider.notifier).add(DownloadTask(
      id: taskId, url: url, title: filename, progress: 0, status: 'starting',
    ));
    _channel.invokeMethod('startDownload', {'url': url, 'filename': filename});
  }

  Future<void> _onDownloadPressed(String url, String filename) async {
    // Feature gate: Free users (no Pro, no rewarded unlock) are limited to
    // 720p. High-quality streaming media (HLS/.m3u8, which commonly carries
    // up to 4K adaptive streams) requires the unlock â€” otherwise the
    // monetization strategy is bypassed entirely. This is the actual
    // enforcement of FeatureGate.maxQuality at the download entry point.
    if (_isHighQualityMedia(url)) {
      final subscription = ref.read(subscriptionProvider);
      if (!subscription.isPro && !subscription.hasRewardedUnlock) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('4K/HD streaming is a Pro feature. Watch an ad or go Pro to unlock.'),
            backgroundColor: Color(0xFFF59E0B),
          ),
        );
        _showQualityPicker(context); // Re-open so they can pick "Watch Ad"
        return;
      }
    }

    // Show battery dialog for files that might be large (estimated >10MB)
    // The actual check happens for downloads â€” .m3u8 and unknown size trigger dialog
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    final isLarge = path.endsWith('.m3u8') || path.endsWith('.mp4') || path.endsWith('.webm');
    if (isLarge) {
      final granted = await BatteryService.showBatteryDialog(context);
      if (!granted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Battery optimization may interrupt large downloads'),
            backgroundColor: Color(0xFFF59E0B),
          ),
        );
      }
    }
    _startDownload(url, filename);
  }

  /// Heuristic: high-quality media that Free users must unlock to download.
  /// HLS adaptive streams (.m3u8) routinely carry up to 4K renditions, so they
  /// are gated. Progressive formats (.mp4/.webm) are treated as basic quality.
  bool _isHighQualityMedia(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    return path.endsWith('.m3u8');
  }

  Future<void> _tryBackendExtract(String pageUrl) async {
    if (_backendExtractAttempted) return;
    _backendExtractAttempted = true;

    final detected = ref.read(detectedMediaProvider);
    if (detected.isNotEmpty) return; // already found media via interception

    final result = await _backendApi.extract(pageUrl, referer: pageUrl);

    if (result.formats != null && result.formats!.isNotEmpty) {
      for (final fmt in result.formats!) {
        ref.read(detectedMediaProvider.notifier).add(fmt.url);
      }
      return;
    }

    if (result.jobId != null) {
      // Poll for async result
      final start = DateTime.now();
      while (DateTime.now().difference(start).inMilliseconds < AppConfig.maxPollTimeMs) {
        await Future.delayed(const Duration(milliseconds: AppConfig.pollIntervalMs));
        final pollResult = await _backendApi.pollResult(result.jobId!);
        if (pollResult.formats != null && pollResult.formats!.isNotEmpty) {
          for (final fmt in pollResult.formats!) {
            ref.read(detectedMediaProvider.notifier).add(fmt.url);
          }
          return;
        }
        if (pollResult.formats != null && pollResult.formats!.isNotEmpty) {
            for (final fmt in pollResult.formats!) {
              ref.read(detectedMediaProvider.notifier).add(fmt.url);
            }
            return; // Success, stop polling
          }

          if (pollResult.jobId == null) {
            // Job failed or completed without formats
            return;
          }
      }
    }
  }

  Future<void> _onGrabPressed() async {
    if (!FeatureGate.canUseBatchGrab(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Batch Grabber is a Pro feature')),
      );
      return;
    }
    final controller = _webViewController;
    if (controller == null) return;
    List<MediaItem> items;
    try {
      items = await BatchGrabber.scanPage(controller);
    } catch (_) {
      items = [];
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      builder: (_) => BatchDownloadSheet(
        items: items,
        onDownload: (selected) {
          for (final item in selected) {
            final filename = item.url.isNotEmpty
                ? item.url
                : Uri.decodeComponent(item.url.split('/').last);
            _startDownload(item.url, filename);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${selected.length} downloads queued')),
          );
        },
      ),
    );
  }

  void _loadUrl(String value) {
    String targetUrl = value.trim();
    if (targetUrl.isEmpty) return;

    // Secret trigger to toggle Pro Mode / Chameleon UI
    if (targetUrl == '1234' || targetUrl == 'chrome://pro') {
      final current = ref.read(chameleonModeProvider);
      ref.read(chameleonModeProvider.notifier).toggle(!current);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(current ? 'Decoy Mode activated' : 'Pro Mode activated'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      _urlController.clear();
      return;
    }

    if (!targetUrl.startsWith('http://') && !targetUrl.startsWith('https://')) {
      if (targetUrl.contains('.') && !targetUrl.contains(' ')) {
        targetUrl = 'https://$targetUrl';
      } else {
        targetUrl = 'https://www.google.com/search?q=${Uri.encodeComponent(targetUrl)}';
      }
    }
    _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(targetUrl)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detectedMedia = ref.watch(detectedMediaProvider);
    final downloadState = ref.watch(downloadProvider);
    final isProMode = ref.watch(chameleonModeProvider);
    final tabs = ref.watch(tabsProvider);
    final activeTabId = ref.watch(activeTabIdProvider);

    ref.listen<String?>(activeTabIdProvider, (prev, next) {
      if (next != null) {
        final currentTabs = ref.read(tabsProvider);
        final activeTab = currentTabs.firstWhere((t) => t.id == next, orElse: () => currentTabs.first);
        _webViewController = activeTab.controller;
        if (activeTab.controller != null) {
          ref.read(webViewControllerProvider.notifier).setController(activeTab.controller!);
        }
        _urlController.text = activeTab.url;
        _pageTitle = activeTab.title;
        if (activeTab.controller != null) {
          activeTab.controller!.canGoBack().then((can) => setState(() => _canGoBack = can));
          activeTab.controller!.canGoForward().then((can) => setState(() => _canGoForward = can));
        }
      }
    });

    final activeIndex = tabs.indexWhere((t) => t.id == activeTabId);
    final showIndex = activeIndex >= 0 ? activeIndex : 0;

    final onSurfaceColor = Theme.of(context).colorScheme.onSurface;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 84,
        leading: Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_back,
                size: 20,
                color: _canGoBack 
                    ? onSurfaceColor 
                    : (isLight ? Colors.grey[300] : Colors.grey[700]),
              ),
              onPressed: _canGoBack
                  ? () => _webViewController?.goBack()
                  : null,
            ),
            GestureDetector(
              onLongPress: () {
                final current = ref.read(chameleonModeProvider);
                ref.read(chameleonModeProvider.notifier).toggle(!current);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(current ? 'Decoy Mode activated' : 'Pro Mode activated'),
                    backgroundColor: const Color(0xFF10B981),
                  ),
                );
              },
              child: IconButton(
                icon: Icon(Icons.home, size: 20, color: onSurfaceColor),
                onPressed: () {
                  _webViewController?.loadUrl(
                    urlRequest: URLRequest(url: WebUri('https://www.google.com')),
                  );
                },
              ),
            ),
          ],
        ),
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: isLight ? const Color(0xFFE5E7EB) : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 6),
                child: Icon(Icons.lock, size: 14, color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF)),
              ),
              Expanded(
                child: TextField(
                  controller: _urlController,
                  style: TextStyle(fontSize: 14, color: isLight ? Colors.black87 : Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search or enter URL...',
                    hintStyle: TextStyle(color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF), fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  textInputAction: TextInputAction.go,
                  onSubmitted: _loadUrl,
                ),
              ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
                  ),
                )
              else
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(Icons.refresh, size: 18, color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF)),
                  onPressed: () {
                    _webViewController?.reload();
                  },
                ),
              const SizedBox(width: 8),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.arrow_forward,
              size: 20,
              color: _canGoForward 
                  ? onSurfaceColor 
                  : (isLight ? Colors.grey[300] : Colors.grey[700]),
            ),
            onPressed: _canGoForward
                ? () => _webViewController?.goForward()
                : null,
          ),
          IconButton(
            icon: Icon(Icons.star_border, size: 20, color: onSurfaceColor),
            tooltip: 'Bookmark this page',
            onPressed: () {
              final url = _urlController.text;
              if (url.isNotEmpty) {
                ref.read(bookmarksProvider.notifier).add(
                      _pageTitle.isNotEmpty ? _pageTitle : url,
                      url,
                    );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Bookmarked'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
          GestureDetector(
            onTap: () {
              if (isProMode) {
                if (!FeatureGate.canUseMultiTab(ref.read(subscriptionProvider))) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Multi-tab is locked for Free users')),
                  );
                } else {
                  setState(() {
                    _showTabSwitcher = true;
                  });
                }
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: onSurfaceColor, width: 1.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tabs.length.toString(),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: onSurfaceColor),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, size: 20, color: onSurfaceColor),
            color: isLight ? Colors.white : const Color(0xFF151B2C),
            onSelected: (value) async {
              if (value == 'grab') {
                await _onGrabPressed();
              } else if (value == 'history') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              } else if (value == 'bookmarks') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BookmarksScreen()),
                );
              } else if (value == 'clear') {
                await InAppWebViewController.clearAllCache();
                final cookieManager = CookieManager.instance();
                await cookieManager.deleteAllCookies();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cache & cookies cleared successfully')),
                  );
                }
              } else if (value == 'desktop') {
                setState(() {
                  _isDesktopMode = !_isDesktopMode;
                });
                final desktopUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";
                await _webViewController?.setSettings(
                  settings: InAppWebViewSettings(
                    userAgent: _isDesktopMode ? desktopUA : "",
                    preferredContentMode: _isDesktopMode ? UserPreferredContentMode.DESKTOP : UserPreferredContentMode.MOBILE,
                  ),
                );
                _webViewController?.reload();
              } else if (value == 'pro') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                );
              }
            },
            itemBuilder: (context) => [
              if (isProMode && !ref.watch(subscriptionProvider).isPro)
                const PopupMenuItem(
                  value: 'pro',
                  child: Row(
                    children: [
                      Icon(Icons.star, size: 18, color: Color(0xFFFCD34D)),
                      SizedBox(width: 8),
                      Text('Go Pro', style: TextStyle(color: Color(0xFFFCD34D), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              if (isProMode)
                PopupMenuItem(
                  value: 'grab',
                  child: Row(
                    children: [
                      Icon(Icons.grid_view, size: 18, color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF)),
                      const SizedBox(width: 8),
                      Text('Grab all media', style: TextStyle(color: onSurfaceColor)),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'desktop',
                child: Row(
                  children: [
                    Icon(
                      _isDesktopMode ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 18,
                      color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF),
                    ),
                    const SizedBox(width: 8),
                    Text('Desktop site', style: TextStyle(color: onSurfaceColor)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'history',
                child: Row(
                  children: [
                    Icon(Icons.history, size: 18, color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF)),
                    const SizedBox(width: 8),
                    Text('History', style: TextStyle(color: onSurfaceColor)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'bookmarks',
                child: Row(
                  children: [
                    Icon(Icons.bookmark, size: 18, color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF)),
                    const SizedBox(width: 8),
                    Text('Bookmarks', style: TextStyle(color: onSurfaceColor)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF)),
                    const SizedBox(width: 8),
                    Text('Clear cache', style: TextStyle(color: onSurfaceColor)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: (isProMode && detectedMedia.isNotEmpty)
          ? PulseAnimation(
              child: FloatingActionButton.extended(
                onPressed: () => _showQualityPicker(context),
                icon: const Icon(Icons.download_for_offline),
                label: Text(detectedMedia.length.toString()),
              ),
            )
          : null,
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                flex: 3,
                child: tabs.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : IndexedStack(
                        index: showIndex,
                        children: tabs.map((tab) {
                          return InAppWebView(
                            initialUrlRequest: URLRequest(url: WebUri(tab.url)),
                            initialSettings: InAppWebViewSettings(useShouldInterceptRequest: true),
                            onWebViewCreated: (controller) {
                              ref.read(tabsProvider.notifier).updateController(tab.id, controller);
                              if (tab.id == activeTabId) {
                                _webViewController = controller;
                                ref.read(webViewControllerProvider.notifier).setController(controller);
                              }
                            },
                            onLoadStart: (controller, url) {
                              if (tab.id == activeTabId) {
                                setState(() {
                                  _isLoading = true;
                                });
                              }
                            },
                            onLoadStop: (controller, url) async {
                              if (url != null) {
                                ref.read(tabsProvider.notifier).updateUrl(tab.id, url.toString());
                                final title = await controller.getTitle() ?? url.toString();
                                ref.read(tabsProvider.notifier).updateTitle(tab.id, title);

                                if (tab.id == activeTabId) {
                                  _urlController.text = url.toString();
                                  _backendExtractAttempted = false;
                                  _pageTitle = title;
                                  ref.read(historyProvider.notifier).add(title, url.toString());
                                  Future.delayed(const Duration(seconds: 2), () {
                                    _tryBackendExtract(url.toString());
                                  });
                                }
                              }
                              final canBack = await controller.canGoBack();
                              final canForward = await controller.canGoForward();
                              if (tab.id == activeTabId) {
                                setState(() {
                                  _isLoading = false;
                                  _canGoBack = canBack;
                                  _canGoForward = canForward;
                                });
                              }
                            },
                            shouldInterceptRequest: (controller, request) async {
                              if (AdBlockManager.isBlocked(request.url.toString())) return null;
                              final urlStr = request.url.toString();
                              final isMedia = urlStr.contains('.mp4') ||
                                  urlStr.contains('.webm') ||
                                  urlStr.contains('.m3u8') ||
                                  urlStr.contains('/m3u8') ||
                                  urlStr.contains('video');
                              if (isMedia) {
                                final pageUrl = await controller.getUrl();
                                if (pageUrl != null && !isBlockedDomain(pageUrl.toString())) {
                                  ref.read(detectedMediaProvider.notifier).add(urlStr);
                                }
                              }
                              return null;
                            },
                          );
                        }).toList(),
                      ),
              ),
              if (isProMode && downloadState.status != 'Ready')
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.grey[900],
                  child: Column(
                    children: [
                      Text(downloadState.status, style: const TextStyle(color: Colors.white)),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: (downloadState.progress / 100).clamp(0, 1)),
                    ],
                  ),
                ),
            ],
          ),
          if (_showTabSwitcher)
            _buildTabSwitcherOverlay(context, tabs, activeTabId),
        ],
      ),
    );
  }

  String _extLabel(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (path.endsWith('.m3u8')) return 'M3U8';
    if (path.endsWith('.webm')) return 'WEBM';
    if (path.endsWith('.mp4')) return 'MP4';
    return 'MEDIA';
  }

  Color _badgeColor(String label) {
    switch (label) {
      case 'MP4':   return const Color(0xFF06B6D4); // cyan
      case 'WEBM':  return const Color(0xFF22C55E); // green
      case 'M3U8':  return const Color(0xFFF59E0B); // amber
      default:      return const Color(0xFF9CA3AF); // grey
    }
  }

  void _showQualityPicker(BuildContext context) {
    final mediaUrls = ref.read(detectedMediaProvider);
    if (mediaUrls.isEmpty) return;
    final pageUrl = _urlController.text;
    final domain = Uri.tryParse(mediaUrls.first)?.host ?? '';
    
    final String defaultTitle = _pageTitle.isNotEmpty ? _pageTitle : (pageUrl.isNotEmpty ? pageUrl : domain);
    final sanitizedTitle = defaultTitle.replaceAll(RegExp(r'[^\w\s\.-]'), '_').trim();
    final renameCtrl = TextEditingController(text: sanitizedTitle);

    final subscription = ref.read(subscriptionProvider);
    final canUpgrade = !subscription.isPro && !subscription.hasRewardedUnlock;

    showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF151B2C),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        isScrollControlled: true,
        builder: (ctx) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                // Drag handle
                Center(
                    child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                        color: const Color(0xFF293244),
                        borderRadius: BorderRadius.circular(2),
                    ),
                    ),
                ),
                const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                    'Quality & Format Options',
                    style: TextStyle(
                        color: Color(0xFFF9FAFB),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                    ),
                    ),
                ),
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: TextField(
                    controller: renameCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                        labelText: 'File Name',
                        labelStyle: const TextStyle(color: Color(0xFF06B6D4), fontSize: 13),
                        hintText: 'Enter custom filename...',
                        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                        prefixIcon: const Icon(Icons.edit, color: Color(0xFF9CA3AF), size: 18),
                        enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF293244)),
                        borderRadius: BorderRadius.circular(10),
                        ),
                        focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFFFF3B30)),
                        borderRadius: BorderRadius.circular(10),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    ),
                ),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                    domain,
                    style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                    ),
                ),
                const SizedBox(height: 12),
                Flexible(
                    child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: mediaUrls.length + (canUpgrade ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                        if (canUpgrade && i == 0) {
                        return Material(
                            color: const Color(0xFFF59E0B).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () async {
                                Navigator.of(ctx).pop();
                                // Try to show the rewarded ad. If no ad is ready yet,
                                // surface it to the user instead of silently doing
                                // nothing â€” otherwise the button looks broken.
                                final shown = await _adService.showRewardedAd(
                                onUserEarnedReward: () {
                                    ref.read(subscriptionProvider.notifier).grantRewardedUnlock();
                                },
                                );
                                if (!shown && mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                    content: Text('Ad is still loading â€” please try again in a moment.'),
                                    backgroundColor: Color(0xFFF59E0B),
                                    ),
                                );
                                return;
                                }
                                if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                    content: Text('Unlocked Pro features for this session!'),
                                    backgroundColor: Color(0xFF22C55E),
                                    ),
                                );
                                }
                            },
                            child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                child: Row(
                                children: [
                                    Icon(Icons.star, color: Color(0xFFF59E0B), size: 22),
                                    SizedBox(width: 12),
                                    Expanded(
                                    child: Text(
                                        'Watch Ad for 4K & Vault',
                                        style: TextStyle(color: Color(0xFFFCD34D), fontWeight: FontWeight.bold),
                                    ),
                                    ),
                                    Icon(Icons.ondemand_video, color: Color(0xFFFCD34D), size: 22),
                                ],
                                ),
                            ),
                            ),
                        );
                        }

                        final url = mediaUrls[canUpgrade ? i - 1 : i];
                        final locked = canUpgrade && _isHighQualityMedia(url);
                        return Material(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                            Navigator.of(ctx).pop();
                            _onDownloadPressed(url, renameCtrl.text);
                            },
                            child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                                children: [
                                Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                    color: _badgeColor(_extLabel(url)).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                    _extLabel(url),
                                    style: TextStyle(
                                        color: _badgeColor(_extLabel(url)),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                    ),
                                    ),
                                ),
                                if (locked) ...[
                                const SizedBox(width: 6),
                                Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                    '4K',
                                    style: TextStyle(
                                        color: Color(0xFFF59E0B),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                    ),
                                    ),
                                ),
                                ],
                                const SizedBox(width: 12),
                                Expanded(
                                child: Text(
                                    Uri.decodeComponent(url.split('/').last.split('?').first),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                    color: locked ? const Color(0xFF9CA3AF) : const Color(0xFFF9FAFB),
                                    fontSize: 14,
                                    ),
                                ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                locked ? Icons.lock : Icons.download,
                                color: locked ? const Color(0xFFF59E0B) : const Color(0xFFFF3B30),
                                size: 22,
                                ),
                            ],
                            ),
                        ),
                        ),
                        );
                    },
                    ),
                ),
                ],
            ),
            ),
        ),
    );
  }

  Widget _buildTabSwitcherOverlay(BuildContext context, List<TabInstance> tabs, String? activeTabId) {
    final isDark = ref.watch(chameleonModeProvider);
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;
    final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
    final cardBgColor = isDark ? const Color(0xFF1E293B) : const Color(0xFFF3F4F6);

    return Positioned.fill(
      child: Container(
        color: bgColor,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tabs Manager',
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: onSurfaceColor),
                  onPressed: () {
                    setState(() {
                      _showTabSwitcher = false;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Grid of tabs
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: tabs.length,
                itemBuilder: (ctx, index) {
                  final tab = tabs[index];
                  final isActive = tab.id == activeTabId;
                  return GestureDetector(
                    onTap: () {
                      ref.read(activeTabIdProvider.notifier).setActive(tab.id);
                      setState(() {
                        _showTabSwitcher = false;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: cardBgColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isActive ? const Color(0xFFFF3B30) : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Tab Title & Close button
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tab.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: onSurfaceColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  ref.read(tabsProvider.notifier).closeTab(tab.id);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.3),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.close, size: 14, color: onSurfaceColor),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          // Tab URL
                          Expanded(
                            child: Text(
                              tab.url,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            // Add tab button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF3B30),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () {
                  if (tabs.length >= 8) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Maximum 8 tabs reached. Close some tabs to open a new one.')),
                    );
                    return;
                  }
                  ref.read(tabsProvider.notifier).addTab();
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add),
                    SizedBox(width: 8),
                    Text('New Tab'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


