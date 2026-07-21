import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Lịch sử duyệt web', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep, size: 20, color: onSurfaceColor),
              onPressed: () => ref.read(historyProvider.notifier).clear(),
            ),
        ],
      ),
      body: history.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 48, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text('Chưa có lịch sử duyệt web', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 16)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final item = history[i];
                return Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text(item.title, style: TextStyle(color: onSurfaceColor, fontSize: 14, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(item.url, style: TextStyle(color: isDark ? const Color(0xFF9CA3AF) : Colors.grey[600], fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.language, color: isDark ? const Color(0xFF9CA3AF) : Colors.grey[700], size: 20),
                    ),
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
