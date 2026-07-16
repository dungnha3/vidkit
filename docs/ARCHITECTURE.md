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

---

## 4. Kiến Trúc Các Tính Năng Premium Mở Rộng

Để đạt được chất lượng và độ "bá đạo" hơn hẳn đối thủ, hệ thống kiến trúc bổ sung các khối chức năng nâng cao sau:

### 4.1. Player Gestures, PiP & Background Audio
- **Cử chỉ trên Player:** Bọc màn hình phát video trong `GestureDetector` để bắt sự kiện vuốt (PanUpdate):
  - *Vuốt dọc nửa màn hình trái:* Điều khiển độ sáng bằng package `screen_brightness`.
  - *Vuốt dọc nửa màn hình phải:* Điều khiển âm lượng bằng package `volume_controller`.
  - *Vuốt ngang:* Tua nhanh/chậm video bằng lệnh `player.seek()`.
- **PiP (Picture-in-Picture):** Cấu hình thuộc tính `android:supportsPictureInPicture="true"` trong `AndroidManifest.xml` và điều khiển bật chế độ cửa sổ nhỏ thông qua native bridge.
- **Background Audio:** Nạp cấu hình dịch vụ âm thanh nền cho `media_kit` player để tiếp tục nghe tiếng của video khi màn hình điện thoại tắt hoặc ứng dụng bị ẩn.

### 4.2. Secure Vault & Fake Passcode (Ngụy Trang Bảo Mật)
- **Mã hóa file:** Video đưa vào Secure Vault được mã hóa đối xứng AES-256 (bằng thư viện `encrypt`) và lưu trong thư mục riêng tư của App kèm file `.nomedia`.
- **Ngụy trang (Fake Passcode):** 
  - Đăng ký hai mã PIN trong `flutter_secure_storage` (Mã PIN thật và Mã PIN giả).
  - Nếu người dùng nhập mã PIN thật -> App giải mã khóa chính và hiển thị danh sách tệp tin riêng tư thực tế.
  - Nếu người dùng nhập mã PIN giả -> App chuyển hướng sang một giao diện ngụy trang hoàn toàn trống hoặc chỉ chứa một vài file video phong cảnh/học tập ảo, giúp đối phó khi bị ép mở kho mật.

### 4.3. Batch Grabber (Tải Hàng Loạt Trên Trang Web)
- **Trích xuất DOM:** Sử dụng lệnh JavaScript gọn nhẹ qua `InAppWebViewController.evaluateJavascript` quét toàn bộ cấu trúc cây DOM trang web để thu thập danh sách tất cả các liên kết hình ảnh (`<img>`) và liên kết video (`<video>`, `<source>`).
- **Chọn lọc & Tải:** Trả danh sách liên kết về Flutter, hiển thị giao diện danh sách kèm checkbox, người dùng chọn hàng loạt và nhấn tải để đẩy song song vào Kotlin `DownloadService` mà không bị gián đoạn.

### 4.4. Extract Audio & Phụ Đề (SRT/VTT)
- **Tách nhạc (Demux Audio):** Tích hợp thư viện `ffmpeg_kit_flutter` ở client để chạy tiến trình command-line tách file âm thanh trực tiếp trên thiết bị sau khi tải video xong:
  `ffmpeg -i input.mp4 -vn -acodec copy output.m4a` (hoặc chuyển đổi sang `.mp3`).
- **Phụ đề:** Lắng nghe và tải tệp tin phụ đề (.srt hoặc .vtt) nếu có, nạp trực tiếp vào Player qua API `SubtitleTrack` của `media_kit`.

### 4.5. Battery Optimization Dialog
- Để việc tải tệp tin dung lượng lớn dưới nền (Background) không bị hệ điều hành Android tự động kill (ngắt tiến trình đột ngột do tối ưu hóa pin), app sẽ hiển thị một Popup hướng dẫn và sử dụng quyền `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` đưa ứng dụng vào danh sách loại trừ tối ưu pin của Android.
