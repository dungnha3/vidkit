import 'paste_and_download_screen.dart';// FIXED: New widget for the home page content with special handling for certain bookmarks
class _HomePageContent extends ConsumerWidget {
  const _HomePageContent();

  // Define special bookmarks that will open the dedicated paste screen
  static const Map<String, dynamic> specialBookmarks = {
    'Facebook': {'icon': Icons.facebook, 'color': Color(0xFF1877F2)},
    'Instagram': {'icon': Icons.camera_alt, 'color': Color(0xFFE4405F)},
    'TikTok': {'icon': Icons.music_note, 'color': Colors.black},
  };

  void _onBookmarkTap(BuildContext context, WidgetRef ref, Bookmark bookmark) {
    if (specialBookmarks.containsKey(bookmark.title)) {
      final config = specialBookmarks[bookmark.title]!;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PasteAndDownloadScreen(
            siteName: bookmark.title,
            siteIcon: config['icon'],
            siteColor: config['color'],
          ),
        ),
      );
    } else {
      // Normal bookmark: open in webview
      final activeTabId = ref.read(activeTabIdProvider);
      final webViewController = ref.read(webViewControllerProvider);
      if (webViewController != null) {
        webViewController.loadUrl(urlRequest: URLRequest(url: WebUri(bookmark.url)));
      } else if (activeTabId != null) {
        ref.read(tabsProvider.notifier).updateUrl(activeTabId, bookmark.url);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(bookmarksProvider);
    final history = ref.watch(historyProvider);

    // Create a combined list for the grid
    final gridItems = [
      ...specialBookmarks.keys.map((k) => Bookmark(id: k, title: k, url: '')),
      ...bookmarks.where((b) => !specialBookmarks.containsKey(b.title)),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader('Quick Download', () {}),
        const SizedBox(height: 8),
        _buildLinkGrid(context, ref, gridItems.take(8).toList()),
        
        const SizedBox(height: 24),

        _buildSectionHeader('Recent History', () {
           Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
        }),
        const SizedBox(height: 8),
        if (history.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24.0),
            child: Center(child: Text('Your browsing history is empty.', style: TextStyle(color: Colors.grey))),
          ),
        if (history.isNotEmpty)
          ...history.take(5).map((item) => _buildHistoryItem(context, ref, item)),
      ],
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        if (title != 'Quick Download')
          TextButton(onPressed: onViewAll, child: const Text('View All')),
      ],
    );
  }

  Widget _buildLinkGrid(BuildContext context, WidgetRef ref, List<Bookmark> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isSpecial = specialBookmarks.containsKey(item.title);
        final iconData = isSpecial ? specialBookmarks[item.title]!['icon'] : Icons.bookmark;
        final color = isSpecial ? specialBookmarks[item.title]!['color'] : const Color(0xFF1E293B);

        return GestureDetector(
          onTap: () => _onBookmarkTap(context, ref, item),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color,
                child: Icon(iconData, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                item.title, 
                maxLines: 1, 
                overflow: TextOverflow.ellipsis, 
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryItem(BuildContext context, WidgetRef ref, HistoryItem item) {
    return ListTile(
      leading: const Icon(Icons.history, color: Colors.grey),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
      subtitle: Text(item.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey)),
      contentPadding: EdgeInsets.zero,
      onTap: () {
        final activeTabId = ref.read(activeTabIdProvider);
        final webViewController = ref.read(webViewControllerProvider);
        if (webViewController != null) {
            webViewController.loadUrl(urlRequest: URLRequest(url: WebUri(item.url)));
        } else if (activeTabId != null) {
            ref.read(tabsProvider.notifier).updateUrl(activeTabId, item.url);
        }
      },
    );
  }
}

