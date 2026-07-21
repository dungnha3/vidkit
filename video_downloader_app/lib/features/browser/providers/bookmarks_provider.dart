import 'package:flutter_riverpod/flutter_riverpod.dart';

class Bookmark {

  Bookmark({required this.title, required this.url, DateTime? addedAt})
      : addedAt = addedAt ?? DateTime.now();
  final String title;
  final String url;
  final DateTime addedAt;
}

class BookmarksNotifier extends Notifier<List<Bookmark>> {
  @override
  List<Bookmark> build() => [];

  void add(String title, String url) {
    state = [...state, Bookmark(title: title, url: url)];
  }

  void remove(String url) {
    state = state.where((b) => b.url != url).toList();
  }
}

final bookmarksProvider = NotifierProvider<BookmarksNotifier, List<Bookmark>>(BookmarksNotifier.new);
