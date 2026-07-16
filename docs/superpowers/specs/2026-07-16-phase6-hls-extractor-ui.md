# Phase 6 — Mở rộng: HLS, Backend Integration, UI/UX

> Ngày: 2026-07-16
> Dựa trên `TASK_SPEC.md` Phase 6 và `ARCHITECTURE.md` kiến trúc Hybrid.

---

## 1. Mục Tiêu

Mở rộng ứng dụng MVP với 3 tính năng độc lập, tăng dần độ phức tạp.

---

## 2. Task A: HLS Pipeline (Backend)

### 2.1. Hiện trạng
- Backend có `yt-dlp` + `ffmpeg` sẵn trong Dockerfile.
- `ytdlp.extractor.ts` chạy `yt-dlp --dump-json` để lấy format list, không ghép file.
- App phát hiện `.m3u8` và set `isHLS: true` nhưng chưa có cơ chế tải.

### 2.2. Giải pháp
Thêm một strategy `hls_merge` trong backend worker:

1. Worker nhận job với HLS URL
2. Chạy `yt-dlp --merge-output-format mp4 {url}`
3. Upload file `.mp4` kết quả lên storage tạm (hoặc trả về đường dẫn local nếu shared volume)
4. Trả về `ExtractPayload` với URL `.mp4` hoàn chỉnh

### 2.3. Kiến trúc
```
extract.worker.ts
  → strategy.router.ts (case 'hls_merge')
    → hls.extractor.ts (mới)
      → execFile(yt-dlp, ['--merge-output-format', 'mp4', url])
      → Upload result → return download URL
```

### 2.4. File thay đổi
- `backend/src/extractors/hls.extractor.ts` — **MỚI**
- `backend/src/extractors/strategy.router.ts` — thêm case `hls_merge`
- `backend/src/types/extract.types.ts` — thêm strategy `hls_merge`
- `backend/test/hls.extractor.test.ts` — **MỚI**

### 2.5. Verification
- Unit test với mock execFile (giống `ytdlp.extractor.test.ts`)
- Test với một HLS playlist thật (manual)

---

## 3. Task B: Extractor Backend Integration (Flutter)

### 3.1. Hiện trạng
- App hiện chỉ detect media qua `shouldInterceptRequest` (Dart).
- Chưa có code gọi backend fallback.
- Backend API đã sẵn sàng (`POST /extract`, `GET /result/:jobId`).

### 3.2. Giải pháp
Thêm `BackendApiService` trong Flutter app:

1. Khi `shouldInterceptRequest` không tìm thấy media → gọi backend
2. Gửi URL trang hiện tại + headers
3. Nhận kết quả ↔ hiển thị quality picker (UI đã có)

### 3.3. Kiến trúc
```
BrowserScreen
  → BackendApiService (mới)
    → POST /api/v1/extract { url, referer, userAgent }
    → 200: return formats → show quality picker
    → 202: poll GET /result/:jobId (1.5s interval, 45s timeout)
    → error: show snackbar
```

### 3.4. File thay đổi
- `video_downloader_app/lib/services/backend_api.dart` — **MỚI**
- `video_downloader_app/lib/config/app_config.dart` — **MỚI** (backend URL, timeout)
- `video_downloader_app/lib/screens/browser_screen.dart` — thêm fallback logic
- `video_downloader_app/test/backend_api_test.dart` — **MỚI**

### 3.5. Verification
- Unit test: mock dio, test các response code
- Widget test: verify quality picker xuất hiện sau khi backend trả về formats

---

## 4. Task C: UI/UX Cải thiện

### 4.1. Hiện trạng
- FilesScreen: loading/error state thô (text trơn)
- DownloadsScreen: chỉ có text status
- Quality picker: format label chưa có badge màu
- Player: controls mặc định của media_kit

### 4.2. Giải pháp

#### 4.2.1. Empty & Error States
- FilesScreen: icon + "No video files yet" thay vì "No files found"
- Thêm retry button khi load lỗi

#### 4.2.2. Quality Picker
- Format badge: màu cyan cho MP4, xanh lá cho WEBM, vàng cam cho M3U8
- Thêm icon download bên phải (giống ảnh tham chiếu)

#### 4.2.3. Download Progress
- Progress bar màu primary (`#FF3B30`)
- Cancel button cho active downloads

### 4.3. File thay đổi
- `video_downloader_app/lib/screens/files_screen.dart`
- `video_downloader_app/lib/screens/downloads_screen.dart`
- `video_downloader_app/lib/screens/browser_screen.dart` (quality picker)

### 4.4. Verification
- Widget test cho empty states
- Visual comparison với ảnh tham chiếu

---

## 5. Thứ tự thực thi

| Thứ tự | Task | Phụ thuộc | Ước lượng |
|:---:|:---|:---|:---:|
| 1 | **A: HLS Pipeline** | Không | S |
| 2 | **C1: Empty/Error States** | Không | XS |
| 3 | **C2: Quality Picker** | Không | XS |
| 4 | **B: Backend Integration** | A (optional) | M |
| 5 | **C3: Download Progress** | B (optional) | XS |

---

## 6. Risks

| Risk | Impact | Mitigation |
|:---|:---:|:---|
| yt-dlp merge HLS chậm với file lớn | Medium | Set timeout 5 phút, streaming progress |
| Backend API không reachable | Low | Graceful fallback: chỉ show "not available" |
| Player controls custom mất nhiều thời gian | Low | Giữ nguyên media_kit mặc định, skip task C |
