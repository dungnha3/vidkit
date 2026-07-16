import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class TabInstance {
  final String id;
  String title;
  String url;
  final bool isDesktop;
  InAppWebViewController? controller;

  TabInstance({
    required this.id,
    this.title = 'New Tab',
    this.url = 'https://www.google.com',
    this.isDesktop = false,
    this.controller,
  });
}
