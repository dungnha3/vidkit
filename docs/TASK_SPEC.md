# 📋 TASK SPEC — v5.0 | Lộ trình thực thi & xác minh tự động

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
    -   *Verification:* Đã kiểm tra qua `backend/test/provider.test.ts`.

---

### ✅ Phase 2 — POC Kiến trúc Hybrid (Đã hoàn tất)

-   [x] **POC 2.1:** Dart Request Interception.
    -   *Verification:* `shouldInterceptRequest` trong `BrowserScreen` bắt được media URL từ các request.
-   [x] **POC 2.2:** Kotlin Foreground Download Service.
    -   *Verification:* Logic được kiểm tra bằng Integration Test.
-   [x] **POC 2.3:** Backend Extractor Module.
    -   *Verification:* Đã được test trong `backend/test/module_execution.test.ts`.

---

### ✅ Phase 3 — Tích hợp Lõi Native (Đã hoàn tất)

-   [x] **Detection Service (Dart):** `shouldInterceptRequest` trong `BrowserScreen`.
-   [x] **Download Engine (Kotlin):** `MethodChannel` + `EventChannel` qua `DownloadService`.
-   [x] **Native Bridge:** `MethodChannel` / `EventChannel`.
-   [x] **Storage:** Lưu file qua `MediaStore`.
-   [x] **Database DAO (SQLite):** `DownloadDao` CRUD.

---

### ✅ Phase 4 — Xây dựng Giao diện Flutter (Đã hoàn tất)

-   [x] **Browser Screen & Quality Picker Sheet:**
    -   `InAppWebView` + `shouldInterceptRequest` + FAB + Bottom Sheet.
-   [x] **Downloads Screen:** Riverpod state, progress bar, status icons.
-   [x] **Files Screen & Player Screen:** Grid view files, `media_kit` player.

---

### ✅ Phase 5 — Test, Ổn định & Chuẩn bị Release (Đã hoàn tất)

| Task | Trạng thái |
|:---|:---:|
| Tăng cường Backend Test Coverage | ✅ **87 tests, 11 files** (thêm 63 tests) |
| Widget & Integration Tests cho App | ✅ **20 tests, 4 files** (thêm 16 tests) |
| Tích hợp Firebase (AppCheck, Crashlytics) | ✅ `main.dart`, crash button |
| Thiết lập GitHub Actions CI/CD | ✅ `.github/workflows/build-test.yml` |
| Kiểm tra Policy Google Play | ✅ Quét codebase — sạch |
| Store Listing | ✅ `PRIVACY_POLICY.md` (bỏ qua ảnh chụp màn hình) |

---

### ✅ Phase 6 — Backend Mở rộng & UI/UX (Đã hoàn tất)

Mục tiêu: Mở rộng khả năng backend và cải thiện giao diện người dùng.

| Task | Mô tả | Trạng thái |
|:---|:---|:---:|
| **A1: HLS Pipeline** | Backend merge `.ts` → `.mp4` qua yt-dlp+ffmpeg | ✅ |
| **A2: Strategy Router** | Thêm `case 'hls_merge'` vào router | ✅ |
| **B1: BackendApiService** | Dart service gọi backend API (`POST /extract`, poll) | ✅ |
| **B2: BrowserScreen integration** | Fallback gọi backend khi interception không detect media | ✅ |
| **C1: Empty states** | FilesScreen: icon + retry button | ✅ |
| **C2: Format badges** | Quality picker: màu sắc badge theo định dạng (cyan/green/amber) | ✅ |

---

### 🚀 Phase 7 — Tính Năng Premium & Gắn Quảng Cáo ("Bá Đạo" Phase)

Mục tiêu: Đưa mô hình kiếm tiền (Ads & Subscriptions) vào app, phân chia các giới hạn Free vs Pro, và hoàn tất các tính năng cao cấp để đánh bại đối thủ.

-   [ ] **Task 7.1 — Duyệt web Đa thẻ (Multi-tab) & Desktop Site**
    -   *Implementation Hint:* Sử dụng `tabsListProvider` (Riverpod) quản lý danh sách WebView. Thêm Grid Tab Manager UI và Desktop Site toggle.
    -   *Verification:* Widget test giả lập đóng/mở thẻ và kiểm tra thay đổi User-Agent.
-   [ ] **Task 7.2 — Tích hợp bộ chặn quảng cáo (AdBlocker)**
    -   *Implementation Hint:* Tải danh sách EasyList dạng JSON và đưa vào settings `contentBlockers` của `InAppWebView`.
    -   *Verification:* Điều hướng trình duyệt tới trang test ad script, xác nhận các request tới domain quảng cáo bị chặn hoàn toàn.
-   [ ] **Task 7.3 — Smart Link Sniffer (Clipboard & Share Target)**
    -   *Implementation Hint:* Dùng `receive_sharing_intent` nhận link chia sẻ từ MXH khác. Lắng nghe clipboard lúc mở app.
    -   *Verification:* Kiểm tra hiển thị Auto-download Dialog khi phát hiện link video hợp lệ trong clipboard hoặc từ share sheet.
-   [ ] **Task 7.4 — Secure Vault (PIN & Biometric Lock) & Sync to Gallery**
    -   *Implementation Hint:* Dùng `local_auth` xác thực. Mã hóa AES-256 byte video lưu trong thư mục private (`.nomedia`).
    -   *Verification:* Unit test mã hóa/giải mã video. Xác nhận video ẩn không hiển thị trong thư viện điện thoại.
-   [ ] **Task 7.5 — Tích hợp quảng cáo AdMob (Google Mobile Ads)**
    -   *Implementation Hint:* Gắn SDK `google_mobile_ads`. Hiển thị Banner ở Home/Settings, Interstitial khi bấm Tải/Tải xong, và Rewarded Ads để mở khóa tạm thời.
    -   *Verification:* Chạy app ở chế độ Test Ads, xác nhận cả 3 loại quảng cáo hiển thị chuẩn xác và kích hoạt đúng sự kiện/callback.
-   [ ] **Task 7.6 — Nâng cấp Premium qua RevenueCat / In-App Purchase**
    -   *Implementation Hint:* Tích hợp SDK `purchases_flutter` kết nối RevenueCat. Tạo màn hình Subscription chọn gói (Tháng/Năm/Trọn đời).
    -   *Verification:* Test mua hàng trên môi trường Sandbox (Google Play billing sandbox) thành công, cập nhật trạng thái User thành `Pro`.
-   [ ] **Task 7.7 — Cấu hình giới hạn tính năng Free vs Pro**
    -   *Implementation Hint:* Thiết lập logic kiểm tra:
        -   Nếu là `Free`: giới hạn 1 thẻ trình duyệt, chất lượng tối đa 720p (muốn 1080p phải xem Rewarded Ad), download đơn luồng, không cho vào Vault.
        -   Nếu là `Pro` (hoặc đã xem Rewarded Ad): Mở khóa toàn bộ giới hạn, tải đa luồng (8 luồng OkHttp), ẩn quảng cáo.
    -   *Verification:* Giả lập trạng thái Free/Pro và xác nhận các giới hạn hoạt động đúng đắn trên UI và engine tải native.
