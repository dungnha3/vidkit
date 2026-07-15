# 🔌 API CONTRACT — Flutter Client ↔ Backend Extractor
> v2.1 | Cập nhật: 2026-07-15  
> File này đóng băng JSON contract cho MVP. Mọi thay đổi phải sửa đồng thời client, backend và test.

---

## 1. Nguyên Tắc Chung

- Base path: `/api/v1`.
- Transport: HTTPS only.
- Auth: Firebase App Check token trong header `X-Firebase-AppCheck`.
- Content-Type: `application/json; charset=utf-8`.
- Timeout client:
  - extract request: 15 giây.
  - polling result: 5 giây mỗi lần.
  - tổng thời gian chờ một job: tối đa 45 giây trong MVP.
- Backend không log full URL, cookie, token, authorization.
- Backend không trả về dữ liệu DRM/paywall.
- Domain bị block phải trả lỗi có cấu trúc, không cố extract.
- Client-first: client không gọi API này nếu WebView đã detect được media URL và có thể direct/replay download.

---

## 2. Shared Types

### `ExtractFormat`

```json
{
  "quality": "720p",
  "ext": "mp4",
  "url": "https://cdn.example.com/video.mp4",
  "size": 12582912,
  "isHLS": false,
  "replayHeaders": {
    "referer": "https://example.com/",
    "user-agent": "Mozilla/5.0 ..."
  },
  "signatureExpiry": "2026-06-17T12:00:00Z"
}
```

Rules:

- `url` là URL tải trực tiếp hoặc HLS playlist.
- `replayHeaders` chỉ được chứa header nằm trong whitelist:
  - `authorization`
  - `cookie`
  - `referer`
  - `origin`
  - `user-agent`
  - `x-csrf-token`
  - `x-xsrf-token`
  - `x-auth-token`
- `cookie` chỉ được dùng trong runtime download. Không lưu vào analytics/log.
- `signatureExpiry` optional. Nếu còn dưới 2 phút, client phải gọi extract lại.

### `ExtractPayload`

```json
{
  "title": "Video title",
  "thumbnail": "https://example.com/thumb.jpg",
  "duration": 45,
  "strategy": "ytdlp",
  "formats": []
}
```

`strategy` hợp lệ trong MVP:

- `direct_url`
- `html_parse`
- `ytdlp`
- `ytdlp_with_cookies`
- `blocked`

### `ErrorResponse`

```json
{
  "status": "failed",
  "code": "YTDLP_TIMEOUT",
  "retryable": true,
  "message": "Extractor quá thời gian. Vui lòng thử lại."
}
```

Error codes MVP:

| Code | Retryable | Ý nghĩa |
|---|---:|---|
| `BAD_REQUEST` | false | URL/body không hợp lệ |
| `DOMAIN_BLOCKED` | false | Domain bị chặn vì policy/DRM |
| `APP_CHECK_FAILED` | false | Firebase App Check không hợp lệ |
| `RATE_LIMITED` | true | Quá giới hạn request |
| `NO_MEDIA_FOUND` | false | Không tìm thấy media |
| `YTDLP_TIMEOUT` | true | yt-dlp quá thời gian |
| `YTDLP_FAILED` | true | yt-dlp lỗi có thể thử lại |
| `NETWORK_ERROR` | true | Lỗi mạng tới site đích |
| `PARSE_FAILED` | false | Parse HTML/JSON thất bại |
| `INTERNAL_SERVER_ERROR` | true | Lỗi backend chưa phân loại |

---

## 3. `POST /api/v1/extract`

Bắt đầu trích xuất media từ URL người dùng đang mở.

### Headers

```http
Content-Type: application/json; charset=utf-8
X-Firebase-AppCheck: <token>
```

### Request Body

```json
{
  "url": "https://www.tiktok.com/@user/video/7300000000000000000",
  "cookies": "sessionid=abc123; csrftoken=xyz",
  "referer": "https://www.tiktok.com/",
  "userAgent": "Mozilla/5.0 ..."
}
```

Fields:

- `url` bắt buộc, phải là `http` hoặc `https`.
- `cookies` optional, chỉ gửi khi người dùng đang ở session WebView liên quan. Dung lượng tối đa 4KB — nếu lớn hơn thì không gửi.
- `referer` optional.
- `userAgent` optional, dùng để replay chính xác hơn.

### Response `200 OK`

Dùng khi cache hit hoặc extraction hoàn tất nhanh.

```json
{
  "jobId": null,
  "title": "Video title",
  "thumbnail": "https://example.com/thumb.jpg",
  "duration": 45,
  "strategy": "ytdlp",
  "formats": [
    {
      "quality": "720p",
      "ext": "mp4",
      "url": "https://cdn.example.com/video.mp4",
      "size": 12582912,
      "isHLS": false,
      "replayHeaders": {
        "referer": "https://example.com/",
        "user-agent": "Mozilla/5.0 ..."
      },
      "signatureExpiry": "2026-06-17T12:00:00Z"
    }
  ]
}
```

### Response `202 Accepted`

Dùng khi backend đưa job vào queue.

```json
{
  "jobId": "job_9a8b7c6d5e4f"
}
```

### Error

```json
{
  "status": "failed",
  "code": "DOMAIN_BLOCKED",
  "retryable": false,
  "message": "Trang này không được hỗ trợ."
}
```

---

## 4. `GET /api/v1/result/:jobId`

Lấy kết quả job từ BullMQ.

### Response Đang Chờ

```json
{
  "status": "waiting"
}
```

Hoặc:

```json
{
  "status": "active"
}
```

### Response Hoàn Tất

```json
{
  "status": "completed",
  "title": "Video title",
  "thumbnail": "https://example.com/thumb.jpg",
  "duration": 180,
  "strategy": "ytdlp",
  "formats": []
}
```

### Response Thất Bại

```json
{
  "status": "failed",
  "code": "NO_MEDIA_FOUND",
  "retryable": false,
  "message": "Không tìm thấy video có thể tải trên trang này."
}
```

---

## 5. `GET /api/v1/health`

Dùng cho uptime monitor và kiểm tra deploy.

```json
{
  "status": "ok",
  "version": "1.0.0",
  "queue": {
    "waiting": 0,
    "active": 1,
    "completed": 120,
    "failed": 4
  },
  "dependencies": {
    "redis": "ok",
    "ytdlp": "ok"
  }
}
```

---

## 6. `GET /app/version`

MVP chỉ dùng để check compatibility. Không dùng self-update APK trong CHPlay build.

```json
{
  "version": "1.0.0",
  "minSupportedVersion": "1.0.0",
  "force": false,
  "message": null
}
```

Nếu build ngoài CHPlay sau này mới thêm `apk_url`.

---

## 7. Polling Contract

Client fallback flow:

1. Thử client direct/replay download nếu có media URL.
2. Chỉ gọi `POST /extract` khi chưa có media URL hoặc cần refresh signed URL.
3. Nếu `200`, hiển thị quality picker.
4. Nếu `202`, poll `/result/:jobId` mỗi 1.5 giây.
5. Dừng polling sau 45 giây hoặc khi app vào background quá lâu.
6. Nếu lỗi retryable, cho user nút "Thử lại".

Backend phải expire job result sau 1 giờ.
