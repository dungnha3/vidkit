# 🏗️ ARCHITECTURE — Detection & App Runtime
> v3.1 | Cập nhật: 2026-07-15  
> Hợp nhất CORE_SYSTEM_SPEC + APP_EXECUTION_SPEC. Mô tả kiến trúc Hybrid (Dart detection + Native download).

---

## 1. System Flow

```text
User mở website trong WebView
        ↓
[Dart] InAppWebView.shouldInterceptRequest Callback
        ↓
[Dart] Request/Header Sniffing & Filtering
        ↓
[Dart] Found potential media → Cập nhật State (UI)
        ↓
[Dart] User bấm nút tải → Gọi MethodChannel
        ↓
[Kotlin] DownloadForegroundService
        ↓
[Kotlin] Chunked Downloader (OkHttp) → Ghi file
        ↓
[Kotlin] Update Progress → EventChannel → [Dart] UI
```

## 2. App Layers

```
UI Layer (Flutter)
  BrowserScreen, DownloadsScreen, FilesScreen, PlayerScreen
        ↑ ↓
State & Service Layer (Flutter - Riverpod)
  - Quản lý trạng thái UI.
  - Detection Service (Dart): shouldInterceptRequest callback.
  - Hiển thị dữ liệu từ Native.
        ↑ ↓ (MethodChannel / EventChannel)
================= NATIVE BRIDGE =================
        ↑ ↓
Native Service Layer (Kotlin)
  - DownloadForegroundService: queue, chunk download, HLS.
  - StorageService: file, MediaStore.
  - NotificationService: thông báo foreground.
```

## 3. Dart Detection

- Dùng `shouldInterceptRequest` của `InAppWebView` (flutter_inappwebview v6.x).
- Phân tích URL & header, nếu là media thì cập nhật State → FAB hiện.
- Không cần CustomWebViewClient.kt hay EventChannel riêng cho detection.

## 4. Kotlin Download Engine

- `ForegroundService` + `WorkManager` + `OkHttp` 5.x.
- Multi-chunk download với Range header.
- Resume từ chunk_info trong SQLite.
- HLS pipeline: download playlist .m3u8 → tải segment .ts → `ffmpeg` merge → .mp4.

## 5. Backend Extractor Module

- Worker nạp kịch bản JS theo domain, chạy trong sandbox (Node.js vm module).
- Endpoint bundle: `GET /app/extractor-bundle/latest`.
- Chi tiết: `API_CONTRACT.md`
