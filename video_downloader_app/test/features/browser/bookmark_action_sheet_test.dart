import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class _FakeBookmarksNotifier extends BookmarksNotifier {
  _FakeBookmarksNotifier(this.item);

  final BookmarkItem item;

  @override
  Future<List<BookmarkItem>> build() async => [item];
}

void main() {
  testWidgets('bookmark action sheet follows theme and scrolls at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final textScale = ValueNotifier(1.0);
    addTearDown(textScale.dispose);
    const surface = Color(0xFFDBF3EC);
    final item = BookmarkItem(
      id: 'bookmark',
      title: 'A saved page with a deliberately long title',
      url: 'https://example.com',
      createdAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookmarksProvider.overrideWith(() => _FakeBookmarksNotifier(item)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
            ).copyWith(surface: surface),
          ),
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

    await tester.tap(
      find.bySemanticsLabel(
        'Options for A saved page with a deliberately long title',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    textScale.value = 2;
    await tester.pump();

    final sheet = find.byType(BottomSheet);
    final bottomSheet = tester.widget<BottomSheet>(sheet);
    final shape = bottomSheet.shape! as RoundedRectangleBorder;
    expect(bottomSheet.backgroundColor, surface);
    expect(
      shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      UiRadius.overlay,
    );
    expect(
      find.descendant(of: sheet, matching: find.byType(Scrollable)),
      findsOneWidget,
    );
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Edit URL'), findsOneWidget);
    expect(find.text('Move'), findsOneWidget);
    final sheetTitle = tester.widget<Text>(
      find.descendant(
        of: sheet,
        matching: find.text('A saved page with a deliberately long title'),
      ),
    );
    expect(sheetTitle.maxLines, 2);

    await tester.drag(
      find.descendant(of: sheet, matching: find.byType(Scrollable)),
      const Offset(0, -250),
    );
    await tester.pump();

    expect(find.text('Delete'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
