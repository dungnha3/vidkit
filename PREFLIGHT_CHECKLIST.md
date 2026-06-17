# ✅ PREFLIGHT CHECKLIST — Trước Khi Bắt Đầu Code
> v1.0 | Cập nhật: 2026-06-17  
> Mục tiêu: xác nhận dự án đáng làm tiếp trước khi viết nhiều code.

---

## 1. Quyết Định Sản Phẩm

- [ ] App được định vị là browser downloader, không phải "tải mọi video".
- [ ] Tên app tạm đã chọn.
- [ ] Icon direction đã chọn và không clone ảnh tham chiếu.
- [ ] Không dùng logo/tên YouTube, Facebook, TikTok, Instagram trong icon hoặc brand chính.
- [ ] Store wording tránh câu hứa rủi ro như "download all videos".

Gợi ý tên tạm để dev:

```text
StreamSave
ClipNest
VideoVault
MediaCatch
```

---

## 2. Domain Policy Gate

Danh sách block mặc định phải có trước khi code detection/download:

- [ ] `youtube.com`
- [ ] `youtu.be`
- [ ] `music.youtube.com`
- [ ] `netflix.com`
- [ ] `disneyplus.com`
- [ ] `primevideo.com`
- [ ] `spotify.com`
- [ ] Nội dung DRM/paywall/subscription gate

Pass khi:

- Domain blocked không hiện nút tải.
- Nếu user paste URL blocked, app hiển thị message ngắn: "Trang này không được hỗ trợ."

---

## 3. Link Test Bắt Buộc

Cần chuẩn bị link thật trước khi bắt đầu prototype.

| Loại link | Bắt buộc | Trạng thái |
|---|---:|---|
| Direct MP4 công khai | Có | [ ] |
| HLS `.m3u8` công khai | Có | [ ] |
| Video cần `referer` | Có | [ ] |
| Video cần cookie/session | Nên có | [ ] |
| TikTok link thật | Nên có | [ ] |
| Facebook link thật | Nên có | [ ] |
| Instagram link thật | Nên có | [ ] |
| Domain blocked để test | Có | [ ] |

Không có link test thì không build quá prototype UI.

---

## 4. Thiết Bị Và Môi Trường

- [ ] Có ít nhất một máy Android thật.
- [ ] Máy bật Developer Options và USB debugging.
- [ ] Test được cài APK debug.
- [ ] Biết Android version của máy test.
- [ ] Có Chrome/WebView cập nhật.
- [ ] Có mạng WiFi ổn định.
- [ ] Có dung lượng trống tối thiểu 2GB.

Khuyến nghị test tối thiểu:

- Android 10 hoặc 11.
- Android 13.
- Android 14 hoặc mới hơn.

---

## 5. Storage Decision

Chọn nơi lưu file cho MVP:

- [ ] App-specific external directory cho bản đầu.
- [ ] Chưa dùng `MANAGE_EXTERNAL_STORAGE`.
- [ ] MediaStore để phase sau nếu muốn video hiện trong thư viện máy.
- [ ] Storage Access Framework để phase sau nếu user muốn chọn thư mục.

Pass khi:

- Tải xong file mở được trong app.
- Xóa file trong app xóa đúng record SQLite.
- App không cần quyền storage rộng ở MVP.

---

## 6. Prototype 1 — Browser Detect Không Backend

Mục tiêu: chứng minh cơ chế giống app tham chiếu hoạt động.

- [ ] Mở được URL trong WebView.
- [ ] Inject detection JS không làm hỏng trang.
- [ ] Detect direct MP4.
- [ ] Detect HLS `.m3u8`.
- [ ] Detect qua XHR/fetch hoặc video tag.
- [ ] Media classifier bỏ qua ad/tracking URL cơ bản.
- [ ] FAB hiện khi có media hợp lệ.
- [ ] FAB không hiện trên domain blocked.
- [ ] Tải direct MP4 bằng client, không gọi backend.
- [ ] Tải replay với `referer` bằng client, không gọi backend.

Pass khi:

- Có ít nhất một direct MP4 tải thành công.
- Có ít nhất một replay referer tải thành công.
- Backend chưa cần tồn tại.

Fail thì:

- Không dựng backend ngay.
- Sửa WebView detection/capture trước.

---

## 7. Prototype 2 — Download Reliability

Chỉ làm sau Prototype 1 pass.

- [ ] Single stream download ghi file theo stream.
- [ ] Temp file + rename khi complete.
- [ ] Cancel không để file hỏng ở trạng thái completed.
- [ ] Resume bằng Range nếu server hỗ trợ.
- [ ] Progress update không giật UI.
- [ ] Notification progress hiện khi tải dài.
- [ ] App restart không corrupt SQLite.

Pass khi:

- Tải file 50MB+ ổn định.
- Tắt màn hình trong lúc tải không làm crash app.
- Nếu Android kill process, ghi lại để quyết định Kotlin foreground service.

---

## 8. Prototype 3 — Backend Fallback

Chỉ làm sau client-first pass.

- [ ] Fastify `/health`.
- [ ] `POST /api/v1/extract`.
- [ ] yt-dlp local pass với link thật.
- [ ] Redis/BullMQ queue chạy.
- [ ] Backend không log cookie/token/full URL.
- [ ] Domain blocked trả `DOMAIN_BLOCKED`.

Pass khi:

- Backend trả format list cho ít nhất một site cần fallback.
- Client chỉ gọi backend khi không có media URL hoặc cần refresh.

---

## 9. Stop Conditions

Dừng hoặc đổi hướng nếu:

- [ ] WebView không bắt được media URL với các test page cơ bản.
- [ ] Client replay không tải được case cần referer đơn giản.
- [ ] Android background download bị kill và chưa có thời gian làm foreground service.
- [ ] POC với site mục tiêu fail liên tục vì DRM/paywall/anti-bot.
- [ ] App cần quyền storage rộng mới dùng được.
- [ ] Cách mô tả app có nguy cơ policy rõ ràng.

Nếu gặp stop condition, đổi MVP thành:

```text
Generic browser downloader + local media player
Không cam kết Facebook/TikTok/Instagram
Không backend lớn
```

---

## 10. Ready To Code

Chỉ bắt đầu code MVP đầy đủ khi:

- [ ] Product direction rõ.
- [ ] Domain block list rõ.
- [ ] Có link test.
- [ ] Có thiết bị Android thật.
- [ ] Storage MVP đã chốt.
- [ ] Prototype 1 mục tiêu đã rõ.

Việc đầu tiên nên làm:

```text
Prototype 1: Browser WebView + detection JS + FAB + direct MP4 download
```
