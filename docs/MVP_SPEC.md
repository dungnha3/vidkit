# 🚀 MVP SPEC — v5.2 | VideoDowload

> Kiến trúc Hybrid: Dart detection + Native download + Extractor Module
> Cập nhật: 2026-07-19 (Configuration Hardening & Final Fixes)

---

## 1. Mục Tiêu

Ứng dụng tải video Android với kiến trúc hybrid, ổn định, bảo mật và hiệu năng cao.

---

## 2. Nguyên Tắc

1. YouTube và nội dung DRM block ngay từ đầu.
2. Download Engine dùng Kotlin Foreground Service.
3. Detection ưu tiên Dart Interception (\shouldInterceptRequest\).
4. Không log cookie/token/full URL.
5. Client-first: WebView detect được thì tải trực tiếp; backend là fallback.
6. Security-first: Mọi sensitive data phải được encrypt/hash.
7. **Configuration-first**: Cấu hình phải nhất quán và ổn định trước khi deploy.

---

## 3. Đã Xây Dựng (v5.2)

### Flutter App
- **Browser Screen:** \InAppWebView\ + \shouldInterceptRequest\ + \BackendApiService\ fallback
- **Quality Picker:** Bottom sheet danh sách formats với badge màu
- **Downloads Screen:** Riverpod state + progress bar + status icons
- **Files Screen:** Grid view + empty state icon + retry button
- **Player Screen:** \media_kit\ player với gesture controls
- **Secure Vault:** Per-device AES-256 encryption, SHA-256 hashed PINs
- **Multi-tab Browsing, AdBlocker, Clipboard Detection, Batch Grabber**
- **Monetization:** AdMob, RevenueCat IAP
- **Micro-animations & Polished UI**

### Native (Kotlin)
- **DownloadService:** ForegroundService + notification
- **MethodChannel / EventChannel:** Giao tiếp Kotlin ↔ Dart
- **MediaStore:** Lưu file public

### Backend (Fastify + BullMQ)
- **API Endpoints:** \/extract\, \/result\, \/health\
- **Security:** SSRF protection, CORS whitelist, HSTS, CSP
- **Sandbox:** Node.js \m\ (⚠️ Cần nâng cấp lên isolated-vm)
- **HLS Pipeline:** yt-dlp + ffmpeg merge \.ts\ → \.mp4\

### Configuration (FIXED - 2026-07-19)
- ✅ **Android SDK:** \compileSdk = 34\, \minSdk = 24\, \	argetSdk = 34\
- ✅ **Java Version:** Thống nhất **Java 17** trên toàn bộ project.
- ✅ **Kotlin Version:** \1.8.22\ (plugin) và \1.8.0\ (stdlib) - ổn định và tương thích.
- ✅ **Gradle Scripts:** Đã sửa lỗi cú pháp và API deprecated.
- ✅ **Dependencies (Flutter):** Nâng cấp \google_mobile_ads\, \purchases_flutter\ và thay thế \fmpeg_kit_flutter_new\ bằng bản chính thức.
- ✅ **Dependencies (Backend):** Nâng cấp các package chính (\astify\, \ullmq\, \helmet\...).
- ✅ **Linting:** Bật các quy tắc nghiêm ngặt cho cả Flutter và TypeScript.

### Security (v5.1)
- **Score:** 9.0/10 ✅ (Production Ready)
- **Fixes:** 4/4 critical vulnerabilities đã được vá.
- **Xem:** \docs/SECURITY_AUDIT.md\

---

## 4. Các Vấn Đề Còn Tồn Đọng

### Performance (Score: 7.5/10 🟡)
- **P1 Bug:** Rebuild toàn bộ Downloads list khi cập nhật progress.
- **P1 Bug:** Tác vụ mã hóa file chặn luồng UI.
- **Xem:** \docs/PERFORMANCE_AUDIT.md\

### Code Quality (Score: 8.5/10 🟢)
- **P2 Issue:** Một số comments/chuỗi văn bản tiếng Việt còn sót lại.
- **P2 Issue:** Hàm \moveToVault\ còn dài.
- **Xem:** \docs/NAMING_READABILITY_AUDIT.md\

### Logic (Score: 7.0/10 🟡)
- **P2 Bug:** Race condition khi phát hiện media.
- **P2 Bug:** Vòng lặp polling không xử lý lỗi.
- **Xem:** \docs/LOGIC_BUGS_AUDIT.md\

---

## 5. Test Coverage
\\\
backend/test/                       # 91 tests, 12 files
Flutter test/                       # 20 tests, 4 files

Security tests needed:              # TODO
├── vault_encryption_test.dart
├── pin_hashing_test.dart
└── ssrf_protection.test.ts

Performance tests needed:           # TODO
└── downloads_list_benchmark_test.dart
\\\

---

## 6. Trạng thái Build
- **Lần build thành công cuối cùng:** 2026-07-19 (sau khi fix config)
- **Trạng thái:** 🟢 **STABLE** - Sẵn sàng cho testing và deploy.
