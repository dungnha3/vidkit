import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../providers/bookmarks_provider.dart';
import '../providers/app_providers.dart';
import '../providers/tabs_provider.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(bookmarksProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Bookmarks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
      ),
      body: bookmarks.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bookmark_border, size: 48, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text('No bookmarks yet', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 16)),
                  const SizedBox(height: 8),
                  Text('Tap ★ in the browser to bookmark a page',
                      style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[700], fontSize: 13)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bookmarks.length,
              separatorBuilder: (_, _) => Divider(color: isDark ? const Color(0xFF293244) : const Color(0xFFE5E7EB), height: 1),
              itemBuilder: (_, i) {
                final item = bookmarks[i];
                return Dismissible(
                  key: ValueKey(item.url),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: Colors.red.shade900,
                    child: const Icon(Icons.delete_outline, color: Colors.white),
                  ),
                  onDismissed: (_) => ref.read(bookmarksProvider.notifier).remove(item.url),
                  child: ListTile(
                    title: Text(item.title,
                        style: TextStyle(color: onSurfaceColor, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    subtitle: Text(item.url,
                        style: TextStyle(color: isDark ? const Color(0xFF9CA3AF) : Colors.grey[600], fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    leading: const Icon(Icons.bookmark, color: Color(0xFFFF3B30), size: 20),
                    onTap: () {
                      ref.read(tabIndexProvider.notifier).setIndex(0);
                      final activeTabId = ref.read(activeTabIdProvider);
                      final webViewController = ref.read(webViewControllerProvider);

                      if (activeTabId == null) {
                        ref.read(tabsProvider.notifier).addTab(item.url);
                      } else {
                        if (webViewController != null) {
                          webViewController.loadUrl(urlRequest: URLRequest(url: WebUri(item.url)));
                        } else {
                          ref.read(tabsProvider.notifier).updateUrl(activeTabId, item.url);
                        }
                      }
                      Navigator.of(context).pop();
                    },
                  ),
                );
              },
            ),
    );
  }
}
