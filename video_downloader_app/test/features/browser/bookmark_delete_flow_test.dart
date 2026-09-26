import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class _FakeBookmarksNotifier extends BookmarksNotifier {
  _FakeBookmarksNotifier(
    this.items, {
    this.failNextDelete = false,
    this.deleteGate,
  });

  List<BookmarkItem> items;
  bool failNextDelete;
  final Completer<void>? deleteGate;

  @override
  Future<List<BookmarkItem>> build() async => items;

  @override
  Future<void> removeBookmark(String id) async {
    await removeBookmarkResult(id);
  }

  @override
  Future<BookmarkDeleteResult> removeBookmarkResult(String id) async {
    await deleteGate?.future;
    if (failNextDelete) {
      failNextDelete = false;
      throw StateError('storage unavailable');
    }

    final removedIds = <String>{id};
    var foundChild = true;
    while (foundChild) {
      foundChild = false;
      for (final item in items) {
        if (item.parentId != null &&
            removedIds.contains(item.parentId) &&
            removedIds.add(item.id)) {
          foundChild = true;
        }
      }
    }
    items = items.where((item) => !removedIds.contains(item.id)).toList();
    state = AsyncData(items);
    return BookmarkDeleteResult.deleted;
  }
}

BookmarkItem _folder(String id, {String? parentId}) => BookmarkItem(
  id: id,
  title: id,
  createdAt: DateTime(2026),
  isFolder: true,
  parentId: parentId,
);

Widget _buildApp(
  _FakeBookmarksNotifier notifier, {
  ValueNotifier<double>? textScale,
}) {
  return ProviderScope(
    overrides: [bookmarksProvider.overrideWith(() => notifier)],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: textScale == null
          ? null
          : (context, child) => ValueListenableBuilder<double>(
              valueListenable: textScale,
              builder: (context, scale, _) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
            ),
      home: const BookmarksScreen(),
    ),
  );
}

Future<void> _openDeleteDialog(WidgetTester tester, String itemTitle) async {
  await tester.tap(find.bySemanticsLabel('Options for $itemTitle'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('Delete'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets(
    'folder delete requires confirmation and explains descendant removal',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final textScale = ValueNotifier(1.0);
      addTearDown(textScale.dispose);
      final notifier = _FakeBookmarksNotifier([
        _folder('Parent'),
        _folder('Child', parentId: 'Parent'),
        BookmarkItem(
          id: 'saved-page',
          title: 'Saved page',
          url: 'https://example.com',
          parentId: 'Child',
          createdAt: DateTime(2026),
        ),
        _folder('Peer'),
      ]);

      await tester.pumpWidget(_buildApp(notifier, textScale: textScale));
      await tester.pump();
      await _openDeleteDialog(tester, 'Parent');
      textScale.value = 2;
      await tester.pump();

      expect(find.text('Delete Parent?'), findsOneWidget);
      expect(
        find.text(
          'This permanently deletes this folder and everything inside it.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Delete'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(notifier.items, hasLength(4));

      textScale.value = 1;
      await tester.pump();
      await _openDeleteDialog(tester, 'Parent');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(notifier.items.map((item) => item.id), ['Peer']);
      expect(find.text('Deleted'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed bookmark delete stays open and can be retried', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bookmark = BookmarkItem(
      id: 'bookmark',
      title: 'Saved page',
      url: 'https://example.com',
      createdAt: DateTime(2026),
    );
    final notifier = _FakeBookmarksNotifier([bookmark], failNextDelete: true);

    await tester.pumpWidget(_buildApp(notifier));
    await tester.pump();
    await _openDeleteDialog(tester, 'Saved page');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('The operation could not be completed. Please try again.'),
      findsOneWidget,
    );
    expect(notifier.items, hasLength(1));

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(notifier.items, isEmpty);
    expect(find.text('Deleted'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('delete cannot be dismissed while persistence is pending', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gate = Completer<void>();
    final notifier = _FakeBookmarksNotifier([
      BookmarkItem(
        id: 'bookmark',
        title: 'Saved page',
        url: 'https://example.com',
        createdAt: DateTime(2026),
      ),
    ], deleteGate: gate);

    await tester.pumpWidget(_buildApp(notifier));
    await tester.pump();
    await _openDeleteDialog(tester, 'Saved page');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pump();

    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(notifier.items, hasLength(1));

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(notifier.items, isEmpty);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Deleted'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
