import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class TabInstance {

  TabInstance({
    required this.id,
    this.title = 'New Tab',
    this.url = 'https://www.google.com',
    this.isDesktop = false,
    this.controller,
    this.isPageLoading = false,
    this.isSuspended = false,
    this.blockedCount = 0,
    DateTime? lastUsed,
  }) : lastUsed = lastUsed ?? DateTime.now();
  final String id;
  String title;
  String url;
  final bool isDesktop;
  InAppWebViewController? controller;
  bool isPageLoading;
  bool isSuspended;
  DateTime lastUsed;
  int blockedCount;

  /// Human-readable title: use page title if set, else domain from URL
  String get displayTitle {
    if (title.isNotEmpty && title != 'New Tab') return title;
    final host = Uri.tryParse(url)?.host ?? url;
    return host.isNotEmpty ? host : 'New Tab';
  }

  /// True when URL uses HTTPS
  bool get isSecure => url.startsWith('https://');

  /// True when the page is loading
  bool get isLoading => isPageLoading;
}
