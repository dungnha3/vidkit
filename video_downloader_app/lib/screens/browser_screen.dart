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

  @override
  Widget build(BuildContext context) {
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

    final host = Uri.tryParse(tab.url)?.host.toLowerCase() ?? '';

    final adBlockManager = ref.watch(adBlockManagerProvider);
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final popupBlockDisabledDomains = ref.watch(popupBlockDisabledDomainsProvider);

    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && 
                                   host.isNotEmpty && 
                                   !adBlockDisabledDomains.contains(host);
                                   
    final isPopupBlockActiveForPage = host.isEmpty || !popupBlockDisabledDomains.contains(host);
    final blockers = isAdBlockActiveForPage ? adBlockManager.getContentBlockers() : <ContentBlocker>[];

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

  /// Intercept request để phát hiện video (auto-detect)
  Future<WebResourceResponse?> _interceptRequest(
    InAppWebViewController controller,
    WebResourceRequest request,
  ) async {
    final url = request.url.toString();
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
    super.dispose();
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
              child: activeTab != null
                  ? BrowserView(
                      tabId: activeTab.id,
                      initialUrl: activeTab.url,
                    )
                  : _buildEmptyState(),
            ),
          ],
        ),
      ),
      // Floating download button when video(s) detected
      floatingActionButton: detectedMedia.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showDownloadOptions,
              backgroundColor: const Color(0xFFFF3B30),
              icon: const Icon(Icons.file_download, color: Colors.white),
              label: Text(
                'Download (${detectedMedia.length})',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
        borderRadius: BorderRadius.circular(12),
        onTap: isEnabled ? onPressed : null,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F19),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.06),
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            color: isEnabled ? Colors.white70 : Colors.white24,
            size: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildAddressBar(TabInstance? activeTab) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: const Color(0xFF151B2C),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              // Back button
              _buildTopNavIcon(
                Icons.arrow_back_ios_new,
                activeTab != null,
                () => _goBack(),
              ),
              const SizedBox(width: 4),
              // Forward button
              _buildTopNavIcon(
                Icons.arrow_forward_ios,
                activeTab != null,
                () => _goForward(),
              ),
              const SizedBox(width: 6),
              // URL / Search field
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isEditingUrl = true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B0F19),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _isEditingUrl ? const Color(0xFF06B6D4) : Colors.white.withOpacity(0.06),
                        width: 1.2,
                      ),
                      boxShadow: _isEditingUrl 
                          ? [
                              BoxShadow(
                                color: const Color(0xFF06B6D4).withOpacity(0.12),
                                blurRadius: 8,
                                spreadRadius: 1,
                              )
                            ]
                          : [],
                    ),
                    child: _isEditingUrl
                        ? TextField(
                            autofocus: true,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Tìm kiếm hoặc nhập địa chỉ URL',
                              hintStyle: const TextStyle(color: Colors.white38),
                              border: InputBorder.none,
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white38),
                                onPressed: () => setState(() => _isEditingUrl = false),
                              ),
                            ),
                            onSubmitted: (value) => _navigateToUrl(value),
                            onEditingComplete: () => setState(() => _isEditingUrl = false),
                          )
                        : Row(
                            children: [
                              Icon(
                                activeTab?.isSecure == true ? Icons.lock : Icons.lock_open,
                                size: 14,
                                color: activeTab?.isSecure == true 
                                    ? const Color(0xFF10B981) 
                                    : const Color(0xFFEF4444),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  activeTab?.displayTitle ?? 'Tab mới',
                                  style: const TextStyle(color: Colors.white, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (activeTab != null && activeTab.url.isNotEmpty && activeTab.url.startsWith('http')) ...[
                                const SizedBox(width: 6),
                                _buildShieldButton(activeTab),
                              ],
                              if (activeTab?.isLoading == true) ...[
                                const SizedBox(width: 6),
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(Color(0xFF06B6D4)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Refresh
              _buildTopNavIcon(
                Icons.refresh,
                activeTab != null,
                () => _refreshTab(),
              ),
              const SizedBox(width: 4),
              // Tabs
              _buildTopNavIcon(
                Icons.tab,
                activeTab != null,
                () => _showTabMenu(),
              ),
              const SizedBox(width: 4),
              // Menu
              _buildTopNavIcon(
                Icons.menu,
                true,
                () => _showMainMenu(),
              ),
            ],
          ),
        ),
        const RunningDownloadsProgressBar(),
      ],
    );
  }

  Widget _buildShieldButton(TabInstance activeTab) {
    final host = Uri.tryParse(activeTab.url)?.host.toLowerCase() ?? '';
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final isAdBlockActiveForPage = isAdBlockGloballyEnabled && 
                                   host.isNotEmpty && 
                                   !adBlockDisabledDomains.contains(host);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showShieldPopup(activeTab),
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
    final host = Uri.tryParse(activeTab.url)?.host.toLowerCase() ?? '';
    if (host.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
            final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
            final popupBlockDisabledDomains = ref.watch(popupBlockDisabledDomainsProvider);

            final isAdBlockActiveForPage = isAdBlockGloballyEnabled && !adBlockDisabledDomains.contains(host);
            final isPopupBlockActiveForPage = !popupBlockDisabledDomains.contains(host);

            return Dialog(
              backgroundColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: Colors.white.withOpacity(0.08),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row: Shield & Status
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isAdBlockActiveForPage 
                                ? const Color(0xFF10B981).withOpacity(0.2) 
                                : Colors.white.withOpacity(0.05),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.shield,
                            size: 32,
                            color: isAdBlockActiveForPage 
                                ? const Color(0xFF10B981) 
                                : const Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAdBlockActiveForPage 
                                    ? 'Đang chặn quảng cáo' 
                                    : 'Chặn quảng cáo đang tắt',
                                style: const TextStyle(
                                  color: Colors.white, 
                                  fontSize: 15, 
                                  fontWeight: FontWeight.bold
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAdBlockActiveForPage 
                                    ? 'Đã tối ưu hóa cho trang này' 
                                    : 'Trang này không bị lọc quảng cáo',
                                style: const TextStyle(color: Colors.white54, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings, color: Colors.white70),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.pushNamed(context, '/settings');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: 12),

                    // Site Info Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tùy chỉnh cho trang',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                        Text(
                          host,
                          style: const TextStyle(
                            color: Colors.white70, 
                            fontSize: 13, 
                            fontWeight: FontWeight.w500
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Toggle 1: AdBlock on this page
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Chặn quảng cáo trên trang này',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ),
                        Switch(
                          value: isAdBlockActiveForPage,
                          onChanged: isAdBlockGloballyEnabled 
                              ? (value) async {
                                  if (value) {
                                    await ref.read(adBlockDisabledDomainsProvider.notifier).removeDomain(host);
                                  } else {
                                    await ref.read(adBlockDisabledDomainsProvider.notifier).addDomain(host);
                                  }
                                  _updateWebViewSettingsAndReload(activeTab);
                                }
                              : null,
                          activeColor: const Color(0xFF10B981),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Toggle 2: Popup blocking on this page
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Chặn cửa sổ bật lên (popup)',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ),
                        Switch(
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
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: 12),

                    // Manual elements and issues links
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.visibility_off_outlined, color: Colors.white54, size: 18),
                      title: Row(
                        children: [
                          const Text('Vẫn còn quảng cáo trên trang?', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'MỚI', 
                              style: TextStyle(color: Color(0xFF10B981), fontSize: 9, fontWeight: FontWeight.bold)
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Tính năng báo cáo và ẩn thủ công sẽ sớm ra mắt!')),
                        );
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.flag_outlined, color: Colors.white54, size: 18),
                      title: const Text('Gặp vấn đề trên trang? Trợ giúp', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Tính năng phản hồi đang được xử lý!')),
                        );
                      },
                    ),
                    const SizedBox(height: 8),

                    // Muted explanation
                    const Text(
                      'Hãy thử tạm dừng chặn nếu trang web bạn đang xem hoạt động không bình thường.',
                      style: TextStyle(color: Color(0xFF6B7280), fontSize: 11, fontStyle: FontStyle.italic),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _updateWebViewSettingsAndReload(TabInstance activeTab) {
    final controller = ref.read(tabsProvider.notifier).getController(activeTab.id);
    if (controller != null) {
      final host = Uri.tryParse(activeTab.url)?.host.toLowerCase() ?? '';
      if (host.isNotEmpty) {
        final isAdBlockGloballyEnabled = ref.read(adBlockerEnabledProvider);
        final adBlockDisabledDomains = ref.read(adBlockDisabledDomainsProvider);
        final popupBlockDisabledDomains = ref.read(popupBlockDisabledDomainsProvider);

        final isAdBlockActiveForPage = isAdBlockGloballyEnabled && !adBlockDisabledDomains.contains(host);
        final isPopupBlockActiveForPage = !popupBlockDisabledDomains.contains(host);

        final adBlockManager = ref.read(adBlockManagerProvider);
        
        // Update webview settings
        controller.setSettings(
          settings: InAppWebViewSettings(
            contentBlockers: isAdBlockActiveForPage ? adBlockManager.getContentBlockers() : <ContentBlocker>[],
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF06B6D4).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.public, size: 64, color: Color(0xFF06B6D4)),
          ),
          const SizedBox(height: 24),
          const Text(
            'Chưa mở tab nào',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nhấn + hoặc dán liên kết để bắt đầu duyệt',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _addNewTab,
                icon: const Icon(Icons.add),
                label: const Text('Tab mới'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF06B6D4),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _pasteAndGo,
                icon: const Icon(Icons.content_paste),
                label: const Text('Dán & Truy cập'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF06B6D4),
                  side: const BorderSide(color: Color(0xFF06B6D4)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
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
    if (activeTabId != null) {
      ref.read(tabsProvider.notifier).updateUrl(activeTabId, _normalizeUrl(url));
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
          onPressed: () async {
            Navigator.pop(ctx);

            // Check copyright consent first
            final consentOk = await _legalService.checkAndShowCopyrightConsent(context);
            if (!consentOk) return;

            // Request battery optimization exemption before starting download
            BatteryOptimizationService.instance.showDialogIfNeeded(context);
            // Add to download queue
            ref.read(downloadsListProvider.notifier).add(
              DownloadTask(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                url: url,
                title: filename.isNotEmpty ? filename : 'Video từ $host',
              ),
            );
            ref.read(detectedMediaProvider.notifier).clear();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF1E293B),
                  content: const Text('Đã bắt đầu tải xuống dưới nền!', style: TextStyle(color: Colors.white)),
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
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF3B30),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white, fontSize: 12)),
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
              leading: const Icon(Icons.folder, color: Color(0xFF06B6D4)),
              title: const Text('Thư mục tệp', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                ref.read(tabIndexProvider.notifier).setIndex(2); // Switch to Files/Tệp tin tab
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
