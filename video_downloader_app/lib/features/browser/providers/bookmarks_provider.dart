import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class BookmarksNotifier extends AsyncNotifier<List<BookmarkItem>> {
  @override
  Future<List<BookmarkItem>> build() async {
    return await HistoryBookmarksService.instance.getBookmarks();
  }

  Future<void> addBookmark(BookmarkItem item) async {
    await HistoryBookmarksService.instance.addBookmark(item);
    state = AsyncValue.data(await HistoryBookmarksService.instance.getBookmarks());
  }

  Future<void> removeBookmark(String id) async {
    await HistoryBookmarksService.instance.removeBookmark(id);
    state = AsyncValue.data(await HistoryBookmarksService.instance.getBookmarks());
  }

  Future<void> updateBookmark(BookmarkItem item) async {
    await HistoryBookmarksService.instance.updateBookmark(item);
    state = AsyncValue.data(await HistoryBookmarksService.instance.getBookmarks());
  }
}

final bookmarksProvider = AsyncNotifierProvider<BookmarksNotifier, List<BookmarkItem>>(BookmarksNotifier.new);
