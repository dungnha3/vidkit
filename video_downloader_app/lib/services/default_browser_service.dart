import 'package:flutter/services.dart';

class DefaultBrowserService {
  static const _channel = MethodChannel('com.example.video_downloader_app/default_browser');

  /// Checks if the app is currently the default browser.
  /// This is complex natively, so for now we'll just have a method to open settings.
  static Future<void> openDefaultBrowserSettings() async {
    try {
      await _channel.invokeMethod('openDefaultBrowserSettings');
    } on PlatformException {
      print("Failed to open default browser settings: ''.");
    }
  }
}

// Native Kotlin implementation is in MainActivity.kt
