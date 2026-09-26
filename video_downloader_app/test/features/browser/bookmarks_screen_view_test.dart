import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  Widget buildView({
    required AsyncValue<List<BookmarkItem>> bookmarks,
    required ValueChanged<BookmarkItem> onOpen,
    required ValueChanged<BookmarkItem> onShowActions,
    VoidCallback? onCreateFolder,
  }) {
    return MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(2)),
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BookmarksScreenView(
          bookmarks: bookmarks,
          currentFolderId: null,
          isNestedFolder: false,
          onBackFolder: () {},
          onCreateFolder: onCreateFolder ?? () {},
          onOpenItem: onOpen,
          onShowItemActions: onShowActions,
        ),
      ),
    );
  }

  testWidgets('bookmark list sorts safely and routes item actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026);
    final bookmark = BookmarkItem(
      id: 'bookmark',
      title: 'Example',
      url: 'https://%',
      createdAt: now,
    );
    final folder = BookmarkItem(
      id: 'folder',
      title: 'Folder A',
      createdAt: now,
      isFolder: true,
    );
    final opened = <String>[];
    final actionItems = <String>[];

    await tester.pumpWidget(
      buildView(
        bookmarks: AsyncData([bookmark, folder]),
        onOpen: (item) => opened.add(item.id),
        onShowActions: (item) => actionItems.add(item.id),
      ),
    );

    expect(find.text('Bookmarks'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      scaffold.backgroundColor,
      Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
    );
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(
      list.padding,
      const EdgeInsets.fromLTRB(
        UiSpacing.content,
        UiSpacing.content,
        UiSpacing.content,
        UiSpacing.section,
      ),
    );
    expect(
      tester.getTopLeft(find.text('Folder A')).dy,
      lessThan(tester.getTopLeft(find.text('Example')).dy),
    );

    await tester.tap(find.bySemanticsLabel('Open folder Folder A'));
    await tester.tap(find.bySemanticsLabel('Open bookmark Example'));
    await tester.tap(find.bySemanticsLabel('Options for Example'));
    expect(opened, const ['folder', 'bookmark']);
    expect(actionItems, const ['bookmark']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bookmark loading, error, and empty states guide recovery', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var createFolderCalls = 0;

    await tester.pumpWidget(
      buildView(
        bookmarks: const AsyncLoading(),
        onOpen: (_) {},
        onShowActions: (_) {},
        onCreateFolder: () => createFolderCalls++,
      ),
    );
    expect(find.bySemanticsLabel('Loading bookmarks'), findsOneWidget);

    await tester.pumpWidget(
      buildView(
        bookmarks: AsyncError(StateError('failed'), StackTrace.empty),
        onOpen: (_) {},
        onShowActions: (_) {},
      ),
    );
    expect(find.text('Content could not be loaded.'), findsOneWidget);

    await tester.pumpWidget(
      buildView(
        bookmarks: const AsyncData([]),
        onOpen: (_) {},
        onShowActions: (_) {},
        onCreateFolder: () => createFolderCalls++,
      ),
    );
    expect(find.text('No bookmarks yet'), findsOneWidget);
    expect(
      find.text('Save a page from the browser to find it here.'),
      findsNothing,
    );
    expect(find.byIcon(Icons.bookmark_border), findsNothing);
    expect(find.byTooltip('Create folder'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Create folder'));
    expect(createFolderCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
