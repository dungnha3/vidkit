import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/providers/app_providers.dart';
import 'package:video_downloader_app/providers/tabs_provider.dart';
import 'package:video_downloader_app/models/tab_instance.dart';
import 'package:video_downloader_app/screens/history_screen.dart';
import 'package:video_downloader_app/screens/paste_and_download_screen.dart';
import 'package:video_downloader_app/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/providers/history_provider.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
import 'package:video_downloader_app/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/screens/subscription_screen.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/config/app_config.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/error_handler.dart';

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
  InAppWebViewController? _controller;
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
    final adBlockManager = ref.watch(adBlockManagerProvider);
    final blockers = adBlockManager.getContentBlockers();

    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(widget.initialUrl)),
          initialSettings: InAppWebViewSettings(
            contentBlockers: adBlockManager.getContentBlockers(),
            javaScriptEnabled: true,
            domStorageEnabled: true,
            mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
            allowsInlineMediaPlayback: true,
            mediaPlaybackRequiresUserGesture: false,
          ),
          onWebViewCreated: (controller) {
            _controller = controller;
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
            final adBlockManager = ref.read(adBlockManagerProvider);
            if (adBlockManager.isInitialized) {
              final css = adBlockManager.getAdBlockingCSS();
              if (css.isNotEmpty) {
                await controller.injectCSSCode(source: css);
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
            final adBlockManager = ref.read(adBlockManagerProvider);
            if (adBlockManager.shouldBlockNavigation(url)) {
              return NavigationActionPolicy.CANCEL;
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

class _BrowserScreenState extends ConsumerState<BrowserScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showBottomBar = true;
  String _urlText = '';
  bool _isEditingUrl = false;

  @override
  void initState() {
    super.initState();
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
    _tabController.dispose();
    super.dispose();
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
      bottomNavigationBar: _buildBottomNavBar(tabs, activeTabId, canMultiTab, maxTabs, subscription),
    );
  }

  Widget _buildAddressBar(TabInstance? activeTab) {
    final subscription = ref.watch(subscriptionProvider);
    final showAds = FeatureGate.showAds(subscription);
    
    return Container(
      color: const Color(0xFF151B2C),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // URL / Search field
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isEditingUrl = true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0F19),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _isEditingUrl ? const Color(0xFF06B6D4) : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: _isEditingUrl
                    ? TextField(
                        autofocus: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search or enter URL',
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
                            size: 16,
                            color: activeTab?.isSecure == true 
                                ? const Color(0xFF10B981) 
                                : const Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              activeTab?.displayTitle ?? 'New Tab',
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (activeTab?.isLoading == true)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(Color(0xFF06B6D4)),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          
          // Action buttons
          _buildActionButton(Icons.refresh, () => _refreshTab()),
          const SizedBox(width: 4),
          _buildActionButton(Icons.more_vert, () => _showTabMenu()),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0F19),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white70, size: 22),
        ),
      ),
    );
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
            Flexible(
              child: Text(
                tab.displayTitle,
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

  Widget _buildBottomNavBar(List<TabInstance> tabs, String? activeTabId, bool canMultiTab, int maxTabs, SubscriptionState subscription) {
    final showAds = FeatureGate.showAds(subscription);
    final activeTab = activeTabId != null
        ? tabs.where((t) => t.id == activeTabId).firstOrNull
        : tabs.firstOrNull;

    return Container(
      color: const Color(0xFF151B2C),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Back
            _buildNavButton(
              Icons.arrow_back,
              () => _goBack(),
              isEnabled: activeTab != null,
            ),
            // Forward
            _buildNavButton(
              Icons.arrow_forward,
              () => _goForward(),
              isEnabled: activeTab != null,
            ),
            // Home
            _buildNavButton(
              Icons.home,
              () => _goHome(),
            ),
            // Download button
            _buildNavButton(
              Icons.file_download,
              () => _showDownloadOptions(),
              isPrimary: true,
            ),
            // Menu
            _buildNavButton(
              Icons.menu,
              () => _showMainMenu(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton(IconData icon, VoidCallback onPressed, {bool isEnabled = true, bool isPrimary = false}) {
    return Expanded(
      child: Material(
        color: isPrimary ? const Color(0xFFFF3B30) : Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onPressed : null,
          child: Container(
            height: 48,
            child: Icon(
              icon,
              color: isPrimary 
                  ? Colors.white 
                  : (isEnabled ? Colors.white70 : Colors.white24),
              size: 24,
            ),
          ),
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
            'No tabs open',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap + to open a new tab',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _addNewTab,
            icon: const Icon(Icons.add),
            label: const Text('New Tab'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF06B6D4),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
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

  void _goHome() {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId != null) {
      ref.read(tabsProvider.notifier).updateUrl(activeTabId, 'https://www.google.com');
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
            Navigator.pop(ctx);
            // Add to download queue
            ref.read(downloadsListProvider.notifier).add(
              DownloadTask(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                url: url,
                title: filename.isNotEmpty ? filename : 'Video from $host',
              ),
            );
            // Switch to Downloads tab
            ref.read(tabIndexProvider.notifier).setIndex(1);
            ref.read(detectedMediaProvider.notifier).clear();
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
            ListTile(
              leading: const Icon(Icons.folder, color: Color(0xFF06B6D4)),
              title: const Text('Files', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/files');
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Color(0xFF06B6D4)),
              title: const Text('Settings', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/settings');
              },
            ),
            ListTile(
              leading: const Icon(Icons.help, color: Color(0xFF06B6D4)),
              title: const Text('Help & Legal', style: TextStyle(color: Colors.white)),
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
              title: const Text('Copyright Notice', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                legalService.showCopyrightDisclaimer(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.article, color: Color(0xFF06B6D4)),
              title: const Text('Terms of Service', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                legalService.showTermsOfService(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip, color: Color(0xFF10B981)),
              title: const Text('Privacy Policy', style: TextStyle(color: Colors.white)),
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
