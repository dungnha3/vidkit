# 🚀 MVP SPEC — v5.0 | VideoDowload

> Kiến trúc Hybrid: Dart detection + Native download + Extractor Module
> Cập nhật: 2026-07-16

---

## 1. Mục Tiêu

Ứng dụng tải video Android với kiến trúc hybrid.

---

## 2. Nguyên Tắc

1. YouTube và nội dung DRM block ngay từ đầu.
2. Download Engine dùng Kotlin Foreground Service.
3. Detection ưu tiên Dart Interception (`shouldInterceptRequest`).
4. Không log cookie/token/full URL.
5. Client-first: WebView detect được thì tải trực tiếp; backend là fallback.

---

## 3. Đã Xây Dựng

### Flutter App
- **Browser Screen:** `InAppWebView` + `shouldInterceptRequest` + `BackendApiService` fallback
- **Quality Picker:** Bottom sheet danh sách formats với badge màu (MP4 cyan, WEBM green, M3U8 amber)
- **Downloads Screen:** Riverpod state + progress bar + status icons
- **Files Screen:** Grid view + empty state icon + retry button
- **Player Screen:** `media_kit` player
- **Download DAO (SQLite):** `downloads` table
- **Firebase:** AppCheck, Crashlytics, crash button

### Native (Kotlin)
- **DownloadService:** ForegroundService + notification
- **MethodChannel / EventChannel:** giao tiếp Kotlin ↔ Dart
- **MediaStore:** lưu file public

### Backend (Fastify + BullMQ)
- `POST /api/v1/extract` — queue job
- `GET /api/v1/result/:jobId` — polling
- `GET /api/v1/health`
- `GET /app/version`
- Strategy router: `direct_url`, `ytdlp`, `ytdlp_with_cookies`, `html_parse`, `hls_merge`, `blocked`
- Extractor Provider: bundle extractor cache LRU
- Sandbox: Node.js `vm`
- HLS Pipeline: yt-dlp + ffmpeg merge `.ts` → `.mp4`

### CI/CD
- GitHub Actions: backend test + flutter test

---

## 4. Chưa Xây Dựng

- Multi-tab browsing
- AdBlocker
- Clipboard detection
- Share intent receiver
- Secure Vault (bao gồm mã khóa PIN & Vân tay)
- Fake passcode (Mã PIN giả lập mở kho ngụy trang cho Secure Vault)
- Settings screen
- Onboarding screen
- User-Agent switcher
- Thumbnail video thực tế
- Rename file trước tải
- Tốc độ mạng realtime
- Gesture player controls (vuốt tăng giảm Âm lượng/Độ sáng/Tua nhanh chậm)
- PiP (Picture-in-Picture) & Phát nhạc nền (Background Audio) cho Player
- Batch Grabber (Quét và tải hàng loạt ảnh/media trên trang)
- Extract Audio (Trích xuất nhạc âm thanh MP3/M4A từ video)
- Subtitle downloader (Tải và hiển thị phụ đề SRT/VTT)
- Battery optimization dialog (Hộp thoại xin quyền chạy nền không bị ngắt tối ưu pin)
- Bookmark & History manager UI (Giao diện quản lý trang yêu thích và lịch sử duyệt)
- Micro-animations (Hiệu ứng động nhỏ cho nút nhấn, checkmark, skeletal load)
- Quảng cáo (AdMob)
- In-App Purchase / Subscription (Nâng cấp Pro qua RevenueCat)

---

## 5. Test Coverage

```
backend/test/                       # 91 tests, 12 files
├── api.routes.test.ts              # 15
├── config.test.ts                  # 7
├── domain-rules.test.ts            # 8
├── error-taxonomy.test.ts          # 3
├── hls.extractor.test.ts           # 4
├── html.extractor.test.ts          # 21
├── logger-redaction.test.ts        # 1
├── module_execution.test.ts        # 3
├── provider.test.ts                # 5
├── sandbox.test.ts                 # 8
├── strategy.router.test.ts         # 12
└── ytdlp.extractor.test.ts         # 4

Flutter test/                       # 20 tests, 4 files
├── providers_test.dart             # 11
├── backend_api_test.dart           # 6
├── downloads_screen_test.dart      # 3
└── (mock_test.mocks.dart generated)
```
