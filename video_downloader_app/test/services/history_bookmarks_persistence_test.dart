import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bookmark removal fails when preferences reject the write', () async {
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final bookmark = BookmarkItem(
      id: 'bookmark',
      title: 'Saved page',
      url: 'https://example.com',
      createdAt: DateTime(2026),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getAll') {
            return <String, Object>{
              'flutter.bookmarks_v2': jsonEncode([bookmark.toJson()]),
            };
          }
          if (call.method == 'setString') return false;
          return true;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await expectLater(
      HistoryBookmarksService.instance.removeBookmark(bookmark.id),
      throwsA(isA<StateError>()),
    );
  });
}
