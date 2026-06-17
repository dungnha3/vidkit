# 🚀 MVP SPEC — All Video Downloader & Player
> v2.0 | Cập nhật: 2026-06-17  
> File này là nguồn sự thật chính. Nếu tài liệu khác mâu thuẫn, làm theo file này.
> Trước khi code, phải pass checklist trong [PREFLIGHT_CHECKLIST.md](./PREFLIGHT_CHECKLIST.md).

---

## 1. Mục Tiêu MVP

Xây một app Android có thể:

- Mở website bằng WebView.
- Phát hiện media khi người dùng browse.
- Tải media mà người dùng có quyền truy cập từ một số site phổ biến và site thông thường.
- Xem lại file đã tải bằng player nội bộ.
- Quản lý lịch sử tải.

MVP không đặt mục tiêu "tải mọi video trên internet". Câu đó rủi ro kỹ thuật, rủi ro policy và dễ làm dự án vỡ phạm vi.

---

## 2. Nguyên Tắc Sống Còn

1. POC extraction trước, UI lớn sau.
2. YouTube và nội dung DRM phải block ngay từ đầu.
3. Không clone icon/logo/tên app trong ảnh tham chiếu. Chỉ lấy cảm hứng: app tải video, màu nổi, biểu tượng riêng.
4. Không dùng Puppeteer trong MVP.
5. Không request quyền storage rộng nếu có giải pháp scoped/app-specific.
6. Không log cookie/token/full URL.
7. Không build ads/IAP trước khi core download ổn định.
8. Client-first: WebView detect được media URL thì tải trực tiếp trên client; backend chỉ là fallback.
9. Download engine đi theo thứ tự: single stream → resume → replay → HLS → multi-chunk.

---

## 3. Phạm Vi Build

### Cần Build Trong MVP

Flutter app:

- Browser screen với `flutter_inappwebview`.
- URL bar, back, forward, reload.
- Video detection:
  - L1: URL pattern `.mp4`, `.m3u8`, `.webm`, `.mp3`.
  - L2: header sniff `content-type`.
  - L3: JavaScript hook XHR/fetch/video tag.
- Request capture với header whitelist.
- Floating download button khi phát hiện media.
- Quality picker bottom sheet.
- Dio single stream download engine chạy trong Isolate.
- Resume download bằng Range header khi server hỗ trợ.
- Request replay download bằng header/cookie lấy từ WebView.
- HLS downloader cơ bản:
  - parse `.m3u8`
  - tải segment
  - AES-128 nếu có key rõ ràng và hợp lệ
  - ghi tuần tự ra file local
- SQLite:
  - downloads
  - browser_history
- Downloads screen.
- Files screen.
- media_kit player.
- Download progress notification.
- Foreground download behavior: MVP bắt đầu bằng Flutter notification/Isolate, nhưng phải có đường nâng cấp Kotlin foreground service nếu Android kill process.
- Firebase:
  - App Check
  - Crashlytics
  - Remote Config kill switches
  - Analytics event tối thiểu

Backend:

- Fastify TypeScript strict.
- `POST /api/v1/extract`.
- `GET /api/v1/result/:jobId`.
- `GET /api/v1/health`.
- `GET /app/version`.
- BullMQ + Redis.
- yt-dlp worker timeout 30 giây, retry 2 lần.
- HTML parse fallback bằng cheerio.
- Domain rules và blacklist.
- Rate limit.
- Firebase App Check verify.
- Dockerfile có yt-dlp và ffmpeg.

Backend không được là dependency bắt buộc cho mọi download. Với media URL đã detect được và replay được trên client, app không gọi backend.

### Không Build Trong MVP

- Puppeteer.
- Proxy rotation.
- Browser fingerprint spoofing nâng cao.
- Site-specific extractor viết tay cho từng site.
- AdMob.
- In-app purchase/Pro.
- Private folder/PIN lock.
- Incognito mode.
- Onboarding nhiều slide.
- Self-hosted APK update trong bản CHPlay.
- Subtitle, PiP, speed control.
- A/B testing, funnel analytics nâng cao.
- Go API Gateway.

---

## 4. POC Bắt Buộc

Không viết Flutter trước khi pass POC.

### POC 1 — yt-dlp local

Test với link thật do developer cung cấp:

```bash
yt-dlp --dump-json "<tiktok_url>"
yt-dlp --cookies-from-browser chrome --dump-json "<instagram_url>"
yt-dlp --dump-json "<facebook_url>"
```

Pass khi:

- Output có ít nhất một format tải được.
- URL tải thử bằng browser/curl được.
- Thời gian extract dưới 30 giây cho phần lớn case.

### POC 2 — Request Replay

Test với media request lấy từ Chrome DevTools hoặc WebView:

```bash
curl "<media_url>" \
  -H "Referer: <source_page>" \
  -H "User-Agent: <same_user_agent>" \
  -H "Cookie: <cookie_if_needed>" \
  --output test.mp4
```

Pass khi:

- File tải về play được.
- Thiếu header/cookie thì fail 401/403, thêm đúng header thì pass.
- Có thể xác định whitelist header cần replay.

### POC 3 — Client-First Browser Detection

Tạo một màn WebView thử nghiệm:

- Mở trang có direct MP4.
- Mở trang có HLS `.m3u8`.
- Mở trang video cần `referer`.
- Bắt được media URL/header trong WebView.
- Hiện nút tải mà không cần backend.

Pass khi:

- FAB hiện đúng lúc có video.
- Client tải được ít nhất direct MP4 và replay referer case.
- Backend không bị gọi trong direct/replay pass case.

Nếu POC fail với Facebook/TikTok/Instagram, MVP phải đổi thành "generic downloader + local player" trước.

---

## 5. Database MVP

Chỉ dùng 2 bảng ở version 1.

```sql
CREATE TABLE downloads (
  id TEXT PRIMARY KEY,
  source_url TEXT NOT NULL,
  media_url TEXT NOT NULL,
  title TEXT,
  file_path TEXT,
  file_size INTEGER,
  downloaded INTEGER DEFAULT 0,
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

CREATE TABLE browser_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  url TEXT NOT NULL,
  title TEXT,
  visited_at TEXT NOT NULL
);
```

Không có `cookies_store` trong MVP. Cookie dùng runtime, không persist nếu chưa có review bảo mật riêng.

---

## 6. Screens MVP

Bottom navigation gồm 3 tab:

1. Browser — WebView + URL bar + detect FAB.
2. Downloads — queue active + history.
3. Files — file đã tải, tap để mở player.

Route phụ:

- `/files/player/:id` — full player.

Không có Splash custom, Onboarding, Settings, About trong MVP trừ khi cần tối thiểu cho permission/privacy.

---

## 7. Definition Of Done

Browser:

- Mở được website bất kỳ.
- URL bar hoạt động.
- Back/forward/reload hoạt động.
- FAB chỉ hiện khi có media hợp lệ.

Detection:

- Detect direct MP4.
- Detect HLS `.m3u8`.
- Detect media qua content-type.
- Detect XHR/fetch/video tag.
- Bỏ qua domain blocked.

Download:

- Tải MP4 direct.
- Tải MP4 với replay header.
- Tải HLS không encrypt.
- Tải HLS AES-128 đơn giản.
- Pause/resume không làm hỏng file.
- Không crash khi tải 3 file đồng thời.
- Multi-chunk không bắt buộc cho bản MVP đầu; nếu bật thì phải qua Remote Config và test riêng.

Backend:

- Extract TikTok/Facebook/Instagram pass theo POC link thật hoặc fail có lỗi rõ ràng.
- Backend chỉ được gọi khi client detection không đủ hoặc cần refresh URL.
- App Check chặn request không hợp lệ.
- Rate limit hoạt động.
- Không log cookie/token.

Player:

- Play file MP4 local.
- Play file HLS output local nếu format hỗ trợ.
- Double tap tua ±10s.
- Controls auto-hide.

Policy/stability:

- Block YouTube/DRM.
- Không dùng logo/icon giống app khác.
- Storage permission tối thiểu.
- Test Android 10, 13, 14+.

---

## 8. Timeline Thực Tế

- POC: 2-3 ngày.
- Backend MVP: 1-2 tuần.
- Flutter shell + navigation + DB: 1 tuần.
- Browser + detection: 1-2 tuần.
- Download engine + HLS: 2-3 tuần.
- Player + files/downloads UI: 1 tuần.
- Test thiết bị thật + policy cleanup: 2 tuần.

Tổng: 8-12 tuần cho bản test nội bộ đáng tin.
