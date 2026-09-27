import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/models/tab_instance.dart';

class TabsNotifier extends Notifier<List<TabInstance>> {
  int _tabCounter = 0;
  @override
  List<TabInstance> build() => [];

  void addTab([String url = 'homepage']) {
    final newId = 'tab_${++_tabCounter}';
    state = [...state, TabInstance(id: newId, url: url)];
    ref.read(activeTabIdProvider.notifier).setActive(newId);
    ref.read(webViewControllerProvider.notifier).setController(null);
  }

  void closeTab(String id) {
    final activeId = ref.read(activeTabIdProvider);
    ref.read(detectedMediaProvider.notifier).removeTab(id);
    ref.read(detectedMediaReplayProvider.notifier).removeTab(id);
    state = state.where((t) => t.id != id).toList();
    if (activeId == id) {
      if (state.isNotEmpty) {
        final nextId = state.last.id;
        ref.read(activeTabIdProvider.notifier).setActive(nextId);
        final nextController = getController(nextId);
        ref
            .read(webViewControllerProvider.notifier)
            .setController(nextController);
      } else {
        ref.read(activeTabIdProvider.notifier).setActive(null);
        ref.read(webViewControllerProvider.notifier).setController(null);
      }
    }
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

  void setLoading(String id, bool loading) {
    state = state.map((t) {
      if (t.id == id) t.isPageLoading = loading;
      return t;
    }).toList();
  }

  void incrementBlockedCount(String id) {
    state = state.map((t) {
      if (t.id == id) t.blockedCount += 1;
      return t;
    }).toList();
  }

  void resetBlockedCount(String id) {
    state = state.map((t) {
      if (t.id == id) t.blockedCount = 0;
      return t;
    }).toList();
  }

  /// Alias for ActiveTabIdProvider setter — convenience method
  void setActiveTab(String id) {
    ref.read(activeTabIdProvider.notifier).setActive(id);
    final controller = getController(id);
    ref.read(webViewControllerProvider.notifier).setController(controller);
    state = state.map((t) {
      if (t.id == id) {
        t.lastUsed = DateTime.now();
        if (t.isSuspended) {
          t.isSuspended = false;
        }
      }
      return t;
    }).toList();
  }

  void clearController(String id) {
    state = state.map((t) {
      if (t.id == id) {
        t.controller = null;
      }
      return t;
    }).toList();
  }

  void suspendBackgroundTabs() {
    final activeId = ref.read(activeTabIdProvider);
    final inactiveTabs =
        state.where((t) => t.id != activeId && !t.isSuspended).toList()
          ..sort((a, b) => a.lastUsed.compareTo(b.lastUsed));

    if (inactiveTabs.isNotEmpty) {
      final oldest = inactiveTabs.first;
      state = state.map((t) {
        if (t.id == oldest.id) {
          t.isSuspended = true;
          t.controller = null;
        }
        return t;
      }).toList();
    }
  }

  void restoreTab(String id) {
    state = state.map((t) {
      if (t.id == id) {
        t.isSuspended = false;
        t.lastUsed = DateTime.now();
      }
      return t;
    }).toList();
  }

  /// Returns the WebViewController for a given tab, if available
  InAppWebViewController? getController(String id) {
    final tab = state.where((t) => t.id == id).firstOrNull;
    return tab?.controller;
  }
}

final tabsProvider = NotifierProvider<TabsNotifier, List<TabInstance>>(
  TabsNotifier.new,
);

class ActiveTabIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setActive(String? id) => state = id;
}

final activeTabIdProvider = NotifierProvider<ActiveTabIdNotifier, String?>(
  ActiveTabIdNotifier.new,
);
