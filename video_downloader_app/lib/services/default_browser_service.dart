import 'package:flutter/services.dart';

class DefaultBrowserService {
  static const _channel = MethodChannel('com.example.video_downloader_app/default_browser');

  /// Checks if the app is currently the default browser.
  /// This is complex natively, so for now we'll just have a method to open settings.
  static Future<void> openDefaultBrowserSettings() async {
    try {
      await _channel.invokeMethod('openDefaultBrowserSettings');
    } on PlatformException catch (e) {
      print("Failed to open default browser settings: '\'.");
    }
  }
}

// TODO: Implement the native Kotlin side in MainActivity.kt
//
// override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
//     super.configureFlutterEngine(flutterEngine)
//     MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.video_downloader_app/default_browser").setMethodCallHandler {
//         call, result ->
//         if (call.method == "openDefaultBrowserSettings") {
//             val intent = Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS)
//             intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
//             startActivity(intent)
//             result.success(null)
//         } else {
//             result.notImplemented()
//         }
//     }
// }