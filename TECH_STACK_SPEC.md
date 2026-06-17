# 🔧 TECH STACK SPEC — All Video Downloader & Player
> v2.0 | Cập nhật: 2026-06-17  
> Mục tiêu: stack đủ mạnh cho MVP, không phình sang hệ thống enterprise quá sớm.

---

## 1. Nguồn Tham Chiếu Phiên Bản

Vì version framework thay đổi theo thời gian, khi bắt đầu code phải kiểm tra lại:

- Flutter SDK archive: https://docs.flutter.dev/install/archive
- Node.js releases: https://nodejs.org/en/about/previous-releases
- Google Play target API requirements: https://support.google.com/googleplay/android-developer/answer/11926878
- pub.dev cho Flutter packages.
- npm registry cho backend packages.

Ghi nhận tại ngày 2026-06-17:

- Flutter docs phản ánh Flutter 3.44.0.
- Node.js 24 là LTS, Node.js 22 vẫn LTS, Node.js 20 đã EOL theo lịch Node.
- Google Play target API phải kiểm tra ngay trước khi submit.

---

## 2. Backend

### Runtime

- Node.js: dùng Active LTS hoặc Maintenance LTS còn hỗ trợ. Ưu tiên Node.js 24 LTS.
- Language: TypeScript 5.x strict.
- Module: ESM.
- Package manager: npm hoặc pnpm, chọn một và lockfile nhất quán.

### `tsconfig.json`

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "strict": true,
    "noImplicitAny": true,
    "strictNullChecks": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "exactOptionalPropertyTypes": true,
    "outDir": "./dist",
    "rootDir": "./src"
  }
}
```

### Framework

- Fastify v5 nếu các plugin tương thích tại thời điểm setup; fallback Fastify v4 nếu v5 gây lỗi compatibility.
- Không dùng Express.
- Schema validation: TypeBox hoặc Zod. Nếu dùng Fastify schema thì ưu tiên TypeBox.
- Logging: Pino.

### Dependencies Backend MVP

Runtime:

- `fastify`
- `@fastify/cors`
- `@fastify/helmet`
- `@fastify/rate-limit`
- `@sinclair/typebox`
- `@fastify/type-provider-typebox`
- `axios`
- `cheerio`
- `bullmq`
- `ioredis`
- `zod`
- `firebase-admin`

Extractor/runtime binaries:

- `yt-dlp`
- `ffmpeg`

Không dùng trong MVP:

- `puppeteer`
- `puppeteer-extra`
- proxy agent packages
- browser fingerprint spoofing packages

Backend trong MVP là fallback extractor, không phải đường tải chính. Client phải ưu tiên media URL và replay header lấy được từ WebView trước khi gọi backend.

### Backend Folder

```text
backend/
  src/
    index.ts
    config/
      env.ts
      domain-rules.ts
    api/
      extract.route.ts
      result.route.ts
      health.route.ts
      version.route.ts
    queue/
      extract.queue.ts
      extract.worker.ts
    extractors/
      ytdlp.extractor.ts
      html.extractor.ts
      strategy.router.ts
    cache/
      redis.client.ts
    middleware/
      app-check.ts
      domain-blacklist.ts
    types/
      api.types.ts
      extract.types.ts
  package.json
  tsconfig.json
  Dockerfile
```

---

## 3. Flutter App

### Runtime

- Flutter: stable channel hiện tại của máy dev.
- Dart: version đi kèm Flutter stable.
- Android min SDK: 23 nếu package cho phép; nếu cần mở rộng thiết bị cũ mới cân nhắc 21.
- Target SDK: theo yêu cầu Google Play hiện hành trước lúc submit.
- Platform MVP: Android only.

### Dependencies Flutter MVP

Core:

- `flutter_riverpod`
- `go_router`
- `freezed_annotation`
- `json_annotation`
- `collection`
- `intl`
- `uuid`

Browser/detection:

- `flutter_inappwebview`

Network/download:

- `dio`
- `connectivity_plus`

Native Android bridge:

- Kotlin foreground service cho download dài nếu Flutter process có nguy cơ bị kill.
- MethodChannel/EventChannel cho progress, cancel, MediaStore save nếu cần.
- MVP có thể bắt đầu bằng Dart Isolate, nhưng spec phải giữ đường nâng cấp native service rõ ràng.

Player:

- `media_kit`
- `media_kit_video`
- `media_kit_libs_android_video`
- `screen_brightness`
- `wakelock_plus`

Storage/database:

- `sqflite`
- `path_provider`
- `permission_handler`
- `device_info_plus`

UI/media:

- `cached_network_image`
- `flutter_cache_manager`
- `flutter_local_notifications`
- `share_plus`
- `url_launcher`

Firebase:

- `firebase_core`
- `firebase_crashlytics`
- `firebase_remote_config`
- `firebase_app_check`
- `firebase_analytics`

Crypto:

- `pointycastle`

Dev:

- `build_runner`
- `freezed`
- `json_serializable`
- `flutter_lints`
- `mockito` hoặc `mocktail`

Không dùng trong MVP:

- `google_mobile_ads`
- `in_app_purchase`
- `flutter_downloader` làm engine chính
- packages liên quan private folder/PIN nếu chưa vào phase sau

---

## 4. Download Engine

Priority:

1. Single stream download bằng Dio, ghi file theo stream.
2. Resume bằng Range header nếu server trả `206 Partial Content`.
3. Request replay với whitelist header từ WebView.
4. HLS pipeline riêng.
5. Multi-chunk chỉ bật sau khi các bước trên ổn định.

Rules:

- Không load toàn bộ file vào RAM.
- Không retry 401/403 vô hạn.
- Không ghi đè file hoàn tất nếu chưa verify.
- Có temp file và rename atomically khi complete.
- Có storage check trước khi tải file lớn.
- Multi-chunk mặc định tắt trong MVP alpha; chỉ bật bằng Remote Config sau khi test CDN/signed URL đủ kỹ.
- Download dài phải có foreground notification; nếu Dart Isolate không ổn định khi background, chuyển sang Kotlin foreground service.

---

## 5. Domain Rules MVP

```ts
export type ExtractionStrategy =
  | 'direct_url'
  | 'html_parse'
  | 'ytdlp'
  | 'ytdlp_with_cookies'
  | 'blocked';
```

Default blocked:

- `youtube.com`, `youtu.be`, `music.youtube.com`
- `netflix.com`
- `disneyplus.com`
- `primevideo.com`
- `spotify.com`
- domain có DRM/paywall rõ ràng

Default strategy:

- direct media URL: `direct_url`
- generic page: `html_parse` rồi `ytdlp`
- TikTok/Twitter/Vimeo: `ytdlp`
- Instagram/Facebook: `ytdlp_with_cookies` nếu WebView có session

Client-first strategy:

```text
WebView media URL + headers
  → client direct/replay download
  → nếu fail do URL hết hạn: refresh qua backend
  → nếu không có media URL: backend yt-dlp/html_parse
```

Không gửi cookie lên backend nếu client replay có thể tải được.

---

## 6. Infra MVP

Local:

- Docker Compose cho Redis.
- Backend chạy local.
- Android device thật để test WebView/cookie/storage.

Deploy test:

- Railway/Fly.io/VPS nhỏ.
- Redis managed hoặc container riêng.
- Health endpoint bắt buộc.

Monitoring:

- Pino logs.
- Crashlytics Flutter.
- Uptime monitor gọi `/api/v1/health`.

---

## 7. Environment Variables

```bash
PORT=3000
NODE_ENV=production
REDIS_URL=redis://localhost:6379
FIREBASE_PROJECT_ID=
FIREBASE_CLIENT_EMAIL=
FIREBASE_PRIVATE_KEY=
YTDLP_PATH=/usr/local/bin/yt-dlp
FFMPEG_PATH=/usr/bin/ffmpeg
APP_CURRENT_VERSION=1.0.0
```

Không commit `.env`, cookie, token, Firebase private key hoặc signing key.
