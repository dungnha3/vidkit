import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/providers/app_providers.dart';
import 'package:video_downloader_app/providers/tabs_provider.dart';
import 'package:video_downloader_app/models/tab_instance.dart';
import 'package:video_downloader_app/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import 'package:video_downloader_app/services/suggestion_service.dart';

bool _isAdBlockDisabledForHost(String host, List<String> disabledDomains) {
  host = host.toLowerCase().trim();
  if (host.startsWith('www.')) {
    host = host.substring(4);
  }
  for (var disabled in disabledDomains) {
    var d = disabled.toLowerCase().trim();
    if (d.startsWith('www.')) {
      d = d.substring(4);
    }
    if (host == d || host.endsWith('.$d') || d.endsWith('.$host')) {
      return true;
    }
  }
  return false;
}

// BrowserView - Widget trình duyệt thực tế với InAppWebView
class BrowserView extends ConsumerStatefulWidget {
  final String tabId;
  final String initialUrl;

  const BrowserView({
    super.key,
    required this.tabId,
    required this.initialUrl,
  });

  @override
  ConsumerState<BrowserView> createState() => _BrowserViewState();
}

class _BrowserViewState extends ConsumerState<BrowserView> {
  bool _isLoading = true;
  double _progress = 0;
  final LegalComplianceService _legalService = LegalComplianceService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final adBlockManager = ref.read(adBlockManagerProvider);
      if (!adBlockManager.isInitialized) {
        adBlockManager.initialize();
      }

    });
  }

  void _updateControllerAdBlockSettings(
    InAppWebViewController controller,
    bool isAdBlockGloballyEnabled,
    List<String> disabledDomains,
  ) async {
    final currentUrl = await controller.getUrl();
    final host = currentUrl?.host?.toLowerCase() ?? '';
    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && 
                                   host.isNotEmpty && 
                                   !_isAdBlockDisabledForHost(host, disabledDomains);
                                   
    final popupBlockDisabledDomains = ref.read(popupBlockDisabledDomainsProvider);
    final isPopupBlockActiveForPage = host.isEmpty || !popupBlockDisabledDomains.contains(host);

    final adBlockManager = ref.read(adBlockManagerProvider);
    final blockers = isAdBlockActiveForPage 
        ? [
            if (adBlockManager.getCssContentBlocker() != null)
              adBlockManager.getCssContentBlocker()!
          ]
        : <ContentBlocker>[];

    await controller.setSettings(settings: InAppWebViewSettings(
      contentBlockers: blockers,
      supportMultipleWindows: !isPopupBlockActiveForPage,
      javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
    ));
    
    await controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(adBlockerEnabledProvider, (previous, next) {
      final controller = ref.read(tabsProvider.notifier).getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(controller, next, ref.read(adBlockDisabledDomainsProvider));
      }
    });

    ref.listen<List<String>>(adBlockDisabledDomainsProvider, (previous, next) {
      final controller = ref.read(tabsProvider.notifier).getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(controller, ref.read(adBlockerEnabledProvider), next);
      }
    });

    final tabs = ref.watch(tabsProvider);
    final tab = tabs.firstWhere((t) => t.id == widget.tabId, orElse: () => TabInstance(id: widget.tabId, url: widget.initialUrl));

    if (tab.isSuspended) {
      return Container(
        color: const Color(0xFF0B0F19),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.circle_outlined, size: 64, color: Colors.white24),
              const SizedBox(height: 16),
              const Text(
                'Tab đã tạm dừng để tiết kiệm bộ nhớ',
                style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Chạm để tự động tải lại trang',
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, color: Colors.black, size: 18),
                label: const Text('Tải lại trang', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF06B6D4),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  ref.read(tabsProvider.notifier).restoreTab(widget.tabId);
                },
              ),
            ],
          ),
        ),
      );
    }

    final host = Uri.tryParse(tab.url)?.host?.toLowerCase() ?? '';

    final adBlockManager = ref.watch(adBlockManagerProvider);
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final popupBlockDisabledDomains = ref.watch(popupBlockDisabledDomainsProvider);

    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && 
                                   host.isNotEmpty && 
                                   !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);
                                   
    final isPopupBlockActiveForPage = host.isEmpty || !popupBlockDisabledDomains.contains(host);
    final blockers = isAdBlockActiveForPage 
        ? [
            if (adBlockManager.getCssContentBlocker() != null)
              adBlockManager.getCssContentBlocker()!
          ]
        : <ContentBlocker>[];

    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(widget.initialUrl)),
          initialSettings: InAppWebViewSettings(
            contentBlockers: blockers,
            javaScriptEnabled: true,
            domStorageEnabled: true,
            mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
            allowsInlineMediaPlayback: true,
            mediaPlaybackRequiresUserGesture: false,
            supportMultipleWindows: !isPopupBlockActiveForPage,
            javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
          ),
          onWebViewCreated: (controller) {
            ref.read(tabsProvider.notifier).updateController(widget.tabId, controller);
            
            // Register JS handler for video detection
            controller.addJavaScriptHandler(
              handlerName: 'onVideoDetected',
              callback: (args) {
                if (args.isNotEmpty && args[0] is String) {
                  final videoUrl = args[0] as String;
                  if (videoUrl.isNotEmpty && !videoUrl.startsWith('blob:') && !videoUrl.startsWith('data:')) {
                    _notifyVideoDetected(videoUrl);
                  }
                }
                return null;
              },
            );

            // Also update the global controller if this is the active tab!
            final activeTabId = ref.read(activeTabIdProvider);
            if (widget.tabId == activeTabId) {
              ref.read(webViewControllerProvider.notifier).setController(controller);
            }
          },
          shouldInterceptRequest: (controller, request) async {
            return await _interceptRequest(controller, request);
          },
          onLoadStart: (controller, url) async {
            setState(() {
              _isLoading = true;
              _progress = 0;
            });
            ref.read(tabsProvider.notifier).updateUrl(widget.tabId, url.toString());
            ref.read(tabsProvider.notifier).setLoading(widget.tabId, true);
            
            // CHECK: Block YouTube and restricted domains
            if (url != null && _legalService.shouldBlockNavigation(url.toString())) {
              await controller.stopLoading();
              if (mounted) _legalService.showYouTubeBlockedDialog(context);
            }
          },
          onLoadStop: (controller, url) async {
            setState(() {
              _isLoading = false;
              _progress = 1;
            });
            ref.read(tabsProvider.notifier).setLoading(widget.tabId, false);
            
            // Inject CSS ẩn quảng cáo sau khi load xong
            if (isAdBlockActiveForPage) {
              final adBlockManager = ref.read(adBlockManagerProvider);
              if (adBlockManager.isInitialized) {
                final css = adBlockManager.getAdBlockingCSS();
                if (css.isNotEmpty) {
                  await controller.injectCSSCode(source: css);
                }
              }
            }

            // Inject JS script to monitor video play events and detect elements dynamically
            await controller.evaluateJavascript(source: '''
              (function() {
                function scanVideos() {
                  document.querySelectorAll('video').forEach(function(v) {
                    var src = v.currentSrc || v.src;
                    if (src && !src.startsWith('blob:') && !src.startsWith('data:')) {
                      window.flutter_inappwebview.callHandler('onVideoDetected', src);
                    }
                    
                    if (!v.hasVideoPlayListener) {
                      v.hasVideoPlayListener = true;
                      v.addEventListener('play', function() {
                        var pSrc = v.currentSrc || v.src;
                        if (pSrc && !pSrc.startsWith('blob:') && !pSrc.startsWith('data:')) {
                          window.flutter_inappwebview.callHandler('onVideoDetected', pSrc);
                        }
                      });
                    }
                  });

                  document.querySelectorAll('video source').forEach(function(s) {
                    if (s.src && !s.src.startsWith('blob:') && !s.src.startsWith('data:')) {
                      window.flutter_inappwebview.callHandler('onVideoDetected', s.src);
                    }
                  });

                  document.querySelectorAll('iframe').forEach(function(f) {
                    if (f.src && (f.src.contains('player.vimeo.com') || f.src.contains('youtube.com/embed'))) {
                      window.flutter_inappwebview.callHandler('onVideoDetected', f.src);
                    }
                  });
                }

                scanVideos();

                if (window.videoScanIntervalId) {
                  clearInterval(window.videoScanIntervalId);
                }
                window.videoScanIntervalId = setInterval(scanVideos, 2000);
              })();
            ''');

            
            // Cập nhật title
            final title = await controller.getTitle();
            if (title != null && title.isNotEmpty) {
              ref.read(tabsProvider.notifier).updateTitle(widget.tabId, title);
            }
          },
          onProgressChanged: (controller, progress) {
            setState(() {
              _progress = progress / 100;
            });
          },
          onReceivedError: (controller, request, error) {
            setState(() {
              _isLoading = false;
            });
          },
          shouldOverrideUrlLoading: (controller, navigationAction) async {
            final url = navigationAction.request.url?.toString() ?? '';
            
            // CHECK: Block navigation to restricted domains
            if (_legalService.shouldBlockNavigation(url)) {
              if (mounted) _legalService.showYouTubeBlockedDialog(context);
              return NavigationActionPolicy.CANCEL;
            }
            
            // Kiểm tra chặn navigation đến trang cờ bạc
            if (isAdBlockActiveForPage) {
              final adBlockManager = ref.read(adBlockManagerProvider);
              if (adBlockManager.shouldBlockNavigation(url)) {
                return NavigationActionPolicy.CANCEL;
              }
            }
            
            return NavigationActionPolicy.ALLOW;
          },
        ),
        // Progress indicator
        if (_isLoading)
          LinearProgressIndicator(
            value: _progress,
            backgroundColor: Colors.transparent,
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF06B6D4)),
          ),
      ],
    );
  }

  /// Intercept request để phát hiện video (auto-detect) và chặn quảng cáo hiệu năng cao
  Future<WebResourceResponse?> _interceptRequest(
    InAppWebViewController controller,
    WebResourceRequest request,
  ) async {
    final url = request.url.toString();

    // 1. Kiểm tra chặn quảng cáo ở tầng Dart (Network blocking) để tránh lag
    final isAdBlockGloballyEnabled = ref.read(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.read(adBlockDisabledDomainsProvider);
    
    // Check page domain synchronously from memory (avoiding async bridge call to controller.getUrl() which lags Webview)
    final tabs = ref.read(tabsProvider);
    final tabIndex = tabs.indexWhere((t) => t.id == widget.tabId);
    final pageHost = tabIndex != -1 ? Uri.tryParse(tabs[tabIndex].url)?.host?.toLowerCase() ?? '' : '';
    
    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && 
                                   pageHost.isNotEmpty && 
                                   !_isAdBlockDisabledForHost(pageHost, adBlockDisabledDomains);

    if (isAdBlockActiveForPage) {
      final adBlockManager = ref.read(adBlockManagerProvider);
      if (adBlockManager.shouldBlockRequest(url)) {
        debugPrint('🚫 AdBlock blocked: $url');
        return WebResourceResponse(
          contentType: 'text/plain',
          data: Uint8List.fromList([]),
        );
      }
    }

    final contentType = request.headers?['Content-Type'] ?? '';
    
    // Kiểm tra nếu là video
    final isVideo = _isVideoContent(url, contentType, '');
    
    if (isVideo) {
      // Phát hiện video -> thêm vào detected media provider
      _notifyVideoDetected(request.url.toString());
    }
    
    return null; // null = không intercept, để WebView load bình thường
  }

  bool _isVideoContent(String url, String contentType, String resourceType) {
    // Kiểm tra content type
    if (contentType.startsWith('video/') || contentType.contains('mpeg') || contentType.contains('mp4')) {
      return true;
    }
    
    // Kiểm tra resource type
    if (resourceType == 'media' || resourceType == 'video') {
      return true;
    }
    
    // Kiểm tra URL pattern
    final videoPatterns = [
      r'\.mp4(\?|$)',
      r'\.m3u8(\?|$)',
      r'\.webm(\?|$)',
      r'\.mov(\?|$)',
      r'\.avi(\?|$)',
      r'\.mkv(\?|$)',
      r'googlevideo\.com',
      r'video\.twimg\.com',
      r'fbcdn\.net.*video',
    ];
    
    for (final pattern in videoPatterns) {
      if (RegExp(pattern, caseSensitive: false).hasMatch(url)) {
        return true;
      }
    }
    
    return false;
  }

  void _notifyVideoDetected(String videoUrl) {
    // Connect to detectedMediaProvider so the UI can react
    ref.read(detectedMediaProvider.notifier).add(videoUrl);
    debugPrint('🎬 Video auto-detected: $videoUrl');
  }
}

// BrowserScreen - Màn hình trình duyệt chính với multi-tab support
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  bool _isEditingUrl = false;
  final LegalComplianceService _legalService = LegalComplianceService.instance;
  
  final TextEditingController _urlController = TextEditingController();
  final SuggestionService _suggestionService = SuggestionService();
  List<String> _suggestions = [];
  Timer? _debounceTimer;

  final List<QuickShortcut> _shortcuts = [
    QuickShortcut(title: 'Facebook', url: 'https://m.facebook.com', iconType: 'facebook'),
    QuickShortcut(title: 'TikTok', url: 'https://www.tiktok.com', iconType: 'tiktok'),
    QuickShortcut(title: 'Instagram', url: 'https://www.instagram.com', iconType: 'instagram'),
    QuickShortcut(title: 'Vimeo', url: 'https://vimeo.com', iconType: 'vimeo'),
    QuickShortcut(title: 'Twitter / X', url: 'https://x.com', iconType: 'x'),
    QuickShortcut(title: 'Pinterest', url: 'https://www.pinterest.com', iconType: 'pinterest'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 1, vsync: this);
    
    // Listen to tab changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listen(tabsProvider, (previous, next) {
        if (next.length != _tabController.length) {
          setState(() {
            _tabController = TabController(length: next.length, vsync: this);
          });
        }
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _urlController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onUrlChanged(String val) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchSuggestions(val);
    });
  }

  void _fetchSuggestions(String query) async {
    if (query.isEmpty) {
      if (mounted) {
        setState(() {
          _suggestions = [];
        });
      }
      return;
    }
    final results = await _suggestionService.getSuggestions(query);
    if (mounted && _isEditingUrl) {
      setState(() {
        _suggestions = results;
      });
    }
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    ref.read(tabsProvider.notifier).suspendBackgroundTabs();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ref.watch(tabsProvider);
    final activeTabId = ref.watch(activeTabIdProvider);
    final subscription = ref.watch(subscriptionProvider);
    final canMultiTab = FeatureGate.canUseMultiTab(subscription);
    final maxTabs = FeatureGate.maxTabs(subscription);
    
    // Get active tab
    final activeTab = activeTabId != null 
        ? tabs.firstWhere((t) => t.id == activeTabId, orElse: () => tabs.first)
        : tabs.firstOrNull;

    final detectedMedia = ref.watch(detectedMediaProvider);
    final recentSitesEnabled = ref.watch(recentSitesEnabledProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      body: SafeArea(
        child: Column(
          children: [
            // Address Bar
            _buildAddressBar(activeTab),
            
            // Tab Bar
            if (canMultiTab && tabs.length > 1)
              _buildTabBar(tabs, activeTabId, maxTabs, subscription),
            
            // WebView Content
            Expanded(
              child: Stack(
                children: [
                  // 1. Base content (WebView or Home Page)
                  activeTab != null
                      ? (activeTab.url == 'homepage' || activeTab.url == 'about:blank' || activeTab.url.isEmpty
                          ? _buildEmptyState()
                          : BrowserView(
                              tabId: activeTab.id,
                              initialUrl: activeTab.url,
                            ))
                      : _buildEmptyState(),
                  
                  // 2. Suggestions overlay
                  if (_isEditingUrl)
                    Positioned.fill(
                      child: _buildSuggestionsList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Floating download button when video(s) detected (matching competitor's layout)
      floatingActionButton: detectedMedia.isNotEmpty
          ? Container(
              margin: const EdgeInsets.only(bottom: 82, left: 16, right: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF101722),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFA9BBFF).withOpacity(0.2),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B2230),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.movie_creation_outlined,
                      color: Color(0xFFA9BBFF),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đã phát hiện ${detectedMedia.length} video',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '1080p • MP4 • Sẵn sàng tải xuống',
                          style: TextStyle(
                            color: Color(0xFF717182),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _showDownloadOptions,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFA9BBFF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Tải',
                        style: TextStyle(
                          color: Color(0xFF090D14),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: null,
    );
  }

  Widget _buildTopNavIcon(IconData icon, bool isEnabled, VoidCallback onPressed) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onPressed : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF1B2230),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.06),
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            color: isEnabled ? Colors.white : Colors.white24,
            size: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildAddressBar(TabInstance? activeTab) {
    final bool isStartPage = activeTab == null || activeTab.url == 'homepage' || activeTab.url.isEmpty;
    final activeDownloads = ref.watch(activeDownloadsCountProvider);
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final host = activeTab != null ? Uri.tryParse(activeTab.url)?.host?.toLowerCase() ?? '' : '';
    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && host.isNotEmpty && !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: const Color(0xFF101722),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // Home Button / Back if web is open
              GestureDetector(
                onTap: () {
                  if (isStartPage) {
                    // Do nothing
                  } else {
                    _goHome();
                  }
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isStartPage ? Icons.home_outlined : Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Search & URL Input
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isEditingUrl = true;
                      _urlController.text = isStartPage ? '' : (activeTab?.url ?? '');
                      _urlController.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _urlController.text.length,
                      );
                    });
                    _fetchSuggestions(_urlController.text);
                  },
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B2230),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isEditingUrl ? const Color(0xFFA9BBFF) : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          color: Color(0xFF717182),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _isEditingUrl
                              ? TextField(
                                  controller: _urlController,
                                  autofocus: true,
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                  onChanged: _onUrlChanged,
                                  decoration: InputDecoration(
                                    hintText: 'Tìm kiếm hoặc nhập địa chỉ',
                                    hintStyle: const TextStyle(color: Color(0xFF717182), fontSize: 13, fontWeight: FontWeight.normal),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    suffixIconConstraints: const BoxConstraints(
                                      minWidth: 20,
                                      minHeight: 20,
                                    ),
                                    suffixIcon: _urlController.text.isNotEmpty
                                        ? GestureDetector(
                                            child: const Icon(Icons.clear, color: Color(0xFF717182), size: 16),
                                            onTap: () {
                                              _urlController.clear();
                                              _onUrlChanged('');
                                            },
                                          )
                                        : GestureDetector(
                                            child: const Icon(Icons.close, color: Color(0xFF717182), size: 16),
                                            onTap: () => setState(() => _isEditingUrl = false),
                                          ),
                                  ),
                                  onSubmitted: (value) => _navigateToUrl(value),
                                  onEditingComplete: () => setState(() => _isEditingUrl = false),
                                )
                              : Text(
                                  isStartPage ? 'Tìm kiếm hoặc nhập địa chỉ' : (activeTab?.displayTitle ?? 'Tab mới'),
                                  style: TextStyle(
                                    color: isStartPage ? const Color(0xFF717182) : Colors.white,
                                    fontSize: 13,
                                    fontWeight: isStartPage ? FontWeight.normal : FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                        ),
                        if (!isStartPage && activeTab?.isLoading == true)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Color(0xFFA9BBFF)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Downloads Button
              GestureDetector(
                onTap: () {
                  ref.read(tabIndexProvider.notifier).setIndex(1); // Chuyển sang Tab Downloads
                },
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.download_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    if (activeDownloads > 0)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFA9BBFF),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 14,
                            minHeight: 14,
                          ),
                          child: Center(
                            child: Text(
                              '$activeDownloads',
                              style: const TextStyle(
                                color: Color(0xFF090D14),
                                fontSize: 8,
                                fontWeight: FontWeight.extrabold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              // Menu Button (More Horizontal)
              GestureDetector(
                onTap: () => _showMainMenu(),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.more_horiz,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isStartPage && isAdBlockActiveForPage)
          Container(
            color: const Color(0xFF101722),
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.shield_outlined,
                  color: Color(0xFFA9BBFF),
                  size: 14,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Đang duyệt riêng tư hơn với trình chặn quảng cáo',
                    style: TextStyle(
                      color: Color(0xFF717182),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const RunningDownloadsProgressBar(),
      ],
    );
  }   () => _showMainMenu(),
              ),
            ],
          ),
        ),
        const RunningDownloadsProgressBar(),
      ],
    );
  }

  Widget _buildShieldButton(TabInstance activeTab) {
    final host = Uri.tryParse(activeTab.url)?.host?.toLowerCase() ?? '';
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && 
                                   host.isNotEmpty && 
                                   !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          if (host.isEmpty) return;
          final cleanedHost = host.startsWith('www.') ? host.substring(4) : host;
          
          if (isAdBlockActiveForPage) {
            await ref.read(adBlockDisabledDomainsProvider.notifier).addDomain(cleanedHost);
            await ref.read(adBlockDisabledDomainsProvider.notifier).addDomain(host);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Đã TẮT chặn quảng cáo cho $host', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  backgroundColor: const Color(0xFFEF4444),
                  duration: const Duration(milliseconds: 1500),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          } else {
            await ref.read(adBlockDisabledDomainsProvider.notifier).removeDomain(cleanedHost);
            await ref.read(adBlockDisabledDomainsProvider.notifier).removeDomain(host);
            if (!isAdBlockGloballyEnabled) {
              await ref.read(adBlockerEnabledProvider.notifier).toggle(true);
            }
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Đã BẬT chặn quảng cáo cho $host', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  backgroundColor: const Color(0xFF10B981),
                  duration: const Duration(milliseconds: 1500),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
          _updateWebViewSettingsAndReload(activeTab);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: isAdBlockActiveForPage 
                ? const Color(0xFF10B981).withOpacity(0.15) 
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isAdBlockActiveForPage 
                  ? const Color(0xFF10B981).withOpacity(0.3) 
                  : Colors.white.withOpacity(0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shield,
                size: 14,
                color: isAdBlockActiveForPage 
                    ? const Color(0xFF10B981) 
                    : const Color(0xFF9CA3AF),
              ),
              const SizedBox(width: 4),
              Icon(
                isAdBlockActiveForPage ? Icons.check : Icons.close,
                size: 8,
                color: isAdBlockActiveForPage 
                    ? const Color(0xFF10B981) 
                    : const Color(0xFFEF4444),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showShieldPopup(TabInstance activeTab) {
    final host = Uri.tryParse(activeTab.url)?.host?.toLowerCase() ?? '';
    if (host.isEmpty) return;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'ShieldPopup',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (ctx, anim1, anim2) {
        return Align(
          alignment: Alignment.topRight,
          child: Container(
            margin: const EdgeInsets.only(top: 75, right: 16),
            width: 300,
            child: Material(
              color: const Color(0xFF1E293B),
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: Colors.white.withOpacity(0.08),
                  width: 1.5,
                ),
              ),
              child: Consumer(
                builder: (context, ref, _) {
                  final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
                  final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
                  final popupBlockDisabledDomains = ref.watch(popupBlockDisabledDomainsProvider);

                  final isAdBlockActiveForPage = isAdBlockGloballyEnabled && !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);
                  final isPopupBlockActiveForPage = !popupBlockDisabledDomains.contains(host);

                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Row: Shield & Status
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isAdBlockActiveForPage 
                                    ? const Color(0xFF10B981).withOpacity(0.2) 
                                    : Colors.white.withOpacity(0.05),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.shield,
                                size: 24,
                                color: isAdBlockActiveForPage 
                                    ? const Color(0xFF10B981) 
                                    : const Color(0xFF9CA3AF),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAdBlockActiveForPage 
                                        ? 'Chặn quảng cáo bật' 
                                        : 'Chặn quảng cáo tắt',
                                    style: const TextStyle(
                                      color: Colors.white, 
                                      fontSize: 13, 
                                      fontWeight: FontWeight.bold
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    isAdBlockActiveForPage 
                                        ? 'Đã bảo vệ' 
                                        : 'Không lọc quảng cáo',
                                    style: const TextStyle(color: Colors.white54, fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.settings, color: Colors.white70, size: 18),
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.pushNamed(context, '/settings');
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: Colors.white12, height: 1),
                        const SizedBox(height: 8),

                        // Site Info Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Địa chỉ trang:',
                              style: TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                            Expanded(
                              child: Text(
                                host,
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70, 
                                  fontSize: 11, 
                                  fontWeight: FontWeight.w500
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Toggle 1: AdBlock on this page
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Chặn quảng cáo',
                                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ),
                            Transform.scale(
                              scale: 0.8,
                              child: Switch(
                                value: isAdBlockActiveForPage,
                                onChanged: isAdBlockGloballyEnabled 
                                    ? (value) async {
                                        final cleanedHost = host.startsWith('www.') ? host.substring(4) : host;
                                        if (value) {
                                          await ref.read(adBlockDisabledDomainsProvider.notifier).removeDomain(cleanedHost);
                                          await ref.read(adBlockDisabledDomainsProvider.notifier).removeDomain(host);
                                        } else {
                                          await ref.read(adBlockDisabledDomainsProvider.notifier).addDomain(cleanedHost);
                                        }
                                        _updateWebViewSettingsAndReload(activeTab);
                                      }
                                    : null,
                                activeColor: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),

                        // Toggle 2: Popup blocking on this page
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Chặn cửa sổ popup',
                                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ),
                            Transform.scale(
                              scale: 0.8,
                              child: Switch(
                                value: isPopupBlockActiveForPage,
                                onChanged: (value) async {
                                  if (value) {
                                    await ref.read(popupBlockDisabledDomainsProvider.notifier).removeDomain(host);
                                  } else {
                                    await ref.read(popupBlockDisabledDomainsProvider.notifier).addDomain(host);
                                  }
                                  _updateWebViewSettingsAndReload(activeTab);
                                },
                                activeColor: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Divider(color: Colors.white12, height: 1),
                        const SizedBox(height: 8),

                        // Info or help
                        const Center(
                          child: Text(
                            'Tắt chặn nếu trang web bị lỗi hiển thị.',
                            style: TextStyle(color: Color(0xFF6B7280), fontSize: 9, fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  void _updateWebViewSettingsAndReload(TabInstance activeTab) {
    final controller = ref.read(tabsProvider.notifier).getController(activeTab.id);
    if (controller != null) {
      final host = Uri.tryParse(activeTab.url)?.host?.toLowerCase() ?? '';
      if (host.isNotEmpty) {
        final isAdBlockGloballyEnabled = ref.read(adBlockerEnabledProvider);
        final adBlockDisabledDomains = ref.read(adBlockDisabledDomainsProvider);
        final popupBlockDisabledDomains = ref.read(popupBlockDisabledDomainsProvider);

        final isAdBlockActiveForPage = isAdBlockGloballyEnabled && !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);
        final isPopupBlockActiveForPage = !popupBlockDisabledDomains.contains(host);

        final adBlockManager = ref.read(adBlockManagerProvider);
        
        // Update webview settings
        controller.setSettings(
          settings: InAppWebViewSettings(
            contentBlockers: isAdBlockActiveForPage 
                ? [
                    if (adBlockManager.getCssContentBlocker() != null)
                      adBlockManager.getCssContentBlocker()!
                  ] 
                : <ContentBlocker>[],
            supportMultipleWindows: !isPopupBlockActiveForPage,
            javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
          ),
        );
        
        // Reload page to apply changes
        controller.reload();
      }
    }
  }



  Widget _buildTabBar(List<TabInstance> tabs, String? activeTabId, int maxTabs, SubscriptionState subscription) {
    final canAddTab = tabs.length < maxTabs;
    
    return Container(
      color: const Color(0xFF151B2C),
      height: 44,
      child: Row(
        children: [
          // Tab list
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final isActive = tab.id == activeTabId;
                return _buildTabButton(tab, isActive);
              },
            ),
          ),
          // Add tab button
          if (canAddTab)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _addNewTab(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: const Icon(Icons.add, color: Color(0xFF06B6D4), size: 24),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _showUpgradeDialog(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: const Icon(Icons.lock, color: Color(0xFFF59E0B), size: 24),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabButton(TabInstance tab, bool isActive) {
    return GestureDetector(
      onTap: () => _switchTab(tab.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF06B6D4).withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? const Color(0xFF06B6D4) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tab.isSuspended) ...[
              const Icon(Icons.circle_outlined, size: 12, color: Colors.white38),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                tab.isSuspended ? 'Tab đang tạm dừng' : tab.displayTitle,
                style: TextStyle(
                  color: isActive ? const Color(0xFF06B6D4) : Colors.white70,
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _closeTab(tab.id),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close, size: 14, color: Colors.white38),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      color: const Color(0xFF090D14),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF101722),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B2230),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.language,
                      color: Color(0xFFA9BBFF),
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Duyệt web. Lưu khi cần.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tìm bất kỳ nội dung nào. Khi video có thể tải được phát hiện, bạn sẽ thấy lựa chọn lưu tệp.',
                    style: TextStyle(
                      color: Color(0xFF717182),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _isEditingUrl = true;
                              _urlController.text = '';
                            });
                            _fetchSuggestions('');
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFA9BBFF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search, color: Color(0xFF090D14), size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Tìm kiếm',
                                  style: TextStyle(
                                    color: Color(0xFF090D14),
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () async {
                          final clipboardText = await ClipboardService.getClipboardText();
                          if (clipboardText.isNotEmpty) {
                            _navigateToUrl(clipboardText);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Đã mở liên kết từ bộ nhớ tạm')),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Bộ nhớ tạm trống')),
                            );
                          }
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B2230),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.assignment_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Shortcuts Title
            const Text(
              'LỐI TẮT',
              style: TextStyle(
                color: Color(0xFF717182),
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            
            // Shortcuts Grid
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, '/paste-download');
                    },
                    child: _buildShortcutCard(
                      icon: Icons.share_outlined,
                      title: 'Nhận từ chia sẻ',
                      sub: 'Mở từ ứng dụng khác',
                    ),
                  ),
                ),
                if (recentSitesEnabled) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pushNamed(context, '/history');
                      },
                      child: _buildShortcutCard(
                        icon: Icons.history,
                        title: 'Lần duyệt gần đây',
                        sub: 'Tiếp tục nơi bạn dừng',
                      ),
                    ),
                  ),
                ],
              ],
            ),
            
            const SizedBox(height: 32),
            
            // Tips Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF101722),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.04),
                  width: 1.0,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B2230),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFFA9BBFF),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mẹo:',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Phát video trên trang web trước. App chỉ gợi ý tải khi phát hiện được media có thể lưu.',
                          style: TextStyle(
                            color: Color(0xFF717182),
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(context, '/help');
                          },
                          child: const Text(
                            'Xem hướng dẫn tải video →',
                            style: TextStyle(
                              color: Color(0xFFA9BBFF),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShortcutCard({
    required IconData icon,
    required String title,
    required String sub,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101722),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: const Color(0xFFA9BBFF),
            size: 20,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            style: const TextStyle(
              color: Color(0xFF717182),
              fontSize: 9,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutItem(QuickShortcut shortcut) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isEditingUrl = false;
        });
        _navigateToUrl(shortcut.url);
      },
      onLongPress: () {
        // Show a confirmation dialog to delete shortcut
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            title: Text('Xóa lối tắt "${shortcut.title}"?', style: const TextStyle(color: Colors.white, fontSize: 16)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _shortcuts.remove(shortcut);
                  });
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
                child: const Text('Xóa', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.06),
                width: 1,
              ),
            ),
            child: Center(child: _getShortcutIcon(shortcut.iconType)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 72,
            child: Text(
              shortcut.title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getShortcutIcon(String type) {
    switch (type) {
      case 'facebook':
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFF1877F2),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text(
              'f',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22, fontFamily: 'sans-serif'),
            ),
          ),
        );
      case 'tiktok':
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Colors.black,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(Icons.music_note, color: Color(0xFF00F2FE), size: 20),
          ),
        );
      case 'instagram':
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              colors: [
                Color(0xFFFFDD55),
                Color(0xFFFF543E),
                Color(0xFFC837AB),
              ],
              center: Alignment(0.7, -0.7),
              radius: 0.9,
            ),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(Icons.camera_alt_outlined, color: Colors.white, size: 18),
          ),
        );
      case 'vimeo':
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFF1AB7EA),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text(
              'v',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20, fontStyle: FontStyle.italic),
            ),
          ),
        );
      case 'x':
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Colors.black,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text(
              'X',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ),
        );
      case 'pinterest':
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFE60023),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text(
              'P',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        );
      default:
        return const Icon(Icons.public, color: Color(0xFF06B6D4), size: 22);
    }
  }

  Widget _buildAddShortcutButton() {
    return GestureDetector(
      onTap: _showAddShortcutDialog,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B).withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white10,
                width: 1,
              ),
            ),
            child: const Icon(Icons.add, color: Colors.white54, size: 22),
          ),
          const SizedBox(height: 8),
          const SizedBox(
            width: 72,
            child: Text(
              'Thêm lối tắt',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddShortcutDialog() {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Thêm lối tắt mới', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Tên hiển thị',
                labelStyle: TextStyle(color: Colors.white54),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Địa chỉ URL (ví dụ: google.com)',
                labelStyle: TextStyle(color: Colors.white54),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              final title = titleController.text.trim();
              var url = urlController.text.trim();
              if (title.isNotEmpty && url.isNotEmpty) {
                if (!url.startsWith('http://') && !url.startsWith('https://')) {
                  url = 'https://$url';
                }
                setState(() {
                  _shortcuts.add(QuickShortcut(title: title, url: url, iconType: 'url'));
                });
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF06B6D4)),
            child: const Text('Thêm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _pasteAndGo() async {
    final clipboardText = await ClipboardService.getClipboardText();
    if (clipboardText != null && clipboardText.trim().isNotEmpty) {
      final url = _normalizeUrl(clipboardText.trim());
      ref.read(tabsProvider.notifier).addTab(url);
      debugPrint('BrowserScreen: Paste & Go loaded URL: $url');
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bộ nhớ tạm trống hoặc không chứa văn bản.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // Navigation methods
  void _navigateToUrl(String url) {
    final activeTabId = ref.read(activeTabIdProvider);
    final normalized = _normalizeUrl(url);
    if (activeTabId != null) {
      ref.read(tabsProvider.notifier).updateUrl(activeTabId, normalized);
      
      // Load the URL using the active tab webview controller
      final controller = ref.read(tabsProvider.notifier).getController(activeTabId);
      if (controller != null) {
        controller.loadUrl(urlRequest: URLRequest(url: WebUri(normalized)));
      }
    } else {
      ref.read(tabsProvider.notifier).addTab(normalized);
    }
    setState(() => _isEditingUrl = false);
  }

  String _normalizeUrl(String input) {
    input = input.trim();
    if (input.isEmpty) return 'https://www.google.com';
    
    // Check if it's a URL
    if (input.contains('.') && !input.contains(' ') && 
        (input.startsWith('http') || 
         input.contains('.com') || 
         input.contains('.net') || 
         input.contains('.org') ||
         input.contains('.vn'))) {
      if (!input.startsWith('http')) {
        return 'https://$input';
      }
      return input;
    }
    
    // Otherwise search on Google
    return 'https://www.google.com/search?q=${Uri.encodeComponent(input)}';
  }

  void _addNewTab() {
    final subscription = ref.read(subscriptionProvider);
    final canMultiTab = FeatureGate.canUseMultiTab(subscription);
    final maxTabs = FeatureGate.maxTabs(subscription);
    final tabs = ref.read(tabsProvider);
    
    if (!canMultiTab || tabs.length >= maxTabs) {
      _showUpgradeDialog();
      return;
    }
    
    ref.read(tabsProvider.notifier).addTab('https://www.google.com');
  }

  void _closeTab(String tabId) {
    final tabs = ref.read(tabsProvider);
    if (tabs.length <= 1) return; // Don't close last tab
    
    ref.read(tabsProvider.notifier).closeTab(tabId);
  }

  void _switchTab(String tabId) {
    ref.read(tabsProvider.notifier).setActiveTab(tabId);
    // Sync webview controller when switching tabs
    final controller = ref.read(tabsProvider.notifier).getController(tabId);
    ref.read(webViewControllerProvider.notifier).setController(controller);
  }

  Widget _buildSuggestionsList() {
    return Container(
      color: const Color(0xFF0B0F19),
      child: _suggestions.isEmpty
          ? const Center(
              child: Text(
                'Nhập để tìm kiếm...',
                style: TextStyle(color: Colors.white38, fontSize: 14),
              ),
            )
          : ListView.builder(
              itemCount: _suggestions.length,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ListTile(
                  leading: const Icon(Icons.search, color: Color(0xFF06B6D4), size: 20),
                  title: Text(
                    suggestion,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  trailing: const Icon(Icons.north_west, color: Colors.white24, size: 16),
                  onTap: () {
                    _urlController.text = suggestion;
                    _navigateToUrl(suggestion);
                  },
                );
              },
            ),
    );
  }

  void _goBack() async {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId != null) {
      final controller = ref.read(tabsProvider.notifier).getController(activeTabId);
      if (controller != null && await controller.canGoBack()) {
        await controller.goBack();
      }
    }
  }

  void _goForward() async {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId != null) {
      final controller = ref.read(tabsProvider.notifier).getController(activeTabId);
      if (controller != null && await controller.canGoForward()) {
        await controller.goForward();
      }
    }
  }



  void _refreshTab() async {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId != null) {
      final controller = ref.read(tabsProvider.notifier).getController(activeTabId);
      await controller?.reload();
    }
  }

  void _showTabMenu() {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId == null) return;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _buildTabMenuSheet(activeTabId),
    );
  }

  Widget _buildTabMenuSheet(String tabId) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[700],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: const Icon(Icons.add, color: Color(0xFF06B6D4)),
            title: const Text('New Tab', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _addNewTab();
            },
          ),
          ListTile(
            leading: const Icon(Icons.refresh, color: Color(0xFF06B6D4)),
            title: const Text('Refresh', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _refreshTab();
            },
          ),
          ListTile(
            leading: const Icon(Icons.desktop_windows, color: Color(0xFF06B6D4)),
            title: const Text('Desktop Site', style: TextStyle(color: Colors.white)),
            onTap: () async {
              Navigator.pop(context);
              final activeTabId = ref.read(activeTabIdProvider);
              if (activeTabId != null) {
                final controller = ref.read(tabsProvider.notifier).getController(activeTabId);
                if (controller != null) {
                  final settings = await controller.getSettings();
                  final isDesktop = settings?.userAgent?.contains('Mozilla/5.0 (X11; Linux x86_64)') ?? false;
                  await controller.setSettings(
                    settings: InAppWebViewSettings(
                      userAgent: isDesktop
                          ? null // reset to mobile
                          : 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                    ),
                  );
                  await controller.reload();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isDesktop ? 'Switched to Mobile site' : 'Switched to Desktop site'),
                        backgroundColor: const Color(0xFF06B6D4),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                }
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_add, color: Color(0xFF06B6D4)),
            title: const Text('Bookmark', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              final activeTabId = ref.read(activeTabIdProvider);
              if (activeTabId == null) return;
              final tabs = ref.read(tabsProvider);
              final activeTab = tabs.firstWhere((t) => t.id == activeTabId, orElse: () => tabs.first);
              ref.read(bookmarksProvider.notifier).add(
                activeTab.displayTitle,
                activeTab.url,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Bookmark added!'),
                  backgroundColor: Color(0xFF10B981),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.history, color: Color(0xFF06B6D4)),
            title: const Text('History', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/history');
            },
          ),
          ListTile(
            leading: const Icon(Icons.bookmark, color: Color(0xFF06B6D4)),
            title: const Text('Bookmarks', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/bookmarks');
            },
          ),
        ],
      ),
    );
  }

  void _showDownloadOptions() {
    final activeTabId = ref.read(activeTabIdProvider);
    final tabs = ref.read(tabsProvider);
    final activeTab = activeTabId != null
        ? tabs.firstWhere((t) => t.id == activeTabId, orElse: () => tabs.first)
        : tabs.firstOrNull;
    final detectedMedia = ref.read(detectedMediaProvider);
    final currentUrl = activeTab?.url ?? '';

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Download Options',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              currentUrl.isEmpty ? 'Choose what to download' : Uri.tryParse(currentUrl)?.host ?? currentUrl,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),

            // Auto-detected videos section
            if (detectedMedia.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFF06B6D4), size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${detectedMedia.length} video(s) detected',
                    style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...detectedMedia.take(3).map((url) => _buildDetectedVideoTile(ctx, url)),
              const Divider(color: Colors.white12, height: 24),
            ],

            // Manual options
            _buildDownloadOptionTile(
              ctx,
              icon: Icons.link,
              color: const Color(0xFF06B6D4),
              title: 'Paste & Download Link',
              subtitle: 'Enter or paste a video URL manually',
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/paste-download');
              },
            ),
            const SizedBox(height: 8),
            _buildDownloadOptionTile(
              ctx,
              icon: Icons.grid_view,
              color: const Color(0xFFF59E0B),
              title: 'Batch Grabber',
              subtitle: 'Grab all media on this page',
              onTap: () {
                Navigator.pop(ctx);
                final subscription = ref.read(subscriptionProvider);
                if (!FeatureGate.canUseBatchGrab(subscription)) {
                  _showUpgradeDialog();
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Batch Grabber scanning page...'),
                    backgroundColor: Color(0xFFF59E0B),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetectedVideoTile(BuildContext ctx, String url) {
    final host = Uri.tryParse(url)?.host ?? 'Unknown source';
    final filename = url.split('/').last.split('?').first;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0F19),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFF3B30).withOpacity(0.3)),
      ),
      child: ListTile(
        leading: const Icon(Icons.video_file, color: Color(0xFFFF3B30), size: 28),
        title: Text(
          filename.isNotEmpty ? filename : 'Video from $host',
          style: const TextStyle(color: Colors.white, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(host, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        trailing: ElevatedButton(
          onPressed: () {
            _showQualitySelectorSheet(
              context,
              url,
              filename.isNotEmpty ? filename : 'Video từ $host',
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4F46E5), // Indigo
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Tải xuống', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  void _showQualitySelectorSheet(BuildContext context, String url, String defaultTitle) {
    String selectedQuality = '1080p'; // Lựa chọn mặc định

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A), // Slate 900
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)), // Bo góc 30px thời thượng
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(ctx).padding.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar thanh kéo
                Center(
                  child: Container(
                    width: 38, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Tiêu đề sheet
                const Text(
                  'Chọn chất lượng tải',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Manrope'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  defaultTitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 13, fontFamily: 'Manrope'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Lựa chọn 1: 1080p
                _buildQualityOption(
                  title: '1080p (Full HD)',
                  subtitle: 'Định dạng: MP4 • Dung lượng: ~45.2 MB',
                  value: '1080p',
                  selectedValue: selectedQuality,
                  onTap: () => setSheetState(() => selectedQuality = '1080p'),
                ),
                const SizedBox(height: 12),

                // Lựa chọn 2: 720p
                _buildQualityOption(
                  title: '720p (HD)',
                  subtitle: 'Định dạng: MP4 • Dung lượng: ~22.4 MB',
                  value: '720p',
                  selectedValue: selectedQuality,
                  onTap: () => setSheetState(() => selectedQuality = '720p'),
                ),
                const SizedBox(height: 12),

                // Lựa chọn 3: Âm thanh M4A
                _buildQualityOption(
                  title: 'M4A (Âm thanh)',
                  subtitle: 'Định dạng: M4A • Dung lượng: ~4.5 MB',
                  value: 'm4a',
                  selectedValue: selectedQuality,
                  onTap: () => setSheetState(() => selectedQuality = 'm4a'),
                ),
                const SizedBox(height: 32),

                // Nút tải xuống lớn ở dưới cùng
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx); // Đóng sheet chọn chất lượng
                    Navigator.pop(context); // Đóng sheet Download Options chính

                    // Check copyright consent
                    final consentOk = await _legalService.checkAndShowCopyrightConsent(context);
                    if (!consentOk) return;

                    // Request Battery Optimization Exemption
                    BatteryOptimizationService.instance.showDialogIfNeeded(context);

                    final finalTitle = selectedQuality == 'm4a'
                        ? '${defaultTitle.replaceAll(RegExp(r'\.[^/.]+$'), '')}.m4a'
                        : defaultTitle;

                    // Thêm vào hàng đợi tải xuống
                    ref.read(downloadsListProvider.notifier).add(
                      DownloadTask(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        url: url,
                        title: finalTitle,
                      ),
                    );
                    ref.read(detectedMediaProvider.notifier).clear();

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF1E293B),
                          content: Text('Đã thêm vào hàng đợi ($selectedQuality) dưới nền!', style: const TextStyle(color: Colors.white)),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          margin: const EdgeInsets.all(12),
                          action: SnackBarAction(
                            label: 'XEM',
                            textColor: const Color(0xFF06B6D4),
                            onPressed: () {
                              ref.read(tabIndexProvider.notifier).setIndex(1);
                            },
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.download_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    'Thêm vào hàng đợi',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, fontFamily: 'Manrope'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5), // Indigo figma
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQualityOption({
    required String title,
    required String subtitle,
    required String value,
    required String selectedValue,
    required VoidCallback onTap,
  }) {
    final isSelected = value == selectedValue;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1E293B) : const Color(0xFF0B0F19),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF4F46E5) : Colors.white.withOpacity(0.05),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'Manrope',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isSelected ? Colors.white70 : Colors.white38,
                      fontSize: 11,
                      fontFamily: 'Manrope',
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 20, height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF4F46E5) : Colors.white38,
                  width: 2,
                ),
                color: isSelected ? const Color(0xFF4F46E5) : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.circle, size: 8, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadOptionTile(BuildContext ctx, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0F19),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }

  void _showMainMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[700],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.history, color: Color(0xFF06B6D4)),
              title: const Text('Lịch sử', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/history');
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark, color: Color(0xFF06B6D4)),
              title: const Text('Dấu trang', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/bookmarks');
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Color(0xFF06B6D4)),
              title: const Text('Cài đặt tải & bộ nhớ', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/settings');
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book, color: Color(0xFF06B6D4)),
              title: const Text('Hướng dẫn sử dụng', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showUserGuide();
              },
            ),
            ListTile(
              leading: const Icon(Icons.help, color: Color(0xFF06B6D4)),
              title: const Text('Trợ giúp & Pháp lý', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showLegalMenu();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUserGuide() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[700],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(Icons.menu_book, color: Color(0xFF06B6D4)),
                    SizedBox(width: 8),
                    Text(
                      'Hướng dẫn sử dụng',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Các tính năng quan trọng và cách sử dụng chi tiết',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      // Section 1: AdBlocker
                      Theme(
                        data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: const Color(0xFF10B981),
                          collapsedIconColor: Colors.white70,
                          leading: const Icon(Icons.shield, color: Color(0xFF10B981)),
                          title: const Text('Chặn quảng cáo & Khiên bảo vệ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          children: const [
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• Bật/Tắt toàn cục:',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'Vào Menu -> Settings -> Bật/Tắt "Chặn quảng cáo" để kích hoạt bộ lọc toàn cục cho trình duyệt.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Chiếc khiên trên thanh địa chỉ:',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'Khi duyệt web, nhấn vào icon chiếc khiên bên cạnh URL để Bật/Tắt chặn quảng cáo hoặc popup cho RIÊNG trang đó. Hữu ích khi trang web bị lỗi hiển thị do chặn quảng cáo.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.white12),

                      // Section 2: Vault
                      Theme(
                        data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: const Color(0xFFEF4444),
                          collapsedIconColor: Colors.white70,
                          leading: const Icon(Icons.lock, color: Color(0xFFEF4444)),
                          title: const Text('Kho bảo mật & PIN ngụy trang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          children: const [
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• Kho chứa video riêng tư:',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'Vào Menu -> Files -> Chọn tệp tin -> Chuyển vào Vault. Tệp tin sẽ được mã hóa AES-256 an toàn tuyệt đối và ẩn khỏi thư viện hệ thống.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• PIN ngụy trang (Decoy PIN):',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'Khi thiết lập mã PIN của Vault, bạn có thể tạo thêm một "Mã PIN giả". Nếu người khác yêu cầu mở kho, hãy nhập mã PIN giả này. App sẽ mở ra một kho giả lập chứa các video phong cảnh thông thường để bảo vệ dữ liệu gốc của bạn.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.white12),

                      // Section 3: Downloader
                      Theme(
                        data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: const Color(0xFF06B6D4),
                          collapsedIconColor: Colors.white70,
                          leading: const Icon(Icons.download, color: Color(0xFF06B6D4)),
                          title: const Text('Tải video tốc độ cao', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          children: const [
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• Tải tự động từ trình duyệt:',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'Khi xem video tại bất cứ trang web nào, một nút tải nổi màu đỏ "Download" sẽ xuất hiện. Nhấn nút để chọn các tùy chọn tải lưu trữ.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Paste & Download:',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'Nếu có link video sao chép sẵn, hãy vào Menu -> Downloader -> Dán link và bấm Tải về để bắt link tự động.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Giới hạn hàng đợi tải:',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    'App hỗ trợ tải tối đa 3 tệp cùng lúc để tối ưu băng thông. Các tệp tiếp theo sẽ tự động nằm trong hàng chờ (Queue) và được bắt đầu tải lần lượt khi tệp trước hoàn tất.',
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showLegalMenu() {
    final legalService = LegalComplianceService.instance;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[700],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.copyright, color: Color(0xFFF59E0B)),
              title: const Text('Thông báo Bản quyền', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                legalService.showCopyrightDisclaimer(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.article, color: Color(0xFF06B6D4)),
              title: const Text('Điều khoản Dịch vụ', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                legalService.showTermsOfService(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip, color: Color(0xFF10B981)),
              title: const Text('Chính sách Bảo mật', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                legalService.showPrivacyPolicy(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUpgradeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.star, color: Color(0xFFF59E0B)),
            SizedBox(width: 12),
            Text('Upgrade to Pro', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Free users can only have 3 tabs. Upgrade to Pro for unlimited tabs, 4K downloads, and more!',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Maybe Later', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, '/subscription');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('View Plans', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class RunningDownloadsProgressBar extends ConsumerStatefulWidget {
  const RunningDownloadsProgressBar({super.key});

  @override
  ConsumerState<RunningDownloadsProgressBar> createState() => _RunningDownloadsProgressBarState();
}

class _RunningDownloadsProgressBarState extends ConsumerState<RunningDownloadsProgressBar> {
  final List<VoidCallback> _listeners = [];
  List<DownloadTask> _observedTasks = [];

  @override
  void dispose() {
    _cleanupListeners();
    super.dispose();
  }

  void _cleanupListeners() {
    for (int i = 0; i < _observedTasks.length; i++) {
      if (i < _listeners.length) {
        _observedTasks[i].progress.removeListener(_listeners[i]);
        _observedTasks[i].status.removeListener(_listeners[i]);
      }
    }
    _listeners.clear();
    _observedTasks.clear();
  }

  @override
  Widget build(BuildContext context) {
    final downloads = ref.watch(downloadsListProvider);
    final runningTasks = downloads.where((t) => 
      t.status.value == DownloadStatus.running || 
      t.status.value == DownloadStatus.starting
    ).toList();

    // Check if observed tasks list has changed
    bool listChanged = runningTasks.length != _observedTasks.length;
    if (!listChanged) {
      for (int i = 0; i < runningTasks.length; i++) {
        if (runningTasks[i].id != _observedTasks[i].id) {
          listChanged = true;
          break;
        }
      }
    }

    if (listChanged) {
      _cleanupListeners();
      _observedTasks = List.from(runningTasks);
      for (final task in _observedTasks) {
        final listener = () {
          if (mounted) setState(() {});
        };
        task.progress.addListener(listener);
        task.status.addListener(listener);
        _listeners.add(listener);
      }
    }

    if (runningTasks.isEmpty) {
      return const SizedBox.shrink();
    }

    // Calculate average progress
    double totalProgress = 0;
    for (final task in runningTasks) {
      totalProgress += task.progress.value;
    }
    final avgProgress = totalProgress / (runningTasks.length * 100);

    return LinearProgressIndicator(
      value: avgProgress,
      backgroundColor: Colors.transparent,
      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFF3B30)),
      minHeight: 2,
    );
  }
}

class QuickShortcut {
  final String title;
  final String url;
  final String iconType;

  QuickShortcut({required this.title, required this.url, required this.iconType});
}
