import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/bookmarks_provider.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(bookmarksProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Bookmarks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF151B2C),
      ),
      body: bookmarks.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bookmark_border, size: 48, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  Text('No bookmarks yet', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
                  const SizedBox(height: 8),
                  Text('Tap ★ in the browser to bookmark a page',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bookmarks.length,
              separatorBuilder: (_, _) => const Divider(color: Color(0xFF293244), height: 1),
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
                        style: const TextStyle(color: Color(0xFFF9FAFB), fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    subtitle: Text(item.url,
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    leading: const Icon(Icons.bookmark, color: Color(0xFFFF3B30), size: 20),
                  ),
                );
              },
            ),
    );
  }
}
