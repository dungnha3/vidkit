part of 'browser_screen.dart';

class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  bool _isEditingUrl = false;

  final TextEditingController _urlController = TextEditingController();
  final SuggestionService _suggestionService = SuggestionService();
  List<String> _suggestions = [];
  Timer? _debounceTimer;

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

  Future<void> _fetchSuggestions(String query) async {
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

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      body: SafeArea(
        child: Column(
          children: [
            // Address Bar & Header
            _buildAddressBar(activeTab, tabs),

            // Tab Bar
            if (canMultiTab && tabs.length > 1)
              _buildTabBar(tabs, activeTabId, maxTabs, subscription),

            // WebView Content
            Expanded(
              child: Stack(
                children: [
                  // 1. Base content (WebView or Home Page)
                  if (activeTab != null)
                    activeTab.url == 'homepage' ||
                            activeTab.url == 'about:blank' ||
                            activeTab.url.isEmpty
                        ? _buildEmptyState()
                        : BrowserView(
                            tabId: activeTab.id,
                            initialUrl: activeTab.url,
                          )
                  else
                    _buildEmptyState(),

                  // 2. Suggestions overlay
                  if (_isEditingUrl)
                    Positioned.fill(child: _buildSuggestionsList()),
                ],
              ),
            ),
          ],
        ),
      ),
      // Floating download button when video(s) detected (matching competitor's layout)
      floatingActionButton: Builder(
        builder: (context) {
          // Unused variables removed for clean FAB design

          return detectedMedia.isNotEmpty
              ? GestureDetector(
                  onTap: _showDownloadOptions,
                  child: Container(
                    width: 60,
                    height: 60,
                    margin: const EdgeInsets.only(bottom: 24, right: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.4),
                          blurRadius: 16,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: SvgPicture.asset(
                        'assets/icon.svg',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink();
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildAddressBar(TabInstance? activeTab, List<TabInstance> tabs) {
    final isStartPage =
        activeTab == null ||
        activeTab.url == 'homepage' ||
        activeTab.url == 'about:blank' ||
        activeTab.url.isEmpty;
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final host = activeTab != null
        ? Uri.tryParse(activeTab.url)?.host.toLowerCase() ?? ''
        : '';
    final isAdBlockActiveForPage =
        isAdBlockGloballyEnabled &&
        host.isNotEmpty &&
        !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appBarBg = isDark ? const Color(0xFF172130) : Colors.white;
    final inputBg = isDark ? const Color(0xFF1B2230) : const Color(0xFFE7EBF2);
    final iconColor = isDark ? Colors.white : const Color(0xFF172033);
    final primaryColor = isDark
        ? const Color(0xFFA9BBFF)
        : const Color(0xFF3956D8);
    final borderColor = isDark ? Colors.transparent : const Color(0xFFE2E8F0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: appBarBg,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (!isStartPage) ...[
                // Back Button
                GestureDetector(
                  onTap: () {
                    final controller = ref
                        .read(tabsProvider.notifier)
                        .getController(activeTab.id);
                    controller?.goBack();
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    color: Colors.transparent,
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      color: iconColor,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Home Button
                GestureDetector(
                  onTap: () => _navigateToUrl('about:blank'),
                  child: Container(
                    width: 38,
                    height: 38,
                    color: Colors.transparent,
                    child: Icon(
                      Icons.home_outlined,
                      color: iconColor,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Search & URL Input
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isEditingUrl = true;
                      _urlController.text = isStartPage ? '' : activeTab.url;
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
                      color: inputBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isEditingUrl ? primaryColor : borderColor,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (!isStartPage) ...[
                          Icon(
                            isAdBlockActiveForPage
                                ? Icons.shield
                                : Icons.lock_outline,
                            color: isAdBlockActiveForPage
                                ? primaryColor
                                : const Color(0xFF717182),
                            size: 14,
                          ),
                          if (isAdBlockActiveForPage &&
                              activeTab.blockedCount > 0) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${activeTab.blockedCount}',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                        ] else ...[
                          const SizedBox(width: 12),
                          Icon(
                            Icons.search,
                            color: const Color(0xFF717182),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: _isEditingUrl
                              ? TextField(
                                  controller: _urlController,
                                  autofocus: true,
                                  style: TextStyle(
                                    color: iconColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  onChanged: _onUrlChanged,
                                  decoration: const InputDecoration(
                                    hintText: 'Tìm kiếm hoặc nhập địa chỉ web',
                                    hintStyle: TextStyle(
                                      color: Color(0xFF717182),
                                      fontSize: 13,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onSubmitted: _navigateToUrl,
                                  onEditingComplete: () =>
                                      setState(() => _isEditingUrl = false),
                                )
                              : Text(
                                  isStartPage
                                      ? 'Tìm kiếm hoặc nhập địa chỉ web'
                                      : activeTab.displayTitle,
                                  style: TextStyle(
                                    color: isStartPage
                                        ? const Color(0xFF717182)
                                        : iconColor,
                                    fontSize: 13,
                                    fontWeight: isStartPage
                                        ? FontWeight.normal
                                        : FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                        ),
                        if (activeTab != null && activeTab.isLoading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                Color(0xFFA9BBFF),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Tab Count Icon
              GestureDetector(
                onTap: _showTabManager,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: iconColor, width: 1.5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${tabs.length}',
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // Menu Button
              GestureDetector(
                onTap: _showMainMenu,
                child: Container(
                  width: 38,
                  height: 38,
                  color: Colors.transparent,
                  child: Icon(Icons.menu, color: iconColor, size: 24),
                ),
              ),
            ],
          ),
        ),
        const RunningDownloadsProgressBar(),
      ],
    );
  }

  void _showTabManager() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0B0F19),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => const SizedBox(
        height: 300,
        child: Center(
          child: Text('Tab Manager UI', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildTabBar(
    List<TabInstance> tabs,
    String? activeTabId,
    int maxTabs,
    SubscriptionState subscription,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDark ? const Color(0xFF151B2C) : const Color(0xFFF1F5F9),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _addNewTab,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Icon(
                  Icons.add,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(TabInstance tab, bool isActive) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveTextColor = isDark ? Colors.white70 : const Color(0xFF4B5563);
    final inactiveIconColor = isDark ? Colors.white38 : const Color(0xFF9CA3AF);

    return GestureDetector(
      onTap: () => _switchTab(tab.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tab.isSuspended) ...[
              Icon(Icons.circle_outlined, size: 12, color: inactiveIconColor),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                tab.isSuspended ? 'Tab đang tạm dừng' : tab.displayTitle,
                style: TextStyle(
                  color: isActive
                      ? Theme.of(context).colorScheme.primary
                      : inactiveTextColor,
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
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close, size: 14, color: inactiveIconColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF3F4F6);
    final cardColor = isDark ? const Color(0xFF111111) : Colors.white;
    final textColor = Theme.of(context).colorScheme.primary;

    return ColoredBox(
      color: bgColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Quick Links Title
            Text(
              'Lối tắt',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Quick Action Grid
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.8,
                children: [
                  _buildSiteShortcut(
                    'Facebook',
                    'https://facebook.com',
                    Icons.facebook,
                    Colors.blue,
                  ),
                  _buildSiteShortcut(
                    'Instagram',
                    'https://instagram.com',
                    Icons.camera_alt,
                    Colors.pink,
                  ),
                  _buildSiteShortcut(
                    'WhatsApp',
                    'https://whatsapp.com',
                    Icons.chat,
                    Colors.green,
                  ),
                  _buildSiteShortcut(
                    'TikTok',
                    'https://tiktok.com',
                    Icons.tiktok,
                    textColor,
                  ),
                  _buildSiteShortcut(
                    'Twitter',
                    'https://twitter.com',
                    Icons.close,
                    textColor,
                  ),
                  _buildSiteShortcut(
                    'Dailymotion',
                    'https://dailymotion.com',
                    Icons.play_circle_filled,
                    Colors.blueGrey,
                  ),
                  _buildSiteShortcut(
                    'Vimeo',
                    'https://vimeo.com',
                    Icons.ondemand_video,
                    Colors.lightBlue,
                  ),
                  _buildSiteShortcut(
                    'Tubidy',
                    'https://tubidy.mobi',
                    Icons.music_note,
                    Colors.cyan,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Core Features Title
            Text(
              'Công cụ',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Core Features Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildCoreFeatureCard(
                  title: 'Dán Link',
                  subtitle: 'Tải nhanh từ URL',
                  icon: Icons.content_paste,
                  color: Colors.orange,
                  onTap: () => Navigator.pushNamed(context, '/paste-download'),
                ),
                _buildCoreFeatureCard(
                  title: 'Tải Âm Thanh',
                  subtitle: 'Trích xuất MP3',
                  icon: Icons.music_note,
                  color: Colors.purple,
                  onTap: () => Navigator.pushNamed(context, '/paste-download'),
                ),
                _buildCoreFeatureCard(
                  title: 'Trình Duyệt',
                  subtitle: 'Tự động bắt link',
                  icon: Icons.public,
                  color: Colors.blue,
                  onTap: () {
                    // Focus on search bar to start browsing
                    setState(() {
                      _isEditingUrl = true;
                    });
                  },
                ),
                _buildCoreFeatureCard(
                  title: 'Nén Video',
                  subtitle: 'Giảm dung lượng',
                  icon: Icons.compress,
                  color: Colors.grey,
                  isComingSoon: true,
                  onTap: () {},
                ),
              ],
            ),

            const SizedBox(height: 48),

            // Banner Placeholder at bottom
            Container(
              height: 60,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFDDF3FB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  'Banner Quảng Cáo',
                  style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.black54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCoreFeatureCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isComingSoon = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF151B2C) : Colors.white;

    return GestureDetector(
      onTap: isComingSoon ? null : onTap,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: isComingSoon
              ? Border.all(color: Colors.grey.withValues(alpha: 0.3))
              : null,
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isComingSoon
                          ? Colors.grey.withValues(alpha: 0.2)
                          : color.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: isComingSoon ? Colors.grey : color,
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: TextStyle(
                      color: isComingSoon
                          ? Colors.grey
                          : (isDark ? Colors.white : Colors.black87),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isComingSoon)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Sắp ra mắt',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSiteShortcut(
    String name,
    String url,
    IconData icon,
    Color iconColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF111111) : Colors.white;
    final textColor = Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: () => _navigateToUrl(url),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(8), // 8px border radius!
              border: Border.all(
                color: isDark ? Colors.white12 : Colors.black12,
              ),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Navigation methods
  void _navigateToUrl(String url) {
    final activeTabId = ref.read(activeTabIdProvider);
    final normalized = _normalizeUrl(url);
    if (activeTabId != null) {
      ref.read(tabsProvider.notifier).updateUrl(activeTabId, normalized);

      // Load the URL using the active tab webview controller
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(activeTabId);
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
    if (input.contains('.') &&
        !input.contains(' ') &&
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
    ref.read(tabsProvider.notifier).addTab('about:blank');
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
    return ColoredBox(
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
                  leading: Icon(
                    Icons.search,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  title: Text(
                    suggestion,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  trailing: const Icon(
                    Icons.north_west,
                    color: Colors.white24,
                    size: 16,
                  ),
                  onTap: () {
                    _urlController.text = suggestion;
                    _navigateToUrl(suggestion);
                  },
                );
              },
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Download Options',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              currentUrl.isEmpty
                  ? 'Choose what to download'
                  : Uri.tryParse(currentUrl)?.host ?? currentUrl,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),

            // Auto-detected videos section
            if (detectedMedia.isNotEmpty) ...[
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: Theme.of(context).colorScheme.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${detectedMedia.length} video(s) detected',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...detectedMedia
                  .take(3)
                  .map((url) => _buildDetectedVideoTile(ctx, url)),
              const Divider(color: Colors.white12, height: 24),
            ],

            // Manual options
            _buildDownloadOptionTile(
              ctx,
              icon: Icons.link,
              color: Theme.of(context).colorScheme.primary,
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
                  Navigator.pushNamed(context, '/subscription');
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
        border: Border.all(
          color: const Color(0xFFFF3B30).withValues(alpha: 0.3),
        ),
      ),
      child: ListTile(
        leading: const Icon(
          Icons.video_file,
          color: Color(0xFFFF3B30),
          size: 28,
        ),
        title: Text(
          filename.isNotEmpty ? filename : 'Video from $host',
          style: const TextStyle(color: Colors.white, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          host,
          style: const TextStyle(color: Colors.white38, fontSize: 11),
        ),
        trailing: ElevatedButton(
          onPressed: () {
            _showQualityPickerForDetected(
              context,
              url,
              filename.isNotEmpty ? filename : 'Video từ $host',
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4F46E5), // Indigo
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Chọn chất lượng',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  void _showQualityPickerForDetected(
    BuildContext context,
    String url,
    String defaultTitle,
  ) {
    // Interception supplies a URL only; the rest of this metadata is unknown.
    final baseFormat = ExtractFormat(
      url: url,
      ext: _extensionFromUrl(url) ?? 'unknown',
      quality: 'unknown',
      size: null,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E293B)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: QualityPickerSheet(
          formats: [baseFormat],
          videoTitle: defaultTitle,
          siteName: Uri.tryParse(url)?.host ?? 'Web',
        ),
      ),
    );
  }

  String? _extensionFromUrl(String url) {
    final path = Uri.tryParse(url)?.path ?? '';
    final extension = path.split('.').last.trim();
    return path.contains('.') && extension.isNotEmpty ? extension : null;
  }

  Widget _buildDownloadOptionTile(
    BuildContext ctx, {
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
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white24,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBookmarkSheet() async {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId == null) return;
    final tabs = ref.read(tabsProvider);
    final activeTab = tabs.firstWhere((t) => t.id == activeTabId);

    final url = activeTab.url;
    final title = activeTab.title.isNotEmpty ? activeTab.title : url;
    final titleCtrl = TextEditingController(text: title);

    // We get all folders to let user select
    final bookmarksAsync = ref.read(bookmarksProvider);
    List<BookmarkItem> folders = [];
    if (bookmarksAsync is AsyncData) {
      folders = bookmarksAsync.value!.where((b) => b.isFolder).toList();
    }

    String? selectedFolderId; // null = Thư mục gốc

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateSheet) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Thêm Dấu trang',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Tên',
                      labelStyle: TextStyle(color: Colors.white54),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    initialValue: selectedFolderId,
                    dropdownColor: const Color(0xFF1E293B),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Thư mục',
                      labelStyle: TextStyle(color: Colors.white54),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Thư mục gốc'),
                      ),
                      ...folders.map(
                        (f) =>
                            DropdownMenuItem(value: f.id, child: Text(f.title)),
                      ),
                    ],
                    onChanged: (val) {
                      setStateSheet(() {
                        selectedFolderId = val;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        child: const Text(
                          'Hủy',
                          style: TextStyle(color: Colors.white54),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                        ),
                        child: const Text(
                          'Lưu',
                          style: TextStyle(color: Colors.black),
                        ),
                        onPressed: () {
                          final name = titleCtrl.text.trim();
                          if (name.isNotEmpty) {
                            final newItem = BookmarkItem(
                              id: DateTime.now().millisecondsSinceEpoch
                                  .toString(),
                              url: url,
                              title: name,
                              createdAt: DateTime.now(),
                              isFolder: false,
                              parentId: selectedFolderId,
                            );
                            ref
                                .read(bookmarksProvider.notifier)
                                .addBookmark(newItem);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Đã lưu dấu trang')),
                            );
                          }
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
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
              leading: Icon(
                Icons.history,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Lịch sử',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/history');
              },
            ),
            ListTile(
              leading: Icon(
                Icons.star_border,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Thêm vào Dấu trang',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _showAddBookmarkSheet();
              },
            ),
            ListTile(
              leading: Icon(
                Icons.bookmark,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Quản lý Dấu trang',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/bookmarks');
              },
            ),
            ListTile(
              leading: Icon(
                Icons.settings,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Cài đặt tải & bộ nhớ',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/settings');
              },
            ),
            ListTile(
              leading: Icon(
                Icons.menu_book,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Hướng dẫn sử dụng',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _showUserGuide();
              },
            ),
            ListTile(
              leading: Icon(
                Icons.help,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Trợ giúp & Pháp lý',
                style: TextStyle(color: Colors.white),
              ),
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
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[700],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.menu_book,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Hướng dẫn sử dụng',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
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
                        data: Theme.of(
                          ctx,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: const ExpansionTile(
                          iconColor: Color(0xFF10B981),
                          collapsedIconColor: Colors.white70,
                          leading: Icon(Icons.shield, color: Color(0xFF10B981)),
                          title: Text(
                            'Chặn quảng cáo & Khiên bảo vệ',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• Bật/Tắt toàn cục:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Vào Menu -> Settings -> Bật/Tắt "Chặn quảng cáo" để kích hoạt bộ lọc toàn cục cho trình duyệt.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Chiếc khiên trên thanh địa chỉ:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Khi duyệt web, nhấn vào icon chiếc khiên bên cạnh URL để Bật/Tắt chặn quảng cáo hoặc popup cho RIÊNG trang đó. Hữu ích khi trang web bị lỗi hiển thị do chặn quảng cáo.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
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
                        data: Theme.of(
                          ctx,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: const ExpansionTile(
                          iconColor: Color(0xFFEF4444),
                          collapsedIconColor: Colors.white70,
                          leading: Icon(Icons.lock, color: Color(0xFFEF4444)),
                          title: Text(
                            'Kho bảo mật & PIN ngụy trang',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• Kho chứa video riêng tư:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Vào Menu -> Files -> Chọn tệp tin -> Chuyển vào Vault. Tệp tin sẽ được mã hóa AES-256 an toàn tuyệt đối và ẩn khỏi thư viện hệ thống.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• PIN ngụy trang (Decoy PIN):',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Khi thiết lập mã PIN của Vault, bạn có thể tạo thêm một "Mã PIN giả". Nếu người khác yêu cầu mở kho, hãy nhập mã PIN giả này. App sẽ mở ra một kho giả lập chứa các video phong cảnh thông thường để bảo vệ dữ liệu gốc của bạn.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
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
                        data: Theme.of(
                          ctx,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: Theme.of(context).colorScheme.primary,
                          collapsedIconColor: Colors.white70,
                          leading: Icon(
                            Icons.download,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(
                            'Tải video tốc độ cao',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• Tải tự động từ trình duyệt:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Khi xem video tại bất cứ trang web nào, một nút tải nổi màu đỏ "Download" sẽ xuất hiện. Nhấn nút để chọn các tùy chọn tải lưu trữ.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Paste & Download:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Nếu có link video sao chép sẵn, hãy vào Menu -> Downloader -> Dán link và bấm Tải về để bắt link tự động.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Giới hạn hàng đợi tải:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'App hỗ trợ tải tối đa 3 tệp cùng lúc để tối ưu băng thông. Các tệp tiếp theo sẽ tự động nằm trong hàng chờ (Queue) và được bắt đầu tải lần lượt khi tệp trước hoàn tất.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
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
              title: const Text(
                'Thông báo Bản quyền',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                legalService.showCopyrightDisclaimer(context);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.article,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Điều khoản Dịch vụ',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                legalService.showTermsOfService(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip, color: Color(0xFF10B981)),
              title: const Text(
                'Chính sách Bảo mật',
                style: TextStyle(color: Colors.white),
              ),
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
}
