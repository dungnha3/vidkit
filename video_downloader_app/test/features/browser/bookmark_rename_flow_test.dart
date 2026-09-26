import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';

class _FakeBookmarksNotifier extends BookmarksNotifier {
  _FakeBookmarksNotifier(this.item);

  BookmarkItem item;

  @override
  Future<List<BookmarkItem>> build() async => [item];

  @override
  Future<void> updateBookmark(BookmarkItem updatedItem) async {
    item = updatedItem;
    state = AsyncData([updatedItem]);
  }

  @override
  Future<BookmarkUpdateResult> updateBookmarkResult(BookmarkItem updatedItem) async {
    item = updatedItem;
    state = AsyncData([updatedItem]);
    return BookmarkUpdateResult.updated;
  }
}

void main() {
  testWidgets('rename validates and persists a trimmed localized name', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = BookmarkItem(
      id: 'folder',
      title: 'Old name',
      createdAt: DateTime(2026),
      isFolder: true,
    );
    final notifier = _FakeBookmarksNotifier(original);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [bookmarksProvider.overrideWith(() => notifier)],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BookmarksScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Options for Old name'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Rename'), findsOneWidget);

    await tester.tap(find.text('Rename'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(notifier.item.title, 'Old name');

    await tester.enterText(find.byType(TextFormField), '  Renamed  ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(notifier.item.title, 'Renamed');
    expect(find.text('Renamed'), findsWidgets);
    expect(find.text('Name updated'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rename dialog remains usable at 200 percent text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? savedName;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BookmarkRenameDialog(
              initialName: 'Old name',
              onCancel: () {},
              onSave: (name) async {
                savedName = name;
                return BookmarkUpdateResult.updated;
              },
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '  New name  ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();

    expect(savedName, 'New name');
    expect(tester.takeException(), isNull);
  });
}
