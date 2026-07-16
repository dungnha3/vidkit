import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/tab_instance.dart';

class TabsNotifier extends Notifier<List<TabInstance>> {
  int _tabCounter = 0;
  @override
  List<TabInstance> build() => [];

  void addTab({String url = 'https://www.google.com'}) {
    state = [
      ...state,
      TabInstance(
        id: "tab_${++_tabCounter}",
        url: url,
      ),
    ];
  }

  void closeTab(String id) {
    state = state.where((t) => t.id != id).toList();
  }

  void updateController(String id, InAppWebViewController controller) {
    state = state.map((t) {
      if (t.id == id) {
        t.controller = controller;
      }
      return t;
    }).toList();
  }

  void updateUrl(String id, String url) {
    state = state.map((t) {
      if (t.id == id) t.url = url;
      return t;
    }).toList();
  }

  void updateTitle(String id, String title) {
    state = state.map((t) {
      if (t.id == id) t.title = title;
      return t;
    }).toList();
  }
}

final tabsProvider = NotifierProvider<TabsNotifier, List<TabInstance>>(TabsNotifier.new);
