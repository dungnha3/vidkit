# 📋 TASK SPEC — Checklist MVP (Kiến trúc Hybrid v3.1)
> v3.1 | Cập nhật: 2026-07-15  
> Lộ trình phát triển sản phẩm theo kiến trúc Hybrid (Dart detection + Native download).
> Luôn tham chiếu `CLAUDE.md` + các skill trong `.claude/skills/`.

---

### ✅ Phase 0 — Hoạch định & Thiết kế (Đã hoàn tất)

-   [x] Hoàn tất product direction, chốt brand.
-   [x] Chốt domain block list ban đầu.
-   [x] Chuẩn bị link test cho các POC.
-   [x] **Quyết định nâng cấp kiến trúc lên Hybrid và Extractor Module.**
-   [x] Cập nhật toàn bộ tài liệu đặc tả và cấu trúc thư mục (CLAUDE.md, docs/, .claude/skills/).

---

### ✅ Phase 1 — Tái cấu trúc Backend (Đã hoàn tất)

-   [x] Xây dựng nền tảng cho Extractor Module (`provider.ts`, `sandbox.ts`).
-   [x] Tạo các kịch bản extractor mẫu (`default`, `tiktok`, `facebook`).
-   [x] Cập nhật Worker để thực thi kịch bản từ Provider.
-   [x] Thêm script để đóng gói và endpoint để phục vụ extractor bundle.

---

### ✅ Phase 2 — POC Kiến trúc Hybrid (Đã hoàn tất)

-   [x] **POC 2.1:** Dart Request Interception — `shouldInterceptRequest` ở tầng Dart.
-   [x] **POC 2.2:** Kotlin Foreground Download Service — multi-chunk + ResumeWorker + WorkManager.
-   [x] **POC 2.3:** Backend Extractor Module — sandbox vm, test pass 3/3.
-   [x] POC đã được tích hợp vào `video_downloader_app/` và xoá thư mục `poc_*`.

---

### ✅ Phase 3 — Tích hợp Lõi Native (Đã hoàn tất)

-   [x] **Detection Service (Dart):** `shouldInterceptRequest` trong BrowserScreen, Riverpod state.
-   [x] **Download Engine (Kotlin):**
    -   [x] `DownloadForegroundService` với OkHttp 5.x.
    -   [x] Multi-chunk download + fallback single-stream.
    -   [x] `DownloadResumeWorker` (WorkManager) cho resume.
    -   [ ] ~~HLS pipeline~~ — chuyển sang phase sau.
-   [x] **Native Bridge:** MethodChannel + EventChannel đầy đủ.
-   [x] **Storage:** MediaStore API (Android 10+), permissions (Android 13+), file copy ra Downloads/VideoDownload.
-   [ ] **Database (SQLite):** — chuyển sang phase sau.

---

### Phase 4 — Xây dựng Giao diện Flutter (Đang thực hiện)

-   [x] **Browser Screen:** InAppWebView + shouldInterceptRequest + FAB + quality picker.
-   [x] **Downloads Screen:** Theo dõi tiến trình qua EventChannel + Riverpod.
-   [x] **Files Screen:** Xem file từ app directory + permission handling + nút Play.
-   [x] **Player Screen:** media_kit, full-screen dark mode.
-   [ ] **Quality Picker Sheet:** Cập nhật giao diện theo UI_SPEC.md.
-   [ ] **Database DAO:** Lưu lịch sử download vào SQLite.

---

### Phase 5 — Test & Chuẩn bị Release

Mục tiêu: Đảm bảo ứng dụng ổn định, tuân thủ chính sách và sẵn sàng phát hành.

-   [ ] **Tích hợp Firebase**: App Check, Crashlytics, Remote Config.
-   [ ] **Kiểm tra Policy**: Rà soát lại UI, ngôn ngữ, icon để đảm bảo tuân thủ chính sách Google Play.
-   [ ] **Test trên nhiều thiết bị**: Kiểm tra trên Android 10, 13, 14+.
-   [ ] **Test các kịch bản khó**: Tải file lớn, mất mạng giữa chừng, hết dung lượng...
-   [ ] **Hoàn tất Store Listing**: Chuẩn bị Privacy Policy, Data Safety, screenshot.
