# 🏗️ ARCHITECTURE — v4.0 | Detection & App Runtime (Executable)
> Luôn tham chiếu `CLAUDE.md` cho quy trình làm việc.

---

## 1. System Flow & Verification

Luồng hệ thống từ đầu đến cuối và cách xác minh từng bước.

| Bước | Thành phần | Mô tả | Verification Strategy |
| :--- | :--- | :--- | :--- |
| 1 | `InAppWebView` (Dart) | User mở website trong WebView. | - |
| 2 | `shouldInterceptRequest` | Callback được kích hoạt mỗi khi có request. | **E2E Test (`playwright`):** Điều hướng đến trang và xác nhận log/state cho thấy request đã được chặn. |
| 3 | **Detection Service** (Dart) | Phân tích URL & header để tìm media. | **Unit Test:** Viết test cho logic phân tích, truyền vào các URL/header giả và xác nhận kết quả. |
| 4 | `detectedMediaProvider` | Cập nhật Riverpod state khi tìm thấy media. | **Widget Test:** Xác nhận UI (FAB) hiển thị khi state này thay đổi. |
| 5 | `MethodChannel` (Dart → KT) | User nhấn nút tải, gọi sang code Kotlin. | **Integration Test:** Mock `MethodChannel` và xác nhận hàm `invokeMethod` được gọi với đúng tham số. |
| 6 | `DownloadForegroundService` (KT) | Khởi chạy dịch vụ nền để bắt đầu tải. | **Integration Test:** Gọi `MethodChannel`, sau đó dùng một cơ chế khác (vd: file, broadcast) để xác nhận service đã chạy. |
| 7 | **Chunked Downloader** (OkHttp) | Tải file theo từng phần. | **Unit Test (Kotlin/JVM):** Viết test cho logic chia file và tải chunk, có thể dùng `MockWebServer`. |
| 8 | `EventChannel` (KT → Dart) | Gửi tiến trình download về cho Dart. | **Integration Test:** Kích hoạt download và lắng nghe `EventChannel` để xác nhận nhận được các event tiến trình. |

---

## 2. App Layers & Boundaries

```
UI Layer (Flutter)
  BrowserScreen, DownloadsScreen, ...
        ↑ ↓
State & Service Layer (Flutter - Riverpod)
  - Quản lý trạng thái UI.
  - Detection Service (Dart): logic phân tích request.
        ↑ ↓
================= NATIVE BRIDGE =================
  MethodChannel / EventChannel
        ↑ ↓
Native Service Layer (Kotlin)
  - DownloadForegroundService: queue, chunk download.
  - StorageService: Ghi file, MediaStore.
```
- **Implementation Hint:** Việc giao tiếp qua bridge nên được đóng gói trong một lớp "repository" hoặc "service" riêng ở tầng Dart để che giấu chi tiết của `MethodChannel`.

---

## 3. Core Components & Implementation Details

### 3.1. Dart Detection
- **Công cụ:** `shouldInterceptRequest` của `flutter_inappwebview`.
- **Logic:** Phân tích `request.url` và `request.headers` để tìm các chuỗi/MIME type đặc trưng của media (`.mp4`, `.m3u8`, `video/`, `audio/`).
- **Tối ưu:** Logic phân tích nên được đặt trong một hàm riêng để dễ dàng viết unit test.

### 3.2. Kotlin Download Engine
- **Công cụ:** `ForegroundService` + `WorkManager` + `OkHttp 5.x`.
- **Quy trình:**
    1.  `DownloadService` nhận URL, bắt đầu `ForegroundService` với notification.
    2.  Dùng `OkHttp` để lấy `content-length`. Nếu có, chia file thành các chunk. Nếu không, fallback về tải single-stream.
    3.  Tải từng chunk. Nếu thất bại, dùng `WorkManager` để lên lịch cho `DownloadResumeWorker` thử lại sau.
    4.  Sau khi hoàn tất, dùng `MediaStore` để ghi file vào thư mục public `Downloads/VideoDownload`.
- **Implementation Hint:** Cần xử lý cẩn thận các quyền truy cập file và `ForegroundService` cho các phiên bản Android mới (13+). Tham chiếu skill `security.md`.

### 3.3. Backend Extractor Module
- **Mô tả:** Là giải pháp fallback. App sẽ gọi backend khi không tự phân tích được link.
- **Kiến trúc Backend:** Fastify (API) + BullMQ (Queue) + Node.js `vm` (Sandbox).
- **Quy trình:**
    1. App gọi `POST /extract` với URL trang.
    2. API server tạo một job trong BullMQ và trả về job ID.
    3. Worker của BullMQ xử lý job:
        a. Gọi `provider.ts` để lấy kịch bản extractor (JS code) cho domain tương ứng.
        b. Chạy kịch bản trong sandbox (`vm` module).
        c. Kịch bản JS sẽ tự quyết định chiến lược (`ytdlp`, `html_parse`) và trả về kết quả.
    4. App dùng job ID để hỏi kết quả tại `GET /result/:id`.
- **Verification Strategy:** Toàn bộ luồng này được kiểm tra bằng các unit test trong `backend/test/`.
