import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  testWidgets('add bookmark validates and submits the selected folder', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    ({String? folderId, String title})? saved;
    var cancels = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BrowserAddBookmarkSheet(
              initialTitle: 'Current page',
              foldersState: const AsyncData([
                BrowserBookmarkFolder(
                  id: 'folder-a',
                  title: 'A deliberately long bookmark folder name',
                ),
              ]),
              onRetryFolders: () {},
              onCancel: () => cancels++,
              onSave: (title, folderId) async {
                saved = (title: title, folderId: folderId);
                return BookmarkAddResult.added(
                  BookmarkItem(
                    id: 'saved',
                    title: title,
                    url: 'https://example.com',
                    createdAt: DateTime(2026),
                    parentId: folderId,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Add bookmark'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Folder'), findsOneWidget);
    expect(find.text('Root folder'), findsOneWidget);
    expect(find.text('Thêm Dấu trang'), findsNothing);
    expect(tester.takeException(), isNull);
    final sheet = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Add bookmark'),
            matching: find.byType(Material),
          )
          .first,
    );
    final shape = sheet.shape! as RoundedRectangleBorder;
    expect(
      shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      UiRadius.overlay,
    );

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(find.text('Enter a bookmark name'), findsOneWidget);
    expect(saved, isNull);

    await tester.enterText(find.byType(TextFormField), 'Saved page');
    await tester.tap(find.text('Root folder'));
    await tester.pumpAndSettle();
    final folderLabel = tester.widget<Text>(
      find.text('A deliberately long bookmark folder name').last,
    );
    expect(folderLabel.maxLines, 2);
    await tester.tap(
      find.text('A deliberately long bookmark folder name').last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    expect(saved, (title: 'Saved page', folderId: 'folder-a'));

    expect(cancels, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('folder loading and error remain actionable inside the sheet', (
    tester,
  ) async {
    var retries = 0;
    var saves = 0;
    Future<BookmarkAddResult> save(String title, String? folderId) async {
      saves++;
      return BookmarkAddResult.added(
        BookmarkItem(
          id: 'saved',
          title: title,
          url: 'https://example.com',
          createdAt: DateTime(2026),
          parentId: folderId,
        ),
      );
    }

    Widget sheet(AsyncValue<List<BrowserBookmarkFolder>> folders) {
      return MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrowserAddBookmarkSheet(
            initialTitle: 'Current page',
            foldersState: folders,
            onRetryFolders: () => retries++,
            onCancel: () {},
            onSave: save,
          ),
        ),
      );
    }

    await tester.pumpWidget(sheet(const AsyncLoading()));
    expect(find.byType(DropdownButtonFormField<String?>), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(saves, 0);

    await tester.pumpWidget(
      sheet(const AsyncError<List<BrowserBookmarkFolder>>(
        'folders unavailable',
        StackTrace.empty,
      )),
    );
    expect(find.text('Content could not be loaded.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    expect(saves, 0);
    await tester.tap(find.text('Reload page'));
    expect(retries, 1);

    await tester.pumpWidget(
      sheet(const AsyncData([
        BrowserBookmarkFolder(id: 'folder', title: 'Recovered folder'),
      ])),
    );
    expect(find.text('Root folder'), findsOneWidget);
    await tester.tap(find.text('Root folder'));
    await tester.pumpAndSettle();
    expect(find.text('Recovered folder'), findsOneWidget);
  });
}
