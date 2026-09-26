import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

// Models the legacy preferences cache changing before a rejected platform write.
class _Store implements BookmarksStore {
  String durable = '[]';
  String cache = '[]';
  bool fail = false;
  Completer<void>? holdWrite;
  final writeStarted = Completer<void>();

  @override
  Future<String?> read({bool reload = false}) async {
    if (reload) cache = durable;
    return cache;
  }

  @override
  Future<bool> write(String value) async {
    cache = value;
    if (!writeStarted.isCompleted) writeStarted.complete();
    await holdWrite?.future;
    if (fail) return false;
    durable = value;
    return true;
  }
}

BookmarkItem _item(String id, {String? parent, bool folder = false}) =>
    BookmarkItem(id: id, title: id, url: folder ? '' : 'https://example.com/$id',
      createdAt: DateTime(2026), parentId: parent, isFolder: folder);

void main() {
  test('retry after rejected add persists instead of reporting cached duplicate', () async {
    final store = _Store()..fail = true;
    final service = HistoryBookmarksService(bookmarksStore: store);
    await expectLater(service.addBookmark(_item('a')), throwsStateError);
    store.fail = false;
    final result = await service.addBookmark(_item('a'));
    expect(result.status, BookmarkAddStatus.added);
    expect(jsonDecode(store.durable), hasLength(1));
  });

  test('failed rename cannot leak into a later successful unrelated save', () async {
    final store = _Store();
    final service = HistoryBookmarksService(bookmarksStore: store);
    await service.addBookmark(_item('a'));
    store.fail = true;
    await expectLater(service.updateBookmark(_item('a').copyWith(title: 'uncommitted')), throwsStateError);
    store.fail = false;
    await service.addBookmark(_item('b'));
    final rows = jsonDecode(store.durable) as List;
    expect(rows.singleWhere((row) => row['id'] == 'a')['title'], 'a');
  });

  test('overlapping delete and add cannot resurrect the deleted subtree', () async {
    final store = _Store();
    final service = HistoryBookmarksService(bookmarksStore: store);
    await service.addBookmark(_item('folder', folder: true));
    await service.addBookmark(_item('child', parent: 'folder'));
    store.holdWrite = Completer<void>();
    final deleting = service.removeBookmark('folder');
    final adding = service.addBookmark(_item('new'));
    store.holdWrite!.complete();
    await deleting;
    await adding;
    expect((jsonDecode(store.durable) as List).map((row) => row['id']), ['new']);
  });

  test('delete retry removes surviving descendants even if root is already absent', () async {
    final store = _Store();
    store.durable = store.cache = jsonEncode([
      _item('child', parent: 'folder', folder: true).toJson(),
      _item('grandchild', parent: 'child').toJson(),
      _item('other').toJson(),
    ]);
    final service = HistoryBookmarksService(bookmarksStore: store);
    await service.removeBookmark('folder');
    expect((jsonDecode(store.durable) as List).map((row) => row['id']), ['other']);
  });
}
