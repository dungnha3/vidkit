import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int value) => state = value;
}

final tabIndexProvider = NotifierProvider<TabIndexNotifier, int>(
  TabIndexNotifier.new,
);

class WebViewControllerNotifier extends Notifier<InAppWebViewController?> {
  @override
  InAppWebViewController? build() => null;

  void setController(InAppWebViewController? controller) => state = controller;
}

final webViewControllerProvider =
    NotifierProvider<WebViewControllerNotifier, InAppWebViewController?>(
      WebViewControllerNotifier.new,
    );

final detectedMediaProvider =
    NotifierProvider<DetectedMediaNotifier, Map<String, List<String>>>(
      DetectedMediaNotifier.new,
    );

@immutable
class DetectedMediaReplayContext {
  const DetectedMediaReplayContext({
    required this.pageUrl,
    this.requestHeaders = const <String, String>{},
    this.videoWidth,
    this.videoHeight,
  });

  final String pageUrl;
  final Map<String, String> requestHeaders;
  final int? videoWidth;
  final int? videoHeight;

  bool get hasAuthoritativeDimensions =>
      (videoWidth ?? 0) > 0 && (videoHeight ?? 0) > 0;

  /// Maps decoded media dimensions from a live `<video>` element to a standard
  /// resolution label (supports both landscape and portrait videos).
  static String? qualityFromDimensions(int? width, int? height) {
    if (width == null || height == null || width <= 0 || height <= 0) {
      return null;
    }
    final maxDim = width > height ? width : height;
    final minDim = width < height ? width : height;
    if (minDim >= 2160 || maxDim >= 3840) return '2160p';
    if (minDim >= 1440 || maxDim >= 2560) return '1440p';
    if (minDim >= 1080 || maxDim >= 1920) return '1080p';
    if (minDim >= 720 || maxDim >= 1280) return '720p';
    if (minDim >= 480 || maxDim >= 854) return '480p';
    return '360p';
  }
}

final detectedMediaReplayProvider = NotifierProvider<
  DetectedMediaReplayNotifier,
  Map<String, Map<String, DetectedMediaReplayContext>>
>(DetectedMediaReplayNotifier.new);

class DetectedMediaReplayNotifier
    extends Notifier<Map<String, Map<String, DetectedMediaReplayContext>>> {
  @override
  Map<String, Map<String, DetectedMediaReplayContext>> build() => const {};

  void record({
    required String tabId,
    required String url,
    required String pageUrl,
    Map<String, String>? requestHeaders,
    int? videoWidth,
    int? videoHeight,
  }) {
    final currentTab = state[tabId] ?? const {};
    final previous = currentTab[url];
    final nextHeaders = requestHeaders == null || requestHeaders.isEmpty
        ? previous?.requestHeaders ?? const <String, String>{}
        : Map<String, String>.unmodifiable(requestHeaders);
    final normalizedPageUrl = pageUrl.trim().isEmpty
        ? previous?.pageUrl ?? ''
        : pageUrl.trim();
    final hasNewDims = (videoWidth ?? 0) > 0 && (videoHeight ?? 0) > 0;
    final nextWidth = hasNewDims ? videoWidth : previous?.videoWidth;
    final nextHeight = hasNewDims ? videoHeight : previous?.videoHeight;
    final nextTab = Map<String, DetectedMediaReplayContext>.unmodifiable({
      ...currentTab,
      url: DetectedMediaReplayContext(
        pageUrl: normalizedPageUrl,
        requestHeaders: nextHeaders,
        videoWidth: nextWidth,
        videoHeight: nextHeight,
      ),
    });
    state = Map<String, Map<String, DetectedMediaReplayContext>>.unmodifiable({
      ...state,
      tabId: nextTab,
    });
  }

  void beginNavigation(String tabId) {
    state = Map<String, Map<String, DetectedMediaReplayContext>>.unmodifiable({
      ...state,
      tabId: const <String, DetectedMediaReplayContext>{},
    });
  }

  void removeTab(String tabId) {
    if (!state.containsKey(tabId)) return;
    final next = Map<String, Map<String, DetectedMediaReplayContext>>.from(state)
      ..remove(tabId);
    state = Map<String, Map<String, DetectedMediaReplayContext>>.unmodifiable(
      next,
    );
  }
}

class DetectedMediaNotifier extends Notifier<Map<String, List<String>>> {
  @override
  Map<String, List<String>> build() => const {};

  bool add({
    required String tabId,
    required String url,
    String contentType = '',
    String resourceType = '',
  }) {
    if (!_isDownloadableMediaCandidate(
      url,
      contentType: contentType,
      resourceType: resourceType,
    )) {
      return false;
    }

    final current = state[tabId] ?? const <String>[];
    if (current.contains(url)) return false;
    state = Map<String, List<String>>.unmodifiable({
      ...state,
      tabId: List<String>.unmodifiable([...current, url]),
    });
    return true;
  }

  void beginNavigation(String tabId) {
    state = Map<String, List<String>>.unmodifiable({
      ...state,
      tabId: const <String>[],
    });
  }

  void removeTab(String tabId) {
    if (!state.containsKey(tabId)) return;
    final next = Map<String, List<String>>.from(state)..remove(tabId);
    state = Map<String, List<String>>.unmodifiable(next);
  }

  static bool _isDownloadableMediaCandidate(
    String url, {
    required String contentType,
    required String resourceType,
  }) {
    final lower = url.toLowerCase();
    if (lower.startsWith('blob:') ||
        lower.startsWith('data:') ||
        RegExp(r'\.(?:m3u8|ts|m4s)(?:\?|$)').hasMatch(lower)) {
      return false;
    }

    final normalizedType = contentType.toLowerCase();
    if (normalizedType.contains('mpegurl') || normalizedType.contains('mp2t')) {
      return false;
    }

    final normalizedResource = resourceType.toLowerCase();
    if (normalizedType.startsWith('video/') ||
        normalizedResource == 'media' ||
        normalizedResource == 'video') {
      return true;
    }

    return RegExp(
      r'\.(?:mp4|webm|mov|avi|mkv)(?:\?|$)|'
      r'googlevideo\.com|video\.twimg\.com|fbcdn\.net.*video|'
      r'(?:tiktokcdn|tiktokv)\.com|mime(?:_type)?=video',
      caseSensitive: false,
    ).hasMatch(url);
  }
}
