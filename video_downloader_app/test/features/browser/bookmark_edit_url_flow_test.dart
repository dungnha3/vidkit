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
  testWidgets('edit URL rejects unsafe input and persists a normalized URL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = BookmarkItem(
      id: 'bookmark',
      title: 'Saved page',
      url: 'https://old.example/video',
      createdAt: DateTime(2026),
    );
    final notifier = _FakeBookmarksNotifier(original);
    final textScale = ValueNotifier(1.0);
    addTearDown(textScale.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [bookmarksProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => ValueListenableBuilder<double>(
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
      ),
    );
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Options for Saved page'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Edit URL'), findsOneWidget);

    await tester.tap(find.text('Edit URL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Web address'), findsOneWidget);
    textScale.value = 2;
    await tester.pump();

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(find.text('Enter a URL'), findsOneWidget);
    expect(notifier.item.url, 'https://old.example/video');

    await tester.enterText(find.byType(TextFormField), 'javascript:alert(1)');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(find.text('Enter a valid HTTP or HTTPS URL'), findsOneWidget);
    expect(notifier.item.url, 'https://old.example/video');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '  example.com/new  ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(notifier.item.url, 'https://example.com/new');
    expect(find.text('Link updated'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
