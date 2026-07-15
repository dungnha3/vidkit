# 🚀 MVP SPEC — All Video Downloader & Player
> v3.1 | Cập nhật: 2026-07-15  
> Kiến trúc Hybrid: **Dart detection** + **Native download** + **Extractor Module**

---

## 1. Mục Tiêu MVP

Xây một app Android **tin cậy và bền vững** có thể:

- Mở website bằng WebView với khả năng **bắt request ở tầng Dart**.
- Phát hiện media một cách chính xác khi người dùng browse.
- Tải media mà người dùng có quyền truy cập, sử dụng **engine download chịu lỗi** chạy dưới dạng **Foreground Service**.
- Xem lại file đã tải bằng player nội bộ.
- Quản lý lịch sử tải.

MVP không đặt mục tiêu "tải mọi video trên internet". Câu đó rủi ro kỹ thuật, rủi ro policy và dễ làm dự án vỡ phạm vi.

---

## 2. Nguyên Tắc Sống Còn

1.  POC extraction trước, UI lớn sau.
2.  YouTube và nội dung DRM phải block ngay từ đầu.
3.  Không clone icon/logo/tên app trong ảnh tham chiếu.
4.  **Download Engine phải dùng Kotlin Foreground Service và tải theo chunk**. Không bắt đầu bằng Isolate cho tác vụ dài.
5.  **Detection phải ưu tiên Dart Interception (`shouldInterceptRequest`)**. JS-hook chỉ là fallback.
6.  Không request quyền storage rộng nếu có giải pháp scoped/app-specific.
7.  Không log cookie/token/full URL.
8.  Client-first: WebView detect được media URL thì tải trực tiếp trên client; backend chỉ là fallback.
9.  **Backend phải hỗ trợ nạp Extractor Module từ xa** để dễ dàng cập nhật mà không cần deploy lại.

---

## 3. Phạm Vi Build

### Cần Build Trong MVP

Flutter app:

-   Browser screen với `flutter_inappwebview`.
-   URL bar, back, forward, reload.
-   **Request Interception (Dart-centric)**:
    -   Dùng `shouldInterceptRequest` callback của `InAppWebView` ở tầng Dart.
    -   Phân tích URL & header để phát hiện media.
    -   Cập nhật State (Riverpod) để hiển thị FAB.
-   Floating download button khi phát hiện media.
-   Quality picker bottom sheet.
-   **Kotlin Foreground Service-based Download Engine**:
    -   Flutter gửi yêu cầu download qua MethodChannel.
    -   Service (Kotlin) quản lý queue, tải file theo chunk, và cập nhật progress.
    -   Sử dụng `WorkManager` để tự động resume các tác vụ bị gián đoạn.
    -   Tải theo chunk (multi-chunk download) được bật mặc định.
-   SQLite:
    -   `downloads` (thêm trường `chunk_info` để resume).
    -   `browser_history`.
-   Downloads screen.
-   Files screen.
-   `media_kit` player (cần `media_kit_video` + `media_kit_native_event_loop` trong pubspec.yaml, và cấu hình codec Android trong AndroidManifest).
-   Download progress notification (quản lý bởi Foreground Service).
-   Firebase:
    -   App Check, Crashlytics, Analytics.
    -   Remote Config cho kill switches và **địa chỉ của Extractor Module bundle**.

Backend:

-   Fastify TypeScript strict.
-   **Kiến trúc Extractor Module**:
    -   Một endpoint để client/worker lấy "bundle" chứa các kịch bản extractor (ví dụ: một file JSON lớn hoặc file JS).
    -   Worker khi xử lý job sẽ nạp kịch bản tương ứng với domain và thực thi trong sandbox an toàn (dùng Node.js `vm` module, thay thế `vm2` đã EOL từ 2024).
-   `POST /api/v1/extract`: Nhận yêu cầu và đưa vào queue.
-   `GET /api/v1/result/:jobId`: Lấy kết quả job.
-   `GET /api/v1/health`.
-   `GET /app/version`.
-   `GET /app/extractor-bundle/latest`: Endpoint để tải bundle extractor.
-   BullMQ + Redis.
-   yt-dlp vẫn là một trong các chiến lược, nhưng được gọi bởi một module extractor thay vì hardcode.
-   Dockerfile có yt-dlp và ffmpeg.

### Không Build Trong MVP

-   Puppeteer.
-   Proxy rotation.
-   AdMob, In-app purchase/Pro.
-   Private folder/PIN lock.
-   Onboarding nhiều slide.
-   Self-hosted APK update trong bản CHPlay.
-   Subtitle, PiP, speed control.

---

## 4. POC Bắt Buộc

### POC 1 — Request Interception (Dart)

Tạo một màn WebView thử nghiệm:

-   Dùng `shouldInterceptRequest` để log tất cả các request mạng.
-   Lọc ra các request có `content-type` là video/audio hoặc URL có đuôi `.mp4`/`.m3u8`.
-   Gửi thông tin request (URL, headers) về cho Flutter.

**Pass khi**: Mở một trang video, log ở Android Studio (Logcat) hiển thị đúng URL và header của file media mà không cần dùng JavaScript.

### POC 2 — Kotlin Download Service

Tạo một app Flutter đơn giản với một nút "Tải Test".

-   Bấm nút, Flutter gọi MethodChannel để yêu cầu Kotlin tải một file lớn (ví dụ: 100MB).
-   Kotlin `DownloadService` khởi chạy, hiển thị `ForegroundService` notification.
-   Service tải file theo chunk (ví dụ 5MB/chunk), cập nhật progress trên notification.
-   Giả lập app bị kill, sau đó mở lại, `WorkManager` tự động kích hoạt lại service để tải tiếp phần còn lại.

**Pass khi**: File được tải về thành công, chịu được việc app bị tắt giữa chừng.

### POC 3 — Backend Extractor Module

-   Tạo một worker đơn giản có khả năng:
    -   Tải một file kịch bản JS từ một URL.
    -   Thực thi một hàm trong file JS đó với tham số đầu vào (ví dụ: URL của trang).
    -   Nhận lại kết quả là một object JSON.

**Pass khi**: Worker có thể chạy một kịch bản extractor được cung cấp từ bên ngoài một cách linh hoạt.

---

## 5. Database MVP

Bảng `downloads` cần thêm trường để quản lý download theo chunk:

```sql
CREATE TABLE downloads (
  id TEXT PRIMARY KEY,
  source_url TEXT NOT NULL,
  media_url TEXT NOT NULL,
  title TEXT,
  file_path TEXT,
  file_size INTEGER,
  downloaded_bytes INTEGER DEFAULT 0, -- Thay cho 'downloaded'
  chunk_info TEXT, -- JSON lưu trữ tiến trình của các chunk
  thumbnail TEXT,
  quality TEXT,
  ext TEXT DEFAULT 'mp4',
  is_hls INTEGER DEFAULT 0,
  replay_headers TEXT,
  status TEXT DEFAULT 'pending',
  progress REAL DEFAULT 0,
  error_code TEXT,
  error_msg TEXT,
  retry_count INTEGER DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
```

---

## 6. Screens MVP

(Không thay đổi)

---

## 7. Definition Of Done

Detection:

-   **Pass**: `shouldInterceptRequest` bắt được media URL và header từ các trang test.
-   **Pass**: FAB chỉ hiện khi có media hợp lệ từ tầng Dart.

Download:

-   **Pass**: Download được quản lý hoàn toàn bởi Kotlin `ForegroundService`.
-   **Pass**: Tải file theo chunk và có thể resume khi app bị kill.
-   **Pass**: HLS pipeline được tích hợp vào download service — download .m3u8 playlist, tải các segment .ts, dùng `ffmpeg` merge thành file .mp4 hoàn chỉnh.

Backend:

-   **Pass**: Worker có thể load và chạy một extractor module từ một nguồn ngoài.
-   **Pass**: Endpoint `/app/extractor-bundle/latest` hoạt động.

Policy/stability:

-   **Pass**: Tuân thủ tất cả các quy tắc cũ.
-   **Pass**: App hoạt động ổn định khi download ở chế độ nền.

---

## 8. Timeline

-   **POC**: 3-5 ngày (POC 1 ✅, POC 2 ✅, POC 3 ⏳).
-   Backend (Kiến trúc Module): 1 tuần (đã code xong, cần verify POC 3).
-   **Dart Detection**: 1 tuần.
-   Flutter UI (Browser, Quality Picker): 1 tuần.
-   **Kotlin Download Engine**: 2 tuần (đã code POC, cần polish + integrate).
-   Player + Files/Downloads screens: 1 tuần.
-   Test tích hợp và policy: 1 tuần.

Tổng: ~6-8 tuần cho bản test nội bộ với kiến trúc Hybrid.
