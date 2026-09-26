import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/history_screen.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';

import '../../helpers/pump_app.dart';

class _FakeHistoryStore implements BrowserHistoryStore {
  _FakeHistoryStore({this.encoded});

  String? encoded;
  final writes = <String>[];
  Completer<String?>? pendingRead;
  Object? writeError;

  @override
  Future<String?> read() => pendingRead?.future ?? Future.value(encoded);

  @override
  Future<void> write(String encodedHistory) async {
    if (writeError != null) throw writeError!;
    writes.add(encodedHistory);
    encoded = encodedHistory;
  }
}

class _RetryHistoryNotifier extends HistoryNotifier {
  _RetryHistoryNotifier(this.items);

  final List<BrowserHistoryItem> items;
  var reloads = 0;

  @override
  Future<List<BrowserHistoryItem>> build() async {
    throw const BrowserHistoryLoadException();
  }

  @override
  Future<void> reload() async {
    reloads++;
    state = AsyncData(items);
  }
}

BrowserHistoryItem _item(String id, String title, DateTime visitedAt) {
  return BrowserHistoryItem(
    id: id,
    title: title,
    url: 'https://example.com/$id',
    visitedAt: visitedAt,
  );
}

void main() {
  test('first visit waits for authoritative hydration before writing', () async {
    final saved = [_item('a', 'A', DateTime(2026, 9, 5, 10))];
    final store = _FakeHistoryStore(
      encoded: jsonEncode(saved.map((item) => item.toJson()).toList()),
    )..pendingRead = Completer<String?>();
    final container = ProviderContainer(
      overrides: [browserHistoryStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    final addFuture = container
        .read(historyProvider.notifier)
        .add('C', 'https://example.com/c');
    await Future<void>.delayed(Duration.zero);
    expect(store.writes, isEmpty);

    store.pendingRead!.complete(store.encoded);
    await addFuture;
    expect(store.writes, hasLength(1));
    final persisted = (jsonDecode(store.writes.single) as List)
        .cast<Map<String, dynamic>>();
    expect(persisted.map((row) => row['id']), ['${persisted.first['id']}', 'a']);
    expect(container.read(historyProvider).value!.map((item) => item.id), [
      persisted.first['id'],
      'a',
    ]);
  });

  test('strict load failures remain errors and cannot be overwritten by add', () async {
    final store = _FakeHistoryStore(encoded: '{broken');
    final container = ProviderContainer(
      overrides: [browserHistoryStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    container.read(historyProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(historyProvider), isA<AsyncError<List<BrowserHistoryItem>>>());
    await expectLater(container.read(historyProvider.notifier).add('New', 'https://example.com/new'), throwsA(isA<BrowserHistoryLoadException>()));
    expect(store.writes, isEmpty);
  });

  test('failed mutation preserves last authoritative state and reload recovers', () async {
    final initial = [_item('a', 'A', DateTime(2026, 9, 5))];
    final store = _FakeHistoryStore(
      encoded: jsonEncode(initial.map((item) => item.toJson()).toList()),
    )..writeError = StateError('disk full');
    final container = ProviderContainer(
      overrides: [browserHistoryStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(historyProvider.notifier);
    await container.read(historyProvider.future);

    await expectLater(
      notifier.add('B', 'https://example.com/b'),
      throwsA(isA<StateError>()),
    );
    expect(container.read(historyProvider).value!.map((item) => item.id), ['a']);
    expect(store.writes, isEmpty);
  });

  test('groups by local calendar date without dropping or merging IDs', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 23);
    final yesterday = today.subtract(const Duration(days: 1));
    final older = today.subtract(const Duration(days: 2));
    final groups = groupBrowserHistoryByLocalDate([
      _item('older', 'Older', older),
      _item('today-early', 'Today early', today.subtract(const Duration(hours: 2))),
      _item('yesterday', 'Yesterday', yesterday),
      _item('today-late', 'Today late', today),
    ]);

    expect(groups, hasLength(3));
    expect(groups.first.items.map((item) => item.id), ['today-late', 'today-early']);
    expect(groups.expand((group) => group.items).map((item) => item.id), containsAll([
      'older',
      'today-early',
      'yesterday',
      'today-late',
    ]));
  });

  testWidgets('history load error exposes retry and does not expose decoder text', (
    tester,
  ) async {
    final notifier = _RetryHistoryNotifier([
      _item('today', 'Recovered', DateTime.now()),
    ]);
    await tester.pumpApp(
      ProviderScope(
        overrides: [historyProvider.overrideWith(() => notifier)],
        child: const HistoryScreen(),
      ),
      locale: const Locale('en'),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Content could not be loaded.'), findsOneWidget);
    expect(find.byKey(const Key('history-retry-button')), findsOneWidget);
    expect(find.text('Browser history could not be loaded.'), findsNothing);

    await tester.tap(find.byKey(const Key('history-retry-button')));
    await tester.pump();
    expect(notifier.reloads, 1);
    expect(find.text('Recovered'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });
}
