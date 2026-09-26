import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class _FakeBookmarksNotifier extends BookmarksNotifier {
  _FakeBookmarksNotifier(this.items);

  List<BookmarkItem> items;

  @override
  Future<List<BookmarkItem>> build() async => items;

  @override
  Future<void> updateBookmark(BookmarkItem updatedItem) async {
    items = [
      for (final item in items)
        if (item.id == updatedItem.id) updatedItem else item,
    ];
    state = AsyncData(items);
  }
}

BookmarkItem _folder(String id, {String? parentId}) => BookmarkItem(
  id: id,
  title: id,
  createdAt: DateTime(2026),
  isFolder: true,
  parentId: parentId,
);

void main() {
  test('bookmarkFolderPath distinguishes equal names and stops cycles safely', () {
    final work = _folder('work');
    final personal = _folder('personal');
    final workVideos = BookmarkItem(
      id: 'work-videos',
      title: 'Videos',
      createdAt: DateTime(2026),
      isFolder: true,
      parentId: work.id,
    );
    final personalVideos = BookmarkItem(
      id: 'personal-videos',
      title: 'Videos',
      createdAt: DateTime(2026),
      isFolder: true,
      parentId: personal.id,
    );
    final items = {
      for (final item in [work, personal, workVideos, personalVideos]) item.id: item,
    };
    expect(bookmarkFolderPath(workVideos, items), 'work › Videos');
    expect(bookmarkFolderPath(personalVideos, items), 'personal › Videos');

    final cycleA = _folder('cycle-a', parentId: 'cycle-b');
    final cycleB = _folder('cycle-b', parentId: 'cycle-a');
    expect(
      bookmarkFolderPath(cycleA, {'cycle-a': cycleA, 'cycle-b': cycleB}),
      'cycle-b › cycle-a',
    );
  });

  Widget buildApp(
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

  Future<void> openMoveSheet(WidgetTester tester, String itemTitle) async {
    await tester.tap(find.bySemanticsLabel('Options for $itemTitle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Move'), findsOneWidget);
    await tester.tap(find.text('Move'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
  }

  testWidgets('folder move excludes itself and descendants and supports root', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final textScale = ValueNotifier(1.0);
    addTearDown(textScale.dispose);
    final notifier = _FakeBookmarksNotifier([
      _folder('Source'),
      _folder('Parent', parentId: 'Source'),
      _folder('Child', parentId: 'Parent'),
      _folder('Nested', parentId: 'Child'),
      _folder('Peer'),
    ]);

    await tester.pumpWidget(buildApp(notifier, textScale: textScale));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Open folder Source'));
    await tester.pump();
    await openMoveSheet(tester, 'Parent');
    textScale.value = 2;
    await tester.pump();

    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Move to')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Root folder')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Child')),
      findsNothing,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Nested')),
      findsNothing,
    );

    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Root folder')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      notifier.items.singleWhere((item) => item.id == 'Parent').parentId,
      isNull,
    );
    expect(find.text('Moved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bookmark move persists the selected folder', (tester) async {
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
    final notifier = _FakeBookmarksNotifier([bookmark, _folder('Peer')]);

    await tester.pumpWidget(buildApp(notifier));
    await tester.pump();
    await openMoveSheet(tester, 'Saved page');
    final sheet = find.byType(BottomSheet);
    await tester.tap(find.descendant(of: sheet, matching: find.text('Peer')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      notifier.items.singleWhere((item) => item.id == 'bookmark').parentId,
      'Peer',
    );
    expect(find.text('Moved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
