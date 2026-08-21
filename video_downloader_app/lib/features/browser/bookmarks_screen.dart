import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  String? currentFolderId;
  List<String> folderStack = [];

  void _goBackFolder() {
    if (folderStack.isEmpty) return;
    setState(() {
      folderStack.removeLast();
      currentFolderId = folderStack.isEmpty ? null : folderStack.last;
    });
  }

  void _enterFolder(String folderId) {
    setState(() {
      folderStack.add(folderId);
      currentFolderId = folderId;
    });
  }

  void _showCreateFolderDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Thư mục mới', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Tên thư mục',
            hintStyle: TextStyle(color: Colors.white54),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('Tạo', style: TextStyle(color: Colors.black)),
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                final newItem = BookmarkItem(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: name,
                  createdAt: DateTime.now(),
                  isFolder: true,
                  parentId: currentFolderId,
                );
                ref.read(bookmarksProvider.notifier).addBookmark(newItem);
              }
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _showBookmarkActionSheet(
    BookmarkItem item,
    List<BookmarkItem> allItems,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF151B2C) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  item.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Divider(color: Colors.white10, height: 24),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Đổi tên'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showRenameDialog(item);
                },
              ),
              if (!item.isFolder)
                ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text('Sửa liên kết (URL)'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditUrlDialog(item);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.drive_file_move_outline),
                title: const Text('Di chuyển'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showMoveDialog(item, allItems);
                },
              ),
              const Divider(color: Colors.white10),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever,
                  color: Color(0xFFEF4444),
                ),
                title: const Text(
                  'Xóa',
                  style: TextStyle(color: Color(0xFFEF4444)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ref.read(bookmarksProvider.notifier).removeBookmark(item.id);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _showRenameDialog(BookmarkItem item) {
    final ctrl = TextEditingController(text: item.title);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Đổi tên', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('Đổi', style: TextStyle(color: Colors.black)),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                ref
                    .read(bookmarksProvider.notifier)
                    .updateBookmark(item.copyWith(title: ctrl.text.trim()));
              }
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _showEditUrlDialog(BookmarkItem item) {
    final ctrl = TextEditingController(text: item.url);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text(
          'Sửa liên kết',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('Lưu', style: TextStyle(color: Colors.black)),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                ref
                    .read(bookmarksProvider.notifier)
                    .updateBookmark(item.copyWith(url: ctrl.text.trim()));
              }
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _showMoveDialog(BookmarkItem item, List<BookmarkItem> allItems) {
    final folders = allItems
        .where((b) => b.isFolder && b.id != item.id)
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Di chuyển đến',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Divider(color: Colors.white10, height: 24),
              ListTile(
                leading: Icon(
                  Icons.home,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Thư mục gốc'),
                onTap: () {
                  // Actually copyWith cannot set to null if we pass null directly (it uses fallback),
                  // wait, we can't easily nullify parentId with copyWith unless we modify it.
                  // For now, let's create a new item.
                  final newItem = BookmarkItem(
                    id: item.id,
                    url: item.url,
                    title: item.title,
                    thumbnail: item.thumbnail,
                    parentId: null,
                    isFolder: item.isFolder,
                    iconUrl: item.iconUrl,
                    createdAt: item.createdAt,
                    metadata: item.metadata,
                  );
                  ref.read(bookmarksProvider.notifier).updateBookmark(newItem);
                  Navigator.pop(ctx);
                },
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: folders.length,
                  itemBuilder: (_, i) {
                    final folder = folders[i];
                    return ListTile(
                      leading: const Icon(Icons.folder, color: Colors.amber),
                      title: Text(folder.title),
                      onTap: () {
                        final newItem = BookmarkItem(
                          id: item.id,
                          url: item.url,
                          title: item.title,
                          thumbnail: item.thumbnail,
                          parentId: folder.id,
                          isFolder: item.isFolder,
                          iconUrl: item.iconUrl,
                          createdAt: item.createdAt,
                          metadata: item.metadata,
                        );
                        ref
                            .read(bookmarksProvider.notifier)
                            .updateBookmark(newItem);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookmarksAsync = ref.watch(bookmarksProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: folderStack.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _goBackFolder,
              )
            : null,
        title: Text(
          folderStack.isEmpty ? 'Dấu trang' : 'Thư mục con',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: _showCreateFolderDialog,
          ),
        ],
      ),
      body: bookmarksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(AppLocalizations.of(context)!.contentLoadFailed),
        ),
        data: (allItems) {
          final currentItems = allItems
              .where((b) => b.parentId == currentFolderId)
              .toList();

          // Sort: Folders first, then items
          currentItems.sort((a, b) {
            if (a.isFolder && !b.isFolder) return -1;
            if (!a.isFolder && b.isFolder) return 1;
            return a.title.compareTo(b.title);
          });

          if (currentItems.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    folderStack.isEmpty
                        ? Icons.bookmark_border
                        : Icons.folder_open,
                    size: 48,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Trống',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (folderStack.isEmpty)
                    Text(
                      'Nhấn ★ trên trình duyệt để lưu trang',
                      style: TextStyle(
                        color: isDark ? Colors.grey[500] : Colors.grey[700],
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: currentItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final item = currentItems[i];
              return Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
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
                  subtitle: item.isFolder
                      ? null
                      : Text(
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
                  leading: Container(
                    width: 40,
                    height: 40,
                    padding: item.isFolder
                        ? const EdgeInsets.all(8)
                        : EdgeInsets.zero,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: item.isFolder
                        ? const Icon(
                            Icons.folder,
                            color: Colors.amber,
                            size: 24,
                          )
                        : (item.url.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    'https://www.google.com/s2/favicons?domain=${Uri.parse(item.url).host}&sz=64',
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Icon(
                                      Icons.public,
                                      color: isDark
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.primary
                                          : Colors.blue,
                                      size: 20,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.bookmark,
                                  color: isDark
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.blue,
                                  size: 20,
                                )),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () => _showBookmarkActionSheet(item, allItems),
                  ),
                  onTap: () {
                    if (item.isFolder) {
                      _enterFolder(item.id);
                    } else {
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
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
