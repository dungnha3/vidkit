# 🤖 AGENT SKILL — Quy Tắc Làm Việc Cho AI Agent
> v2.0 | Cập nhật: 2026-06-17  
> Mục tiêu: code đúng phạm vi, tiết kiệm token, giảm over-engineering, giảm rủi ro policy.

---

## 1. Thứ Tự Đọc Tài Liệu

AI Agent phải đọc theo thứ tự này:

1. `PREFLIGHT_CHECKLIST.md` — xác nhận đủ điều kiện bắt đầu.
2. `MVP_SPEC.md` — nguồn sự thật chính về phạm vi.
3. `TECH_STACK_SPEC.md` — chỉ đọc khi cần version, thư viện, cấu trúc.
4. `API_CONTRACT.md` — đọc trước khi sửa backend hoặc client API.
5. `TASK_SPEC.md` — đọc khi chọn việc tiếp theo.
6. `UI_SPEC.md` — đọc khi dựng màn hình.
7. `CORE_SYSTEM_SPEC.md` và `APP_EXECUTION_SPEC.md` — chỉ đọc phần liên quan, không dùng để mở rộng MVP.

`MVP_SPEC.md` luôn override `CORE_SYSTEM_SPEC.md` và `APP_EXECUTION_SPEC.md`.

---

## 2. Guardrail Phạm Vi MVP

Chỉ build tính năng có trong MVP:

- Browser WebView.
- Detection video cơ bản: URL pattern, header sniff, XHR/fetch hook.
- Request capture và replay với whitelist header.
- Client-first direct/replay download bằng media URL từ WebView.
- Backend extract bằng Fastify + yt-dlp + Redis/BullMQ chỉ khi client không đủ dữ liệu.
- Download MP4/HLS bằng Dio + Isolate, có đường nâng cấp Kotlin foreground service nếu background download không ổn.
- SQLite download history.
- Local player bằng media_kit.
- Download notification.
- Firebase App Check, Remote Config kill switch, Crashlytics cơ bản.

Không build trong MVP:

- Puppeteer, proxy rotation, fingerprint spoofing nặng.
- AdMob, Pro/IAP, rewarded ad.
- Private folder/PIN lock.
- Self-hosted APK update.
- Onboarding dài, settings phức tạp.
- Picture-in-picture, subtitle, speed control.
- Bất kỳ tính năng nào làm tăng rủi ro CHPlay mà chưa có POC.
- Bật multi-chunk mặc định từ đầu. Chỉ bật sau khi single stream/resume/replay/HLS đã pass.

---

## 3. Quy Tắc Policy Và Brand

App này có rủi ro policy cao, nên AI phải giữ các nguyên tắc sau:

- Không dùng icon/logo/tên dễ gây hiểu nhầm là app chính thức của nền tảng khác.
- Không quảng bá "download mọi nền tảng" hoặc "download YouTube".
- YouTube, Netflix, Disney+, Prime Video, Spotify và nội dung DRM phải bị block mặc định.
- Không bypass DRM, paywall, subscription gate, hoặc cơ chế bảo vệ nội dung.
- Chỉ lưu cookie/header khi cần cho hành động user đã chủ động yêu cầu, không log cookie/token.
- Quyền storage phải theo nguyên tắc tối thiểu: ưu tiên app-specific storage, MediaStore hoặc Storage Access Framework; tránh `MANAGE_EXTERNAL_STORAGE`.
- Mọi màn hình phải có ngôn ngữ trung lập: "Tải nội dung có quyền truy cập" thay vì "tải mọi video".

Tham khảo chính sách:

- Google Play Developer Policy Center: https://play.google/developer-content-policy/
- Google Play Intellectual Property: https://support.google.com/googleplay/android-developer/answer/9888072
- Google Play Impersonation: https://support.google.com/googleplay/android-developer/answer/9888374
- Google Play Permissions: https://support.google.com/googleplay/android-developer/answer/9888170
- YouTube Terms: https://www.youtube.com/static?template=terms

---

## 4. Quy Tắc Công Nghệ Bắt Buộc

Backend:

- Node.js LTS còn được hỗ trợ, ưu tiên Node.js 24 LTS trong năm 2026.
- TypeScript strict mode.
- ESM module.
- Fastify, không dùng Express.
- BullMQ v5 + ioredis.
- yt-dlp gọi bằng `execFile`, không shell string.
- Không log full URL, cookie, token, authorization.

Flutter:

- Flutter stable, ưu tiên nhánh ổn định hiện tại của máy dev.
- Riverpod cho business state.
- GoRouter cho navigation.
- flutter_inappwebview cho browser.
- Dio + Isolate là download engine chính.
- media_kit cho player.
- SQLite qua sqflite cho local metadata.
- Kotlin foreground service bridge chỉ thêm khi test chứng minh Dart Isolate bị Android kill khi background.

---

## 5. Cách Làm Việc Mỗi Task

Mỗi task phải đi qua vòng sau:

1. Chọn đúng checkbox trong `TASK_SPEC.md`.
2. Xác nhận task nằm trong `MVP_SPEC.md`.
3. Đọc đúng tài liệu liên quan, không đọc lan man.
4. Implement nhỏ, có test hoặc script kiểm tra.
5. Chạy verify.
6. Cập nhật checklist nếu task hoàn tất.
7. Báo cáo ngắn: đã làm gì, file nào đổi, còn rủi ro gì.

Nếu POC extraction fail với link thật, không được tiếp tục build UI lớn. Phải báo rõ lý do fail và đề xuất đổi strategy.

---

## 6. Definition Of Done Cho AI

Một thay đổi được xem là xong khi:

- Code build được.
- Không thêm thư viện ngoài `TECH_STACK_SPEC.md` nếu chưa được duyệt.
- Không làm rộng phạm vi MVP.
- Không hardcode backend URL, secret, cookie, token.
- Có xử lý timeout/error rõ ràng.
- UI không che khuất, không tràn chữ, không phụ thuộc vào icon/brand của nền tảng khác.
- Có ghi chú rủi ro nếu phần đó phụ thuộc site bên thứ ba.
