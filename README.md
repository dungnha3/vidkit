# VideoDowload

Ứng dụng Android tải media — browser tích hợp WebView, phát hiện và tải video/audio.

## Kiến trúc Hybrid v3.1

- **Detection (Dart):** `shouldInterceptRequest` callback của `InAppWebView`
- **Download (Kotlin):** `ForegroundService` + `WorkManager` + `OkHttp` (multi-chunk)
- **Backend (Node.js):** Fastify + BullMQ + Extractor Module

## Bắt đầu

1. Đọc `CLAUDE.md` — quy tắc làm việc.
2. Mở `video_downloader_app/` trong Android Studio / VS Code.
3. Chạy `flutter pub get`.
4. Chạy trên thiết bị Android thật (min SDK 24).

Chi tiết: [docs/](docs/)
