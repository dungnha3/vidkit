import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/history_screen.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class _FakeHistoryNotifier extends HistoryNotifier {
  _FakeHistoryNotifier(this.items);

  List<BrowserHistoryItem> items;
  var failNextClear = false;

  @override
  Future<List<BrowserHistoryItem>> build() async => items;

  @override
  Future<void> clear() async {
    if (failNextClear) {
      failNextClear = false;
      throw StateError('storage unavailable');
    }
    items = [];
    state = const AsyncData([]);
  }
}

void main() {
  testWidgets('history clear is localized recoverable and large-text safe', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final textScale = ValueNotifier(1.0);
    addTearDown(textScale.dispose);
    final now = DateTime.now();
    final notifier = _FakeHistoryNotifier([
      BrowserHistoryItem(
        id: 'today',
        title: 'Today page',
        url: 'https://example.com/today',
        visitedAt: now,
      ),
      BrowserHistoryItem(
        id: 'yesterday',
        title: 'Yesterday page',
        url: 'https://example.com/yesterday',
        visitedAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
    const surface = Color(0xFFE4F1ED);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [historyProvider.overrideWith(() => notifier)],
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
          home: const HistoryScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('History'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Clear'), findsOneWidget);
    expect(find.byIcon(Icons.delete_sweep_outlined), findsNothing);
    final historyUrl = tester.widget<Text>(
      find.text('https://example.com/today'),
    );
    expect(historyUrl.maxLines, 2);
    final historyCard = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Today page'),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Material && widget.shape is RoundedRectangleBorder,
            ),
          )
          .first,
    );
    final historyCardShape = historyCard.shape! as RoundedRectangleBorder;
    expect(
      historyCardShape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      UiRadius.card,
    );
    expect(
      historyCardShape.side.color,
      Theme.of(
        tester.element(find.text('Today page')),
      ).colorScheme.outlineVariant,
    );

    await tester.tap(find.byKey(const Key('history-clear-button')));
    await tester.pump(const Duration(milliseconds: 300));
    textScale.value = 2;
    await tester.pump();

    expect(find.text('Clear all history?'), findsOneWidget);
    expect(
      find.text(
        'This permanently removes every browsing history entry from this device. Bookmarks and downloaded files are kept.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Clear history'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(notifier.items, hasLength(2));

    textScale.value = 1;
    await tester.pump();
    notifier.failNextClear = true;
    await tester.tap(find.byKey(const Key('history-clear-button')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Clear history'));
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('The operation could not be completed. Please try again.'),
      findsOneWidget,
    );
    expect(notifier.items, hasLength(2));

    await tester.tap(find.widgetWithText(FilledButton, 'Clear history'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(notifier.items, isEmpty);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('History cleared'), findsOneWidget);
    expect(find.text('No browsing history yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
