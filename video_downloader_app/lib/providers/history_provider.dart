import 'package:flutter_riverpod/flutter_riverpod.dart';

class HistoryItem {
  final String title;
  final String url;
  final DateTime visitedAt;

  HistoryItem({required this.title, required this.url, DateTime? visitedAt})
      : visitedAt = visitedAt ?? DateTime.now();
}

class HistoryNotifier extends Notifier<List<HistoryItem>> {
  @override
  List<HistoryItem> build() => [];

  void add(String title, String url) {
    state = [...state, HistoryItem(title: title, url: url)];
  }

  void clear() => state = [];
}

final historyProvider = NotifierProvider<HistoryNotifier, List<HistoryItem>>(HistoryNotifier.new);
