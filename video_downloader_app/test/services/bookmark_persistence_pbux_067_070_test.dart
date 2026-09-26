import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class _FakeBookmarksStore implements BookmarksStore {
  _FakeBookmarksStore({this.encoded, this.durableEncoded});

  String? encoded;
  final writes = <String>[];
  Object? writeError;
  bool returnFalse = false;
  String? durableEncoded;
  bool commitDurableBeforeFailure = false;

  @override
  Future<String?> read({bool reload = false}) async =>
      reload ? (durableEncoded ?? encoded) : encoded;

  @override
  Future<bool> write(String encodedBookmarks) async {
    if (writeError != null) throw writeError!;
    writes.add(encodedBookmarks);
    encoded = encodedBookmarks;
    if (commitDurableBeforeFailure) durableEncoded = encodedBookmarks;
    if (returnFalse) return false;
    return true;
  }
}

BookmarkItem _bookmark({String id = 'one', String url = 'https://example.com/one'}) {
  return BookmarkItem(
    id: id,
    title: id,
    url: url,
    createdAt: DateTime(2026, 9, 1),
  );
}

void main() {
  test('missing and empty bookmark stores are valid empty data', () async {
    for (final encoded in <String?>[null, '[]']) {
      final service = HistoryBookmarksService(
        bookmarksStore: _FakeBookmarksStore(encoded: encoded),
      );
      expect(await service.getBookmarks(), isEmpty);
    }
  });

  test('malformed bookmark records fail closed without replacement writes', () async {
    final store = _FakeBookmarksStore(encoded: jsonEncode([
      _bookmark().toJson(),
      {'id': 'bad', 'title': 'Missing date', 'url': 'https://bad', 'isFolder': false},
    ]));
    final service = HistoryBookmarksService(bookmarksStore: store);
    await expectLater(service.getBookmarks(), throwsA(isA<BookmarkLoadException>()));
    await expectLater(
      service.addBookmark(_bookmark(id: 'new', url: 'https://example.com/new')),
      throwsA(isA<BookmarkLoadException>()),
    );
    expect(store.writes, isEmpty);
  });

  test('duplicate add returns authoritative existing item and performs no write', () async {
    final existing = _bookmark();
    final store = _FakeBookmarksStore(
      encoded: jsonEncode([existing.toJson()]),
    );
    final service = HistoryBookmarksService(bookmarksStore: store);
    final result = await service.addBookmark(
      _bookmark(id: 'requested', url: existing.url),
    );
    expect(result.status, BookmarkAddStatus.duplicate);
    expect(result.existing?.id, existing.id);
    expect(store.writes, isEmpty);
  });

  test('successful add/update persist before typed success and missing update writes nothing', () async {
    final store = _FakeBookmarksStore();
    final service = HistoryBookmarksService(bookmarksStore: store);
    final added = await service.addBookmark(_bookmark());
    expect(added.status, BookmarkAddStatus.added);
    expect(store.writes, hasLength(1));
    final updated = await service.updateBookmark(_bookmark(id: 'one', url: 'https://example.com/two'));
    expect(updated, BookmarkUpdateResult.updated);
    expect(store.writes, hasLength(2));
    final missing = await service.updateBookmark(_bookmark(id: 'missing'));
    expect(missing, BookmarkUpdateResult.missing);
    expect(store.writes, hasLength(2));
  });

  test('provider load failure remains error and explicit reload recovers', () async {
    final store = _FakeBookmarksStore(encoded: '{bad');
    final service = HistoryBookmarksService(bookmarksStore: store);
    final container = ProviderContainer(
      overrides: [historyBookmarksProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(bookmarksProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(bookmarksProvider), isA<AsyncError<List<BookmarkItem>>>());
    store.encoded = '[]';
    await notifier.reload();
    expect(container.read(bookmarksProvider).value, isEmpty);
  });

  test('delete reconciles a false write after durable commit and verifies absence', () async {
    final bookmark = _bookmark();
    final initial = jsonEncode([bookmark.toJson()]);
    final store = _FakeBookmarksStore(
      encoded: initial,
      durableEncoded: initial,
    )
      ..returnFalse = true
      ..commitDurableBeforeFailure = true;
    final service = HistoryBookmarksService(bookmarksStore: store);

    expect(await service.removeBookmark(bookmark.id), BookmarkDeleteResult.deleted);
    expect(store.writes, hasLength(1));
  });

  test('delete reports already absent only from a reload-backed read', () async {
    final service = HistoryBookmarksService(bookmarksStore: _FakeBookmarksStore());
    expect(await service.removeBookmark('missing'), BookmarkDeleteResult.alreadyAbsent);
  });

  test('delete does not claim success when durable bytes retain the target', () async {
    final bookmark = _bookmark();
    final initial = jsonEncode([bookmark.toJson()]);
    final store = _FakeBookmarksStore(
      encoded: initial,
      durableEncoded: initial,
    )..returnFalse = true;
    final service = HistoryBookmarksService(bookmarksStore: store);

    await expectLater(
      service.removeBookmark(bookmark.id),
      throwsA(isA<StateError>()),
    );
  });
}
