# 🏗️ ARCHITECTURE — v5.0 Final | Kiến trúc hoàn chỉnh

> Đã hoàn thiện toàn bộ các phase MVP.
> Luôn tham chiếu `CLAUDE.md` cho quy trình làm việc.

---

## 1. System Flow & Verification (Thực tế)

| Bước | Thành phần | Mô tả | Verification Strategy |
| :--- | :--- | :--- | :--- |
| **1** | `InAppWebView` (Dart) | User mở website trong WebView. | - |
| **2** | `shouldInterceptRequest` (Dart) | Callback chặn request để dò tìm tệp media trực tiếp (`.mp4`, `.webm`, `.m3u8`, `video/`, `audio/`). | **Widget Test:** Mock provider và xác nhận FAB hiển thị. |
| **3** | `BackendApiService` (Dart) | Nếu interception không detect media -> gọi backend `POST /extract` sau 2 giây. Poll `GET /result/:jobId` nếu 202. | **Unit Test:** mock dio adapter test response. |
| **4** | `detectedMediaProvider` (Riverpod) | Cập nhật state để hiển thị FAB + Quality Bottom Sheet. | **Unit Test:** add/clear/duplicate. |
| **5** | Quality Picker Sheet | Bottom sheet danh sách formats với badge màu (MP4 cyan, WEBM green, M3U8 amber). | **Widget Test:** (có sẵn trong BrowserScreen) |
| **6** | `MethodChannel` (Dart → Kotlin) | Bấm Download, gửi URL sang Kotlin. | - |
| **7** | `DownloadService` (Kotlin) | ForegroundService tải file theo chunk, update progress. | - |
| **8** | `EventChannel` (Kotlin → Dart) | Kotlin gửi progress + status về Flutter. | - |
| **9** | **Backend HLS Merge** (Node) | Worker nhận yêu cầu HLS, chạy yt-dlp `--merge-output-format mp4`, trả về file `.mp4`. | **Unit Test:** mock execFile. |

---

## 2. App Layers & Boundaries (Thực tế)

```
UI Layer (Flutter)
  BrowserScreen, QualityPicker, DownloadsScreen, FilesScreen, PlayerScreen
        ↑ ↓
State & Service Layer (Flutter - Riverpod)
  - DetectedMediaNotifier, DownloadProgressNotifier, DownloadsListNotifier
  - BackendApiService (fallback extract)
  - Download DAO (SQLite)
        ↑ ↓
================= NATIVE BRIDGE =================
  MethodChannel / EventChannel
        ↑ ↓
Native Service Layer (Kotlin)
  - DownloadService (ForegroundService)
  - Storage (MediaStore)
```

---

## 3. Core Components

### 3.1. Flutter App
- **BrowserScreen:** `InAppWebView` + `shouldInterceptRequest` + `BackendApiService` fallback
- **QualityPicker:** Bottom sheet với format badge (màu sắc khác nhau)
- **DownloadsScreen:** Download list với progress bar + status icons
- **FilesScreen:** Grid view video files + empty state icon
- **PlayerScreen:** `media_kit` player

### 3.2. Kotlin Download Engine
- **ForegroundService:** Download với notification
- **MethodChannel:** Nhận URL download từ Flutter
- **EventChannel:** Gửi progress về Flutter
- **MediaStore:** Lưu file vào public Downloads

### 3.3. Backend (Fastify)
- **Extract Route:** `POST /api/v1/extract` — queue job
- **Result Route:** `GET /api/v1/result/:jobId` — polling
- **Health Route:** `GET /api/v1/health`
- **HLS Pipeline:** yt-dlp + ffmpeg merge `.m3u8` → `.mp4`
- **Strategy Router:** `direct_url`, `ytdlp`, `ytdlp_with_cookies`, `html_parse`, `hls_merge`, `blocked`
- **Extractor Provider:** Tải bundle extractor từ URL (cache LRU)
- **Sandbox:** Chạy extractor script trong Node.js `vm`
