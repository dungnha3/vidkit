# ⚙️ APP EXECUTION SPEC — Runtime, Storage, Player, Release
> v2.0 | Cập nhật: 2026-06-17  
> File này mô tả cách app chạy. Phạm vi vẫn bị giới hạn bởi `MVP_SPEC.md`.

---

## 1. App Architecture

```text
UI Layer
  BrowserScreen
  DownloadsScreen
  FilesScreen
  PlayerScreen

State Layer
  Riverpod Notifier/AsyncNotifier

Data Layer
  SQLite DAO
  Extractor API client
  Download repository

Service Layer
  Detection service
  Download isolate service
  Android foreground service bridge
  HLS service
  Replay service
  Storage service
  Notification service
```

Không đặt business logic lớn trong widget.

---

## 2. Navigation

Routes MVP:

```text
/browser
/downloads
/files
/files/player/:id
```

Bottom nav:

- Browser
- Downloads
- Files

Không có onboarding/settings/about trong MVP trừ khi cần cho privacy/permission tối thiểu.

---

## 3. Browser Runtime

Browser phải:

- Load URL người dùng nhập.
- Lưu history cơ bản.
- Inject detection JS sau load.
- Reset detected media khi chuyển page.
- Không tự động tải gì nếu user chưa bấm.
- Không hiện download cho blocked domain.

WebView data:

- Cookie/session thuộc WebView.
- Chỉ lấy cookie cho URL liên quan khi user bấm tải.
- Không persist cookie ở MVP.

---

## 4. Download Queue

States:

```text
pending → running → completed
               ↘ failed
running → paused → running
running → cancelled
```

Rules:

- Tối đa 3 download đồng thời.
- Bản đầu chỉ dùng single stream.
- Resume bật nếu server support Range.
- Replay bật khi media cần referer/cookie/user-agent.
- Multi-chunk mặc định tắt, chỉ bật bằng Remote Config sau khi test.
- Mọi download có cancel token.
- Khi app restart, task `running` chuyển về `paused` hoặc `failed_recoverable`.
- File temp phải được cleanup.
- Download dài phải có foreground notification. Nếu Flutter Isolate bị kill ở background, chuyển engine dài sang Kotlin foreground service.

Progress:

- Update UI không quá dày: 300-500ms/lần.
- Tính speed bằng rolling window 5 giây.
- DB update progress theo batch để tránh ghi quá nhiều.

---

## 5. Storage

Ưu tiên storage an toàn cho CHPlay:

1. App-specific external files directory.
2. MediaStore nếu muốn video hiện trong gallery.
3. Storage Access Framework nếu user chọn thư mục.

Tránh `MANAGE_EXTERNAL_STORAGE` trong MVP.

Folder đề xuất:

```text
<app-specific>/Videos/
<app-specific>/Audio/
<app-specific>/Temp/
<app-specific>/Thumbnails/
```

Rules:

- Check free space trước khi tải.
- Cần buffer tối thiểu 200MB.
- Nếu free space dưới 500MB, cảnh báo user và cleanup temp/cache.
- Temp file quá 24h được xóa khi app start.
- Delete file phải xóa record SQLite tương ứng.

---

## 6. Notifications

MVP notification:

- Hiển thị download running.
- Progress percent.
- Complete.
- Failed.

Android foreground service:

- Chỉ dùng khi download đang chạy.
- Dừng foreground service khi queue rỗng.
- Nội dung notification không chứa URL nhạy cảm.
- Nút pause/cancel trên notification là phase sau; MVP chỉ cần progress ổn định.

Native bridge escalation:

- Nếu test Android 13/14 cho thấy download bị kill khi app background, tạo Kotlin `DownloadForegroundService`.
- Flutter gửi job qua MethodChannel.
- Service phát progress về Flutter bằng EventChannel hoặc cập nhật DB/notification trực tiếp.
- Không làm native service trước khi Dart Isolate POC fail; giữ MVP nhỏ.

---

## 7. Player

Player dùng media_kit.

MVP features:

- Play/pause.
- Seek.
- Current time/duration.
- Auto-hide controls sau 3 giây.
- Double tap left/right seek ±10s.
- Back button.

Optional sau khi test:

- Brightness gesture.
- Volume gesture.
- Orientation lock.

Không build trong MVP:

- Subtitle.
- PiP.
- Speed control.
- Playlist auto-next.

---

## 8. Firebase Runtime

MVP bật:

- App Check.
- Crashlytics.
- Remote Config.
- Analytics basic.

Remote Config keys:

```json
{
  "extractor_enabled": true,
  "hls_enabled": true,
  "replay_enabled": true,
  "max_concurrent_downloads": 3,
  "wifi_download_chunks": 2,
  "mobile_download_chunks": 1,
  "multi_chunk_enabled": false,
  "blocked_domains_extra": ""
}
```

Kill switch behavior:

- Nếu `extractor_enabled=false`, ẩn backend extract và hiển thị thông báo bảo trì.
- Nếu `hls_enabled=false`, không cho tải HLS mới.
- Nếu `replay_enabled=false`, chỉ cho tải direct public media.
- Nếu `multi_chunk_enabled=false`, download luôn single stream/resume.

---

## 9. Error UX

Mỗi lỗi phải có message user-facing ngắn:

| Error | Message |
|---|---|
| `DOMAIN_BLOCKED` | Trang này không được hỗ trợ. |
| `NO_MEDIA_FOUND` | Không tìm thấy video có thể tải. |
| `DOWNLOAD_403` | Phiên tải đã hết hạn. Hãy mở lại video rồi thử lại. |
| `STORAGE_LOW` | Thiết bị không đủ dung lượng trống. |
| `NETWORK_ERROR` | Kết nối mạng không ổn định. |
| `YTDLP_TIMEOUT` | Máy chủ phân tích quá thời gian. |

Không hiển thị stack trace cho user.

---

## 10. Testing Plan MVP

Thiết bị:

- Android 10.
- Android 13.
- Android 14 hoặc mới hơn.

Test cases:

- Browse website thường.
- Direct MP4.
- HLS `.m3u8`.
- Replay cần referer.
- Replay cần cookie.
- Pause/resume.
- Cancel.
- App restart khi đang tải.
- Storage low.
- Domain blocked.
- Player open local file.
- Kill switch.

Backend tests:

- schema validation.
- domain blocked.
- ytdlp success.
- ytdlp timeout.
- result polling.
- App Check fail.
- no sensitive logs.

---

## 11. Release Readiness

Trước khi submit CHPlay:

- Kiểm tra target API requirement mới nhất.
- Privacy Policy public URL.
- Data Safety khai báo đúng.
- Icon riêng, không clone.
- Store listing không hứa tải nội dung vi phạm quyền.
- Có demo video cho permission nếu Play Console yêu cầu.
- Không request permission ngoài core functionality.
- Không chứa self-update APK flow trong bản CHPlay.

---

## 12. Owner Split

AI/Codex làm tốt:

- Skeleton code.
- API contract implementation.
- UI theo spec.
- Download engine base.
- Unit/widget tests.
- Docs/checklist.

Developer cần làm:

- Cung cấp link POC thật.
- Test thiết bị thật.
- Đọc email/rejection từ Google Play.
- Quyết định brand/icon cuối.
- Kiểm tra quyền sử dụng nội dung và chính sách thị trường mục tiêu.
