import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BrowserHistoryItem {
  BrowserHistoryItem({
    required this.id,
    required this.title,
    required this.url,
    DateTime? visitedAt,
  }) : visitedAt = visitedAt ?? DateTime.now();

  final String id;
  final String title;
  final String url;
  final DateTime visitedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'visitedAt': visitedAt.toIso8601String(),
  };
}

class BrowserHistoryLoadException implements Exception {
  const BrowserHistoryLoadException();

  @override
  String toString() => 'Browser history could not be loaded.';
}

abstract interface class BrowserHistoryStore {
  Future<String?> read();

  Future<void> write(String encodedHistory);
}

class SharedPreferencesBrowserHistoryStore implements BrowserHistoryStore {
  static const key = 'browser_history_v1';

  @override
  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  @override
  Future<void> write(String encodedHistory) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(key, encodedHistory);
    if (!saved) {
      throw StateError('Failed to persist browser history');
    }
  }
}

final browserHistoryStoreProvider = Provider<BrowserHistoryStore>(
  (ref) => SharedPreferencesBrowserHistoryStore(),
);

class HistoryDateGroup {
  const HistoryDateGroup({required this.date, required this.items});

  final DateTime date;
  final List<BrowserHistoryItem> items;
}

List<HistoryDateGroup> groupBrowserHistoryByLocalDate(
  List<BrowserHistoryItem> items,
) {
  final sorted = List<BrowserHistoryItem>.of(items)
    ..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));
  final groups = <DateTime, List<BrowserHistoryItem>>{};
  for (final item in sorted) {
    final date = DateUtils.dateOnly(item.visitedAt.toLocal());
    (groups[date] ??= <BrowserHistoryItem>[]).add(item);
  }
  final dates = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return List.unmodifiable(
    dates.map(
      (date) => HistoryDateGroup(
        date: date,
        items: List.unmodifiable(groups[date]!),
      ),
    ),
  );
}

class HistoryNotifier extends AsyncNotifier<List<BrowserHistoryItem>> {
  static const _maxItems = 100;
  Future<List<BrowserHistoryItem>>? _hydrationBarrier;
  var _idCounter = 0;

  @override
  Future<List<BrowserHistoryItem>> build() {
    final future = _load(ref.read(browserHistoryStoreProvider));
    _hydrationBarrier = future;
    return future;
  }

  Future<List<BrowserHistoryItem>> _load(BrowserHistoryStore store) async {
    try {
      final encoded = await store.read();
      if (encoded == null) return const [];
      final decoded = jsonDecode(encoded);
      if (decoded is! List) throw const BrowserHistoryLoadException();
      return List.unmodifiable(decoded.map(_decodeItem).toList());
    } on BrowserHistoryLoadException {
      rethrow;
    } catch (_) {
      throw const BrowserHistoryLoadException();
    }
  }

  BrowserHistoryItem _decodeItem(Object? value) {
    if (value is! Map) throw const BrowserHistoryLoadException();
    final id = value['id'];
    final title = value['title'];
    final url = value['url'];
    final visitedAt = value['visitedAt'];
    if (id is! String || id.isEmpty ||
        title is! String || title.isEmpty ||
        url is! String || url.isEmpty ||
        visitedAt is! String || visitedAt.isEmpty) {
      throw const BrowserHistoryLoadException();
    }
    final parsedDate = DateTime.tryParse(visitedAt);
    if (parsedDate == null) throw const BrowserHistoryLoadException();
    return BrowserHistoryItem(
      id: id,
      title: title,
      url: url,
      visitedAt: parsedDate,
    );
  }

  Future<List<BrowserHistoryItem>> _authoritativeItems() async {
    final barrier = _hydrationBarrier;
    if (barrier != null) {
      await barrier;
    } else {
      await future;
    }
    return List<BrowserHistoryItem>.of(state.requireValue);
  }

  Future<void> _save(List<BrowserHistoryItem> items) async {
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await ref.read(browserHistoryStoreProvider).write(encoded);
    state = AsyncData(List.unmodifiable(items));
  }

  Future<void> add(String title, String url) async {
    final current = await _authoritativeItems();
    if (url.isEmpty || url.startsWith('about:')) return;

    if (current.isNotEmpty && current.first.url == url) {
      current[0] = BrowserHistoryItem(
        id: current.first.id,
        title: title.isNotEmpty ? title : current.first.title,
        url: url,
        visitedAt: DateTime.now(),
      );
    } else {
      current.insert(
        0,
        BrowserHistoryItem(
          id: '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}',
          title: title.isNotEmpty ? title : url,
          url: url,
        ),
      );
    }
    if (current.length > _maxItems) {
      current.removeRange(_maxItems, current.length);
    }
    await _save(current);
  }

  Future<void> remove(String id) async {
    final current = await _authoritativeItems();
    current.removeWhere((item) => item.id == id);
    await _save(current);
  }

  Future<void> clear() async {
    await _authoritativeItems();
    await _save([]);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    final barrier = _load(ref.read(browserHistoryStoreProvider));
    _hydrationBarrier = barrier;
    try {
      state = AsyncData(List.unmodifiable(await barrier));
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, List<BrowserHistoryItem>>(
      HistoryNotifier.new,
      retry: (_, _) => null,
    );
