import 'dart:convert';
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

  factory BrowserHistoryItem.fromJson(Map<String, dynamic> json) =>
      BrowserHistoryItem(
        id: json['id'],
        title: json['title'],
        url: json['url'],
        visitedAt: DateTime.parse(json['visitedAt']),
      );
}

class HistoryNotifier extends AsyncNotifier<List<BrowserHistoryItem>> {
  static const _key = 'browser_history_v1';
  static const _maxItems = 100;

  @override
  Future<List<BrowserHistoryItem>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_key);
    if (jsonStr == null) return [];
    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      return list.map((e) => BrowserHistoryItem.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(List<BrowserHistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
    state = AsyncValue.data(items);
  }

  Future<void> add(String title, String url) async {
    // If the URL is empty or about:blank, ignore
    if (url.isEmpty || url.startsWith('about:')) return;

    final current = state.value ?? [];
    
    // Check if the most recent item is the exact same url, to avoid duplicate spam on reloads
    if (current.isNotEmpty && current.first.url == url) {
      // Just update the title in case it loaded later
      current.first = BrowserHistoryItem(
        id: current.first.id,
        title: title.isNotEmpty ? title : current.first.title,
        url: url,
        visitedAt: DateTime.now(), // Update visitedAt
      );
    } else {
      current.insert(
        0,
        BrowserHistoryItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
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
    final current = state.value ?? [];
    current.removeWhere((item) => item.id == id);
    await _save(current);
  }

  Future<void> clear() async {
    await _save([]);
  }
}

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, List<BrowserHistoryItem>>(
        HistoryNotifier.new);
