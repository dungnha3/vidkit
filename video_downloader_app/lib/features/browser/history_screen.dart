import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  String _formatDateGroup(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'Hôm nay';
    if (target == yesterday) return 'Hôm qua';
    return '${target.day}/${target.month}/${target.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Lịch sử duyệt web',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
        actions: [
          historyAsync.maybeWhen(
            data: (history) => history.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.delete_sweep,
                      size: 20,
                      color: onSurfaceColor,
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: const Color(0xFF151B2C),
                          title: const Text(
                            'Xóa toàn bộ lịch sử?',
                            style: TextStyle(color: Colors.white),
                          ),
                          actions: [
                            TextButton(
                              child: const Text(
                                'Hủy',
                                style: TextStyle(color: Colors.white54),
                              ),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEF4444),
                              ),
                              child: const Text(
                                'Xóa',
                                style: TextStyle(color: Colors.white),
                              ),
                              onPressed: () {
                                ref.read(historyProvider.notifier).clear();
                                Navigator.pop(ctx);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  )
                : const SizedBox(),
            orElse: () => const SizedBox(),
          ),
        ],
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(AppLocalizations.of(context)!.contentLoadFailed),
        ),
        data: (history) {
          if (history.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 48, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text(
                    'Chưa có lịch sử duyệt web',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }

          // Group by date
          final Map<String, List<BrowserHistoryItem>> grouped = {};
          for (var item in history) {
            final groupKey = _formatDateGroup(item.visitedAt);
            grouped.putIfAbsent(groupKey, () => []).add(item);
          }

          final keys = grouped.keys.toList();

          return ListView.builder(
            itemCount: keys.length,
            padding: const EdgeInsets.only(bottom: 24),
            itemBuilder: (ctx, i) {
              final groupKey = keys[i];
              final items = grouped[groupKey]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                    child: Text(
                      groupKey,
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : Colors.grey[700],
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Colors.white10,
                    ),
                    itemBuilder: (ctx, j) {
                      final item = items[j];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: const Color(0xFFEF4444),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        ),
                        onDismissed: (_) {
                          ref.read(historyProvider.notifier).remove(item.id);
                        },
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              color: onSurfaceColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            item.url,
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : Colors.grey[600],
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(
                              'https://www.google.com/s2/favicons?domain=${Uri.parse(item.url).host}&sz=64',
                              width: 32,
                              height: 32,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.language,
                                color: isDark
                                    ? const Color(0xFF9CA3AF)
                                    : Colors.grey[700],
                                size: 24,
                              ),
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.close,
                              size: 20,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              ref
                                  .read(historyProvider.notifier)
                                  .remove(item.id);
                            },
                          ),
                          onTap: () {
                            ref.read(tabIndexProvider.notifier).setIndex(0);
                            final activeTabId = ref.read(activeTabIdProvider);
                            final webViewController = ref.read(
                              webViewControllerProvider,
                            );

                            if (activeTabId == null) {
                              ref.read(tabsProvider.notifier).addTab(item.url);
                            } else {
                              if (webViewController != null) {
                                webViewController.loadUrl(
                                  urlRequest: URLRequest(url: WebUri(item.url)),
                                );
                              } else {
                                ref
                                    .read(tabsProvider.notifier)
                                    .updateUrl(activeTabId, item.url);
                              }
                            }
                            Navigator.of(context).pop();
                          },
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
