# 🧠 CORE SYSTEM SPEC — Detection & Extraction Core
> v2.0 | Cập nhật: 2026-06-17  
> File này mô tả lõi lấy media. MVP chỉ dùng phần được `MVP_SPEC.md` cho phép.

---

## 1. System Flow

```text
User mở website trong WebView
        ↓
Detection Layer trên client
        ↓
DetectedMedia
        ↓
Decision Router
        ↓
Direct Download | Request Replay | HLS Pipeline | Backend Extractor
        ↓
Download Queue
        ↓
Local File + SQLite History
```

Nguyên tắc: client ưu tiên dùng media URL đã detect được. Backend chỉ dùng khi direct detection không đủ hoặc cần yt-dlp.

Kiến trúc ưu tiên:

```text
Client direct/replay download = primary path
Backend extractor = fallback path
```

Lý do: WebView đang có session, cookie, referer và user-agent thật. Nếu client tải được, không gửi cookie hoặc media URL nhạy cảm lên server.

---

## 2. Policy Gate

Trước mọi extraction/download, chạy domain/content gate:

- Block domain trong blacklist.
- Block DRM/paywall/subscription content.
- Block YouTube và các dịch vụ streaming có điều khoản hạn chế rõ ràng.
- Không bypass login/paywall. Cookie chỉ dùng khi user đang đăng nhập và chủ động tải nội dung họ truy cập được.
- Không download nội dung live nếu chưa có feature ghi live riêng.

MVP blacklist mặc định:

```text
youtube.com
youtu.be
music.youtube.com
netflix.com
disneyplus.com
primevideo.com
spotify.com
```

---

## 3. Detection Layer

### L1 — URL Pattern

Detect khi request URL chứa extension media:

```text
.mp4 .m3u8 .webm .mov .m4v .ts .mp3 .m4a .aac
```

False positive guard:

- Bỏ qua URL chứa ad/tracking pattern.
- Với `.ts`, chỉ nhận nếu nằm trong HLS flow hoặc content-type phù hợp.

### L2 — Header Sniff

Detect bằng response `content-type`:

```text
video/*
audio/*
application/vnd.apple.mpegurl
application/x-mpegurl
```

`application/octet-stream` chỉ nhận nếu URL hoặc content-disposition gợi ý media.

### L3 — JavaScript Hook

Inject sau khi page load:

- Hook `fetch`.
- Hook `XMLHttpRequest`.
- Scan `<video>` và `<source>`.
- MutationObserver để bắt video tag render sau.

JS hook phải:

- Bọc `try/catch`.
- Không phá flow gốc của site.
- Không đọc body response lớn.
- Không gửi dữ liệu ngoài URL/header cần thiết.

### L4 — Request Capture

Khi detect media, build `CapturedRequest`:

```dart
class CapturedRequest {
  final String url;
  final String pageUrl;
  final String method;
  final Map<String, String> headers;
  final String? cookies;
  final String? referer;
  final String? origin;
  final String contentType;
  final bool isHLS;
  final bool needsReplay;
}
```

Whitelist header replay:

```text
authorization
cookie
referer
origin
user-agent
x-csrf-token
x-xsrf-token
x-auth-token
```

Không replay:

```text
host
content-length
connection
accept-encoding nếu gây lỗi stream
sec-fetch-* nếu không cần
```

---

## 4. Media Classifier

Trước khi hiện FAB, media phải qua classifier để tránh bắt nhầm quảng cáo, tracking hoặc preview quá nhỏ.

Signals:

- URL/content-type là media hợp lệ.
- Không nằm trong ad/tracking pattern.
- Không phải favicon/avatar/preview animation.
- Nếu biết size, bỏ qua file quá nhỏ dưới 512KB trừ audio.
- Nếu biết duration, ưu tiên video dài hơn 3 giây.
- Với HLS, playlist phải parse được ít nhất một segment.

Ad/tracking patterns tối thiểu:

```text
doubleclick.net
googlesyndication
googletagmanager
/ads/
/ad/
/vast/
imasdk
analytics
pixel
tracking
```

FAB chỉ hiện với media score đủ cao. Nếu nhiều media cùng lúc, ưu tiên media đang phát hoặc media có size/duration lớn nhất.

---

## 5. Decision Router

```text
Blocked domain?        → DOMAIN_BLOCKED
Direct MP4/WebM?       → Dio direct/replay download
HLS playlist?          → HLS pipeline
Needs cookie/header?   → Request replay
Unknown page URL?      → Backend extract fallback
All failed?            → NO_MEDIA_FOUND
```

Router phải ghi analytics tối thiểu:

- domain đã hash hoặc chỉ domain, không full URL.
- detection layer.
- success/fail.
- error code.

---

## 6. Request Replay

Mục tiêu: tải đúng request media với header user đã có trong WebView session.

Rules:

- Chỉ copy whitelist header.
- Không persist cookie trong SQLite ở MVP.
- Không log replayHeaders.
- Nếu 401/403:
  - thử refresh media URL một lần.
  - nếu vẫn fail, báo lỗi rõ ràng.
- Không retry vô hạn.

Replay dùng cho:

- CDN yêu cầu referer.
- CDN yêu cầu cookie/session.
- Signed URL còn hạn.

Không dùng để:

- bypass DRM.
- bypass paywall.
- tải nội dung từ domain blocked.

---

## 7. HLS Pipeline MVP

Hỗ trợ:

- Master playlist → chọn variant.
- Media playlist.
- Segment `.ts`.
- AES-128 với key URI tải được hợp lệ.
- Sequential write.

Không hỗ trợ trong MVP:

- DRM Widevine/FairPlay/PlayReady.
- Live recording.
- Key rotation phức tạp.
- Subtitle/audio track nhiều ngôn ngữ.
- Multi-variant audio/video merge phức tạp.

Flow:

```text
Fetch playlist
  ↓
Parse variant/segments
  ↓
Fetch key nếu AES-128
  ↓
Download segment theo thứ tự
  ↓
Decrypt nếu cần
  ↓
Write temp output
  ↓
Rename final file
```

---

## 8. Backend Extractor

Strategies MVP:

1. `direct_url` — nếu URL gửi lên đã là media.
2. `html_parse` — cheerio parse video/source/meta og:video.
3. `ytdlp` — yt-dlp cho site phổ biến.
4. `ytdlp_with_cookies` — yt-dlp với cookie file tạm.
5. `blocked` — trả `DOMAIN_BLOCKED`.

Không dùng Puppeteer trong MVP.

Backend chỉ được gọi khi:

- Client chỉ có page URL, chưa có media URL.
- Client detect được media URL nhưng tải fail do signature/token expire.
- Cần yt-dlp để resolve format list.
- Cần HTML parse server-side cho generic page.

yt-dlp rules:

- Gọi bằng `execFile`, không command string.
- Timeout 30 giây.
- `maxBuffer` có giới hạn.
- Cookie nếu có phải ghi file tạm, xóa sau job.
- Normalize formats trước khi trả client.
- Giới hạn concurrent worker cứng.
- Không chạy shell string.
- Không nhận domain blocked.

---

## 9. Error Taxonomy

| Code | Retryable | Khi nào dùng |
|---|---:|---|
| `BAD_REQUEST` | false | URL/input sai |
| `DOMAIN_BLOCKED` | false | domain bị policy gate |
| `APP_CHECK_FAILED` | false | app token sai |
| `RATE_LIMITED` | true | quá giới hạn |
| `NO_MEDIA_FOUND` | false | không tìm thấy media |
| `YTDLP_TIMEOUT` | true | yt-dlp timeout |
| `YTDLP_FAILED` | true | yt-dlp lỗi |
| `NETWORK_ERROR` | true | lỗi mạng |
| `PARSE_FAILED` | false | parse fail |
| `DOWNLOAD_403` | false | replay/header không đủ |
| `STORAGE_LOW` | false | thiếu dung lượng |
| `INTERNAL_SERVER_ERROR` | true | lỗi backend |

---

## 10. Observability

Backend log:

```json
{
  "event": "extract_result",
  "domain": "example.com",
  "strategy": "ytdlp",
  "success": true,
  "latencyMs": 2400,
  "formatCount": 3,
  "errorCode": null
}
```

Không log:

- full URL có query token.
- cookie.
- authorization.
- raw response body.

Client analytics MVP:

- `video_detected`
- `extract_backend_called`
- `extract_backend_result`
- `download_start`
- `download_complete`
- `download_failed`

---

## 11. POC Evidence

Mỗi domain mục tiêu phải có file ghi nhận:

```text
domain:
sample_url_type:
needs_cookie:
strategy:
extract_time:
formats_found:
download_test:
known_failure:
```

Không có POC evidence thì không được quảng bá domain đó là supported.
