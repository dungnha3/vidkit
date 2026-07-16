# 🔧 TECH STACK SPEC — All Video Downloader & Player
> v3.2 | Cập nhật: 2026-07-15  
> Stack theo chuẩn 2026. Các quyết định đã được tham chiếu với best practices hiện tại.

---

## 1. Backend

### Runtime & Framework
- **Node.js** 22+ LTS (không cần Go/Rust — subprocess gọi yt-dlp/ffmpeg là đủ)
- **TypeScript** 5.6+ strict, ESM
- **Fastify** v5 (TypeBox type provider)
- **Pino** logger (structured JSON)

### Queue
- **BullMQ** v5 (Redis-based, đã có sẵn Redis infrastructure)
- **Bee-Queue** không cần — lightweight hơn nhưng BullMQ đã đáp ứng tốt

### Sandbox
- **Node.js `vm` module** (built-in) — chạy extractor script trong VM context riêng.
- vm2 đã EOL từ 2024. Có thể nâng lên `isolated-vm` hoặc `worker_threads` cho production hardening sau MVP.

### Dependencies chính
| Package | Version | Mục đích |
|---|---|---|
| fastify | ^5.1.0 | Web framework |
| bullmq | ^5.21.0 | Job queue |
| ioredis | ^5.4.1 | Redis client |
| axios | ^1.7.7 | HTTP client |
| cheerio | ^1.0.0 | HTML parse |
| lru-cache | ^11.x | Bundle cache |
| pino | ^9.5.0 | Logger |

### Cấu trúc thư mục
```
backend/
  src/
    index.ts              # Fastify app entry
    config/
      env.ts              # Biến môi trường
      domain-rules.ts     # Domain block list
    api/
      extract.route.ts    # POST /api/v1/extract
      result.route.ts     # GET /api/v1/result/:jobId
      health.route.ts     # GET /api/v1/health
      version.route.ts    # GET /app/version
      bundle.route.ts     # GET /app/extractor-bundle/latest
    queue/
      extract.queue.ts    # BullMQ queue definition
      extract.worker.ts   # Worker xử lý job
    extractors/
      provider.ts         # Nạp & cache module từ bundle
      sandbox.ts          # isolated-vm wrapper
      context.ts          # Tools cho extractor scripts
    cache/
      redis.client.ts     # Redis connection
    middleware/
      app-check.ts        # Firebase App Check
    types/
      extract.types.ts
      api.types.ts
  scripts/
    bundle-extractors.js  # Đóng gói extractor scripts
  extractors/             # Extractor mẫu
    default.extractor.js
    tiktok.extractor.js
    facebook.extractor.js
  Dockerfile
```

---

## 2. Flutter App & Native Android

### Runtime
- **Flutter** stable (mới nhất)
- **Kotlin** 2.0+ (K2 compiler mặc định)
- **Android min SDK** 24 (Android 7.0)

### Flutter Dependencies
| Package | Version | Mục đích |
|---|---|---|
| flutter_riverpod | ^3.3.2 | State management (standard 2026) |
| flutter_inappwebview | ^6.1.5 | WebView browser & content blocker |
| media_kit | latest | Video player (MP4/HLS) |
| media_kit_video | latest | Video renderer |
| media_kit_native_event_loop | latest | Native loop cho media_kit |
| go_router | latest | Navigation |
| sqflite | latest | SQLite database |
| dio | (giữ lại) | Gọi API backend |
| local_auth | ^2.3.0 | Xác thực PIN/Vân tay cho Secure Vault |
| flutter_secure_storage| ^9.0.0 | Lưu trữ khóa mã hóa & mã PIN an toàn |
| encrypt | ^5.0.3 | Mã hóa tệp tin video trong Secure Vault |
| receive_sharing_intent| ^1.8.0 | Nhận link chia sẻ từ các app MXH khác |
| google_mobile_ads | ^5.1.0 | Tích hợp quảng cáo AdMob (Banner, Interstitial, Reward) |
| purchases_flutter | ^8.1.0 | Quản lý gói cước nâng cấp Premium qua RevenueCat |

### Native Android Dependencies
| Library | Version | Mục đích |
|---|---|---|
| OkHttp | 5.4.0 | HTTP client cho download engine |
| kotlinx-coroutines | latest | Async operations |
| work-runtime-ktx | latest | WorkManager resume |
| lifecycle-service | latest | ForegroundService |

### Lưu ý Storage & Security (Android)
- File sau khi download được lưu vào **app-private directory** (`Android/data/...`) rồi copy ra public folder qua **MediaStore API** nếu bật Sync Gallery.
- Thư mục Secure Vault nằm hoàn toàn trong phân vùng riêng tư của app (`context.filesDir/vault`), được mã hóa bằng AES-256 (sử dụng thư viện `encrypt` với khóa lưu trong Android Keystore qua `flutter_secure_storage`).
- Android 10+: dùng `MediaStore.Downloads` với `RELATIVE_PATH = Downloads/VideoDownload`.
- Android 14+: cần `FOREGROUND_SERVICE_DATA_SYNC` permission + `foregroundServiceType="dataSync"` trong manifest.
- File manager app hiển thị ở `Downloads/VideoDownload/`. Tab Files trong app đọc từ `Android/data/.../files/`.
- Không dùng `MANAGE_EXTERNAL_STORAGE`. Không request quyền storage rộng.

### So sánh với alternatives 2026
| Công nghệ dùng | Thay vì | Lý do |
|---|---|---|
| Riverpod | BLoC / GetX | Riverpod 3.x là default 2026, compile-safe, offline persistence |
| flutter_inappwebview | webview_flutter | Giàu tính năng hơn (JS handler, headless, camera) |
| media_kit | video_player | Support codec rộng, desktop support |
| OkHttp tự code | Ketch / Fetch | Linh hoạt, kiểm soát chunk logic |
| Fastify + Node.js | Go / Rust | Đủ nhanh cho API, team dễ maintain |

---

## 3. Infra
- **Container:** Docker (Node.js 22-bookworm-slim)
- **Host:** Railway / Fly.io
- **Redis:** Upstash / Railway Redis
- **Log:** Pino + stdout
- **Monitoring:** Firebase Crashlytics
