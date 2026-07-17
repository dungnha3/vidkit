# Task B: Clipboard Link Sniffer

## Mục tiêu
Tự động phát hiện link video từ clipboard và share intent khi mở app.

## Files
- Create: `lib/services/clipboard_service.dart`
- Create: `test/clipboard_service_test.dart`
- Modify: `lib/main.dart` — init clipboard listener
- Modify: `android/app/src/main/AndroidManifest.xml` — share intent filter

## Chi tiết

### clipboard_service.dart
```dart
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'backend_api.dart';

class ClipboardService {
  static Future<String?> getClipboardText() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text;
  }

  static bool hasVideoUrl(String text) {
    final uri = Uri.tryParse(text.trim());
    return uri != null && uri.host != null && uri.host.isNotEmpty;
  }

  static Future<void> showDownloadPrompt(BuildContext context, String url) async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Video link detected!', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text(url, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: Colors.grey)),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => BackendApiService().extract(url),
                child: Text('Download'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

### Test
```dart
test('hasVideoUrl returns true for URLs', () {
  expect(ClipboardService.hasVideoUrl('https://tiktok.com/@user/video/123'), isTrue);
});
test('hasVideoUrl returns false for plain text', () {
  expect(ClipboardService.hasVideoUrl('hello world'), isFalse);
});
```

### main.dart
Trong MainShell hoặc sau runApp, kiểm tra clipboard:
```dart
Future.delayed(Duration.zero, () async {
  final text = await ClipboardService.getClipboardText();
  if (text != null && ClipboardService.hasVideoUrl(text)) {
    ClipboardService.showDownloadPrompt(context, text);
  }
});
```

### AndroidManifest.xml
Thêm intent-filter:
```xml
<intent-filter>
  <action android:name="android.intent.action.SEND" />
  <category android:name="android.intent.category.DEFAULT" />
  <data android:mimeType="text/plain" />
</intent-filter>
```

## Verification
- `flutter analyze` — sạch
- `flutter test` — 24 tests pass (bao gồm 2 test mới)
