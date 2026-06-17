# 📋 TASK SPEC — Checklist MVP
> v2.0 | Cập nhật: 2026-06-17  
> Làm theo thứ tự. Không nhảy vào UI lớn trước khi POC extraction pass.
> Trước Phase 0, hoàn tất [PREFLIGHT_CHECKLIST.md](./PREFLIGHT_CHECKLIST.md).

---

## Phase -1 — Preflight

- [ ] Hoàn tất product direction.
- [ ] Chốt domain block list.
- [ ] Chuẩn bị link test.
- [ ] Có thiết bị Android thật.
- [ ] Chốt storage MVP.
- [ ] Chốt Prototype 1: Browser WebView + detection JS + FAB + direct MP4 download.

Exit criteria:

- `PREFLIGHT_CHECKLIST.md` không còn mục blocker.

---

## Phase 0 — POC Extraction

- [ ] Cài và chạy được `yt-dlp` local.
- [ ] Test TikTok link thật, lấy được format tải được.
- [ ] Test Instagram link thật với cookie/session nếu cần.
- [ ] Test Facebook link thật với cookie/session nếu cần.
- [ ] Test request replay bằng curl với header/cookie lấy từ browser.
- [ ] Test WebView POC bắt direct MP4 và HLS mà không gọi backend.
- [ ] Test client replay với `referer` từ WebView.
- [ ] Ghi lại domain nào pass/fail, lỗi gì, cần cookie không.
- [ ] Chốt MVP có hỗ trợ FB/TikTok/IG ngay hay chỉ generic downloader trước.

Exit criteria:

- Ít nhất 2/3 site mục tiêu pass bằng link thật.
- Generic direct MP4/HLS pass.
- Client-first direct/replay pass.
- Có danh sách domain blocked.

---

## Phase 1 — Project Skeleton

### Flutter

- [ ] Tạo Flutter project Android only.
- [ ] Cấu hình package theo `TECH_STACK_SPEC.md`.
- [ ] Tạo app theme dark mode.
- [ ] Tạo GoRouter với 3 tab: Browser, Downloads, Files.
- [ ] Tạo route player: `/files/player/:id`.
- [ ] Tạo SQLite database version 1.
- [ ] Tạo model `DownloadItem`, `DetectedMedia`, `ExtractFormat`.

### Backend

- [ ] Tạo backend TypeScript strict ESM.
- [ ] Cấu hình Fastify + CORS + Helmet + rate limit.
- [ ] Tạo env validation.
- [ ] Tạo Redis client.
- [ ] Tạo BullMQ queue và worker skeleton.
- [ ] Tạo Dockerfile có yt-dlp, ffmpeg.

Exit criteria:

- Flutter app mở được 3 tab rỗng.
- Backend `/health` chạy local.
- Redis queue init không lỗi.

---

## Phase 2 — Backend Extractor

- [ ] Implement domain rules và blacklist.
- [ ] Implement `POST /api/v1/extract`.
- [ ] Implement `GET /api/v1/result/:jobId`.
- [ ] Implement `GET /api/v1/health`.
- [ ] Implement `GET /app/version`.
- [ ] Implement `ytdlp.extractor.ts` bằng `execFile`.
- [ ] Implement `html.extractor.ts` bằng cheerio.
- [ ] Cache kết quả extract trong Redis 1 giờ.
- [ ] Map lỗi về Error Taxonomy.
- [ ] Verify Firebase App Check.
- [ ] Test backend bằng curl/Postman với link POC.
- [ ] Đảm bảo backend chỉ là fallback, không bắt buộc cho direct/replay download.

Exit criteria:

- API đúng `API_CONTRACT.md`.
- yt-dlp timeout rõ ràng.
- Domain blocked trả `DOMAIN_BLOCKED`.
- Không log cookie/token/full URL.

---

## Phase 3 — Browser & Detection

- [ ] Browser screen có URL bar, back, forward, reload.
- [ ] Tích hợp InAppWebView.
- [ ] Lưu browser history cơ bản.
- [ ] L1 detect media URL extension.
- [ ] L2 detect content-type media.
- [ ] L3 hook XHR/fetch/video tag.
- [ ] Build `DetectedMedia` từ detection event.
- [ ] Filter ad/tracking URL cơ bản.
- [ ] Implement media classifier score trước khi hiện FAB.
- [ ] Hiển thị Floating Download Button khi có media.
- [ ] Quality Picker Bottom Sheet gọi backend nếu cần.

Exit criteria:

- Direct MP4 test page hiện FAB.
- HLS test page hiện FAB.
- Site blocked không hiện download flow.
- Direct/replay case tải được mà không gọi backend.

---

## Phase 4 — Download Engine

- [ ] Tạo Dio client với timeout rõ ràng.
- [ ] Tạo Isolate download worker.
- [ ] Direct MP4 single stream download.
- [ ] Resume bằng Range header.
- [ ] Request replay download với whitelist header.
- [ ] HLS parser cơ bản.
- [ ] HLS segment downloader.
- [ ] AES-128 decrypt bằng pointycastle.
- [ ] Temp file + atomic rename.
- [ ] Storage check trước download.
- [ ] Notification progress.
- [ ] Đánh giá Android background kill; chỉ thêm Kotlin foreground service nếu Isolate không đủ.
- [ ] Multi-chunk để sau, chỉ bật qua Remote Config khi test ổn.

Exit criteria:

- Tải MP4 direct pass.
- Resume MP4 pass.
- Tải MP4 replay pass.
- Tải HLS không encrypt pass.
- Tải HLS AES-128 test fixture pass.
- Tắt app giữa chừng không corrupt DB.

---

## Phase 5 — Downloads, Files, Player

- [ ] Downloads screen hiển thị pending/running/paused/completed/failed.
- [ ] Pause/resume/cancel.
- [ ] Files screen hiển thị file đã tải.
- [ ] Delete file + delete DB record có confirm.
- [ ] media_kit player mở file local.
- [ ] Controls auto-hide.
- [ ] Double tap seek ±10s.
- [ ] Basic brightness/volume gesture nếu ổn định.

Exit criteria:

- Tải xong xuất hiện trong Files.
- Tap file mở player.
- Delete không để record mồ côi.

---

## Phase 6 — Policy & Release Readiness

- [ ] Icon/logo riêng, không clone ảnh tham chiếu.
- [ ] App name không gây hiểu nhầm với app/platform khác.
- [ ] Privacy Policy có mô tả cookie/header, storage, analytics.
- [ ] Data Safety khai báo đúng.
- [ ] Permission review: không dùng `MANAGE_EXTERNAL_STORAGE` nếu không bắt buộc.
- [ ] Block YouTube/DRM kiểm tra bằng test.
- [ ] Crashlytics hoạt động.
- [ ] Remote Config kill switch hoạt động.
- [ ] Test Android 10, 13, 14+.

Exit criteria:

- Build release cài được trên thiết bị thật.
- Không crash trong flow chính.
- Checklist policy không còn mục đỏ.
