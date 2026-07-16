# 📋 TASK SPEC — v4.0 | Lộ trình thực thi & xác minh tự động

> Luôn tham chiếu `CLAUDE.md` cho quy trình làm việc và `ARCHITECTURE.md` cho kiến trúc tổng thể.

---

### ✅ Phase 0 — Hoạch định & Thiết kế (Đã hoàn tất)

-   [x] **Hoàn tất product direction, chốt brand.**
-   [x] **Chốt domain block list ban đầu.**
    -   *Verification:* Đã được xác nhận trong `backend/src/config/domain-rules.ts` và được test bởi `backend/test/domain-rules.test.ts`.
-   [x] **Chuẩn bị link test cho các POC.**
-   [x] **Quyết định nâng cấp kiến trúc lên Hybrid và Extractor Module.**
-   [x] **Cập nhật toàn bộ tài liệu đặc tả.**
    -   *Verification:* `CLAUDE.md` v4.0, các file `docs` và `skills` đã được review.

---

### ✅ Phase 1 — Tái cấu trúc Backend (Đã hoàn tất)

-   [x] **Xây dựng nền tảng cho Extractor Module.**
    -   *Verification:* Logic trong `provider.ts` và `sandbox.ts` đã được kiểm tra bằng unit test trong `backend/test/provider.test.ts` và `backend/test/module_execution.test.ts`.
-   [x] **Tạo các kịch bản extractor mẫu.**
-   [x] **Cập nhật Worker để thực thi kịch bản.**
-   [x] **Thêm script để đóng gói và endpoint để phục vụ extractor bundle.**
    -   *Verification:* Cần bổ sung integration test để gọi endpoint `/app/extractor-bundle/latest` và xác nhận nó trả về bundle hợp lệ.

---

### ✅ Phase 2 — POC Kiến trúc Hybrid (Đã hoàn tất)

-   [x] **POC 2.1:** Dart Request Interception.
    -   *Verification:* Logic được kiểm tra thông qua E2E test của Browser Screen (Phase 4).
-   [x] **POC 2.2:** Kotlin Foreground Download Service.
    -   *Verification:* Logic được kiểm tra bằng Integration Test, gọi `MethodChannel` và lắng nghe `EventChannel` để xác nhận dịch vụ chạy và trả về tiến trình.
-   [x] **POC 2.3:** Backend Extractor Module.
    -   *Verification:* Đã được test trong `backend/test/module_execution.test.ts`.

---

### ✅ Phase 3 — Tích hợp Lõi Native (Đã hoàn tất)

-   [x] **Detection Service (Dart):**
    -   *Verification:* E2E test dùng `playwright` trên bản web, điều hướng tới trang có media và xác nhận FAB hiển thị.
-   [x] **Download Engine (Kotlin):**
    -   *Verification:* Integration test trên thiết bị Android, kích hoạt download và xác nhận `EventChannel` báo cáo thành công 100%.
-   [x] **Native Bridge:**
    -   *Verification:* Được kiểm tra gián tiếp qua các Integration test của Detection và Download.
-   [x] **Storage:**
    -   *Verification:* Tạm thời xác nhận qua log trả về của `DownloadService`. Cần test kỹ hơn ở Phase 5.
-   [x] **Database DAO (SQLite):**
    -   *Verification:* Unit test cho `DownloadDao` thực hiện các thao tác create, read, update và xác nhận kết quả.

---

### ✅ Phase 4 — Xây dựng Giao diện Flutter (Đã hoàn tất)

-   [x] **Browser Screen & Quality Picker Sheet:**
    -   *Verification:* Không dùng Widget Test cho toàn bộ màn hình này do sự phức tạp của `InAppWebView`. Thay vào đó: 1) Dùng **Integration Test** để xác minh luồng hoạt động trên môi trường đầy đủ. 2) Dùng **Playwright** trên bản web để xác minh UI và chụp ảnh màn hình.
-   [x] **Downloads Screen:**
    -   *Verification:* Widget test, cung cấp danh sách `DownloadTask` giả lập qua Riverpod `overrides` và xác nhận UI hiển thị đúng (progress bar, status text...).
-   [x] **Files Screen & Player Screen:**
    -   *Verification:* Widget test, cung cấp danh sách file giả lập và xác nhận grid/list hiển thị. Test hành động click "Play" có điều hướng đến `PlayerScreen`.

---

### 🔄 Phase 5 — Test, Ổn định & Chuẩn bị Release (Đang thực hiện)

Mục tiêu: Đảm bảo ứng dụng ổn định, tuân thủ chính sách và sẵn sàng phát hành bằng các quy trình tự động.

-   [ ] **Tăng cường Test Coverage cho Backend**
    -   *Verification:* Chạy `npm test` trong thư mục `backend` và đảm bảo tất cả các test case đều pass.
-   [ ] **Bổ sung Widget & Integration Tests cho App**
    -   *Verification:* Chạy `flutter test` và `flutter test integration_test` và đảm bảo tất cả các test case đều pass.
-   [ ] **Tích hợp Firebase**
    -   *Implementation Hint:* Dùng `firebase` plugin.
    -   *Verification:*
        1.  Dùng `firebase` plugin để kiểm tra trạng thái App Check trên Firebase Console.
        2.  Tạm thời thêm một nút để gây crash có chủ đích. Chạy app, nhấn nút, sau đó dùng `firebase` plugin để kiểm tra xem báo cáo lỗi có xuất hiện trong Crashlytics không.
-   [ ] **Thiết lập GitHub Actions CI/CD**
    -   *Implementation Hint:* Dùng `github` plugin để tạo file `.github/workflows/build-test.yml`.
    -   *Verification:* Workflow sẽ tự động chạy khi có PR. Dùng `github` plugin để kiểm tra trạng thái của Action run, xác nhận các job `backend-test` và `flutter-test` đều "xanh".
-   [ ] **Kiểm tra Policy tuân thủ Google Play**
    -   *Implementation Hint:* Dùng `Grep` để quét toàn bộ codebase, tìm các từ khóa bị cấm (vd: "YouTube", "yt-dlp", tên các MXH lớn trong phần mô tả cho người dùng).
    -   *Verification:* Đây là bước bán tự động. Tôi sẽ báo cáo lại các phát hiện, bạn là người ra quyết định cuối cùng.
-   [ ] **Hoàn tất Store Listing**
    -   *Implementation Hint:* Dùng `play-store-mcp` (nếu có) hoặc hướng dẫn bạn chuẩn bị các file `metadata.txt`, `release-notes.txt`.
    -   *Verification:* Manual.

---
        1.  Tạo ảnh chụp màn hình tự động bằng `playwright` trên bản web hoặc `integration_test` trên máy ảo.
        2.  Yêu cầu bạn review các nội dung text (Privacy Policy, Data Safety).

---

### Phase 6 — Mở rộng (Tương lai)

-   [ ] **HLS Pipeline:** Tải và ghép các file `.ts` từ playlist `.m3u8`.
-   [ ] **Tích hợp Extractor Backend:** App sẽ gọi backend để lấy link media cho các trang khó.
-   [ ] **Cải thiện UI/UX:** Dựa trên feedback và các skill `taste-ui.md`.
