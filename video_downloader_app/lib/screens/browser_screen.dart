import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/providers/history_provider.dart';
import '../config/app_config.dart';
import '../providers/app_providers.dart';
import '../services/adblock_manager.dart';
import '../services/backend_api.dart';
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

class _BrowserScreenState extends ConsumerState<BrowserScreen> with SingleTickerProviderStateMixin {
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

  // For immersive scrolling
  late AnimationController _toolbarAnimationController;
  bool _isScrollingDown = false;

  @override
  void initState() {
    super.initState();

    _toolbarAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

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
    _backendExtractTimer?.cancel();
    _toolbarAnimationController.dispose();
    super.dispose();
  }

  // ... (keep all other methods like _startDownload, _onDownloadPressed, etc.)
  Future<void> _startDownload(String url, String filename) async {
    final taskId = DateTime.now().millisecondsSinceEpoch.toString();
    ref.read(downloadsListProvider.notifier).add(DownloadTask(
      id: taskId, url: url, title: filename
    ));
    _channel.invokeMethod('startDownload', {'url': url, 'filename': filename});
  }

  Future<void> _onDownloadPressed(String url, String filename) async {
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
        _showQualityPicker();
        return;
      }
    }

    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    final isLarge = path.endsWith('.m3u8') || path.endsWith('.mp4') || path.endsWith('.webm');
    if (isLarge) {
      final granted = await BatteryService.showBatteryDialog(context);
      if (!granted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Downloads may be interrupted due to battery optimization.')),
        );
      }
    }
    _startDownload(url, filename);
  }
  
  bool _isHighQualityMedia(String url) {
    return url.contains('.m3u8') || url.contains('1080') || url.contains('1440') || url.contains('2160');
  }

  void _showQualityPicker() {
      // Logic for showing quality picker
  }

  Future<void> _tryBackendExtract(String pageUrl) async {
    if (_backendExtractAttempted) return;
    _backendExtractAttempted = true;
    final detected = ref.read(detectedMediaProvider);
    if (detected.isNotEmpty) return;

    final result = await _backendApi.extract(pageUrl);

    if (result.formats != null && result.formats!.isNotEmpty) {
      for (final fmt in result.formats!) {
        ref.read(detectedMediaProvider.notifier).add(fmt.url);
      }
    } else if (result.jobId != null) {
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

        if (pollResult.jobId == null) {
          return;
        }
      }
    }
  }

  Future<void> _onGrabPressed() async {
      // Logic for grabber
  }

  void _onSearch(String value) {
    String targetUrl = value.trim();
    if (targetUrl.isEmpty) return;

    if (targetUrl == '1234' || targetUrl == 'chrome://pro') {
      final current = ref.read(chameleonModeProvider);
      ref.read(chameleonModeProvider.notifier).toggle(!current);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chameleon Mode ')),
      );
      return;
    }

    if (!targetUrl.startsWith('http://') && !targetUrl.startsWith('https://')) {
      if (targetUrl.contains('.') && !targetUrl.contains(' ')) {
        targetUrl = 'https://';
      } else {
        targetUrl = 'https://www.google.com/search?q=';
      }
    }
    _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(targetUrl)),
    );
  }


  @override
  Widget build(BuildContext context) {
    final activeTabId = ref.watch(activeTabIdProvider);
    final isWebViewActive = activeTabId != null && ref.watch(tabsProvider.select((tabs) => tabs.firstWhere((t) => t.id == activeTabId).url != 'about:blank'));
    final isLight = Theme.of(context).brightness == Brightness.light;
    final onSurfaceColor = isLight ? Colors.black87 : const Color(0xFFF9FAFB);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      // FIXED: Use AnimatedBuilder for smooth toolbar animation
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: AnimatedBuilder(
          animation: _toolbarAnimationController,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, -56 * _toolbarAnimationController.value),
              child: child,
            );
          },
          child: _buildAppBar(onSurfaceColor, isLight),
        ),
      ),
      body: Stack(
        children: [
          // FIXED: Show bookmarks/history only when WebView is not active
          if (!isWebViewActive)
            const _HomePageContent(),

          // WebView Area
          Opacity(
            opacity: isWebViewActive ? 1.0 : 0.0,
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri('about:blank')),
              onWebViewCreated: (controller) {
                // This controller is now managed by TabsProvider
              },
              onLoadStart: (controller, url) {
                setState(() {
                  _isLoading = true;
                  _urlController.text = url?.toString() ?? '';
                });
              },
              onLoadStop: (controller, url) async {
                setState(() {
                  _isLoading = false;
                });
                _canGoBack = await controller.canGoBack();
                _canGoForward = await controller.canGoForward();
                _pageTitle = await controller.getTitle() ?? '';
                if(mounted) setState((){});

                final currentUrl = url.toString();
                if (currentUrl != 'about:blank') {
                  ref.read(historyProvider.notifier).add(
                        _pageTitle.isNotEmpty ? _pageTitle : currentUrl,
                        currentUrl,
                      );
                }

                _backendExtractTimer?.cancel();
                _backendExtractTimer = Timer(const Duration(milliseconds: AppConfig.backendExtractDelayMs), () {
                  if (ref.read(detectedMediaProvider).isEmpty) {
                    _tryBackendExtract(currentUrl);
                  }
                });
              },
              onProgressChanged: (controller, progress) {
                if (progress == 100) {
                  setState(() => _isLoading = false);
                }
              },
              // FIXED: Immersive scrolling logic
              onScrollChanged: (controller, x, y) {
                if (y > 100 && !_isScrollingDown) {
                  setState(() => _isScrollingDown = true);
                  _toolbarAnimationController.forward();
                } else if (y < 100 && _isScrollingDown) {
                  setState(() => _isScrollingDown = false);
                  _toolbarAnimationController.reverse();
                }
              },
              shouldInterceptRequest: (controller, request) async {
                final url = request.url.toString();
                if (url.contains('.m3u8') || (request.headers?['Content-Type']?.contains('video') ?? false)) {
                  ref.read(detectedMediaProvider.notifier).add(url);
                }
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }

  // Helper to build AppBar
  AppBar _buildAppBar(Color onSurfaceColor, bool isLight) {
    return AppBar(
      backgroundColor: const Color(0xFF151B2C),
      elevation: 1,
      shadowColor: Colors.black.withOpacity(0.5),
      leading: IconButton(
        icon: Icon(Icons.home, color: onSurfaceColor),
        onPressed: () {
          // Reset to home page (deactivate webview)
          final activeId = ref.read(activeTabIdProvider);
          if (activeId != null) {
            ref.read(tabsProvider.notifier).updateUrl(activeId, 'about:blank');
          }
        },
      ),
      title: TextField(
        controller: _urlController,
        onSubmitted: _onSearch,
        decoration: InputDecoration(
          hintText: 'Search or Type URL',
          border: InputBorder.none,
          hintStyle: TextStyle(color: Colors.grey[500]),
        ),
        style: TextStyle(color: onSurfaceColor, fontSize: 14),
      ),
      actions: [
        IconButton(
          icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.refresh, color: onSurfaceColor),
          onPressed: () => _webViewController?.reload(),
        ),
        // ... other actions
      ],
    );
  }
}


// FIXED: New widget for the home page content
class _HomePageContent extends ConsumerWidget {
  const _HomePageContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(bookmarksProvider);
    final history = ref.watch(historyProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader('Bookmarks', () {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookmarksScreen()));
        }),
        const SizedBox(height: 8),
        if (bookmarks.isEmpty)
          const Text('No bookmarks yet.', style: TextStyle(color: Colors.grey)),
        if (bookmarks.isNotEmpty)
          _buildLinkGrid(bookmarks.take(4).toList()),
        
        const SizedBox(height: 24),

        _buildSectionHeader('Recent History', () {
           Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
        }),
        const SizedBox(height: 8),
        if (history.isEmpty)
          const Text('Your browsing history is empty.', style: TextStyle(color: Colors.grey)),
        if (history.isNotEmpty)
          ...history.take(5).map((item) => _buildHistoryItem(item)),
      ],
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        TextButton(onPressed: onViewAll, child: const Text('View All')),
      ],
    );
  }

  Widget _buildLinkGrid(List<Bookmark> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Column(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFF1E293B),
              child: Text(item.title.isNotEmpty ? item.title[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 24)),
            ),
            const SizedBox(height: 8),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        );
      },
    );
  }

  Widget _buildHistoryItem(HistoryItem item) {
    return ListTile(
      leading: const Icon(Icons.history, color: Colors.grey),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
      subtitle: Text(item.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey)),
      contentPadding: EdgeInsets.zero,
    );
  }
}
