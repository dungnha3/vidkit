import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class BookmarksNotifier extends AsyncNotifier<List<BookmarkItem>> {
  @override
  Future<List<BookmarkItem>> build() async {
    return ref.watch(historyBookmarksProvider).getBookmarks();
  }

  Future<BookmarkAddResult> addBookmark(BookmarkItem item) async {
    final service = ref.read(historyBookmarksProvider);
    final result = await service.addBookmark(item);
    if (result.status == BookmarkAddStatus.added) {
      state = AsyncData(await service.getBookmarks(reload: true));
    }
    return result;
  }

  Future<void> removeBookmark(String id) async {
    await removeBookmarkResult(id);
  }

  Future<BookmarkDeleteResult> removeBookmarkResult(String id) async {
    final service = ref.read(historyBookmarksProvider);
    final result = await service.removeBookmark(id);
    state = AsyncData(await service.getBookmarks(reload: true));
    return result;
  }

  Future<void> updateBookmark(BookmarkItem item) async {
    final result = await updateBookmarkResult(item);
    if (result == BookmarkUpdateResult.missing) return;
  }

  Future<BookmarkUpdateResult> updateBookmarkResult(BookmarkItem item) async {
    final service = ref.read(historyBookmarksProvider);
    final result = await service.updateBookmark(item);
    if (result == BookmarkUpdateResult.updated) {
      state = AsyncData(await service.getBookmarks(reload: true));
    }
    return result;
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    try {
      state = AsyncData(
        await ref.read(historyBookmarksProvider).getBookmarks(reload: true),
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final bookmarksProvider =
    AsyncNotifierProvider<BookmarksNotifier, List<BookmarkItem>>(
      BookmarksNotifier.new,
      retry: (_, _) => null,
    );
