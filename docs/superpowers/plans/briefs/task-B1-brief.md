# Task B1: BackendApiService (Flutter)

## Mục tiêu
Tạo service gọi backend extract API từ Flutter app, với fallback polling.

## Files
- Create: `video_downloader_app/lib/config/app_config.dart`
- Create: `video_downloader_app/lib/services/backend_api.dart`

## Interfaces
- `AppConfig.backendBaseUrl` = `'https://api.videodownload.app'`
- `BackendApiService(baseUrl?: string)` — constructor
- `extract(url, {referer?, userAgent?}): Future<ExtractResult>` — POST /api/v1/extract
- `pollResult(jobId): Future<ExtractResult>` — GET /api/v1/result/:jobId

## Chi tiết

### app_config.dart
```dart
class AppConfig {
  static const String backendBaseUrl = 'https://api.videodownload.app';
  static const int extractTimeout = 15;
  static const int pollIntervalMs = 1500;
  static const int maxPollTimeMs = 45000;
}
```

### backend_api.dart
- Dùng `dio` package (đã có trong pubspec.yaml)
- `ExtractFormat.fromJson()` parse format objects
- `ExtractResult` chứa jobId (polling) hoặc formats trực tiếp (sync)
- POST /api/v1/extract với body `{ url, referer?, userAgent? }`
- 200 + jobId=null → sync result (có formats)
- 202 → async result (có jobId, cần poll)
- poll: GET /api/v1/result/:jobId mỗi 1.5s
- `completed` → trả formats, `failed` → trả null, `waiting/active` → tiếp tục poll
- Timeout mỗi request: connect 10s, receive 15s
- DioException → trả ExtractResult rỗng (không throw)

## Verification
- `flutter analyze` — sạch
- `flutter test` — 14 tests pass
