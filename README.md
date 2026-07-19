# VideoDowload: Trình duyệt & Tải Video Thông Minh

Trải nghiệm trình duyệt riêng tư, tự động phát hiện video và tải xuống mượt mà. Khóa các video nhạy cảm của bạn trong một kho bảo mật với mã hóa cấp quân sự.

---

## ✨ Tại sao lại chọn VideoDowload?

Mệt mỏi với các ứng dụng tải video đầy quảng cáo và khó sử dụng? VideoDowload được thiết kế dành cho bạn - một trải nghiệm mượt mà, thông minh và an toàn.

### 🚀 Trợ lý Tải video Thông minh
- **Tự động phát hiện:** Chỉ cần lướt web hoặc xem video, nút download sẽ tự động xuất hiện khi có thể tải. Không cần sao chép hay dán link thủ công!
- **Phát hiện link trong Clipboard:** Vừa copy một link video? Mở app lên và chúng tôi sẽ hỏi bạn có muốn tải ngay không.
- **Tải hàng loạt (Batch Grabber):** Quét toàn bộ trang web và tải tất cả ảnh, video chỉ với một lần chạm (tính năng Pro).

### 🌐 Trình duyệt Riêng tư, Tốc độ cao
- **Trải nghiệm toàn màn hình:** Thanh công cụ sẽ tự động ẩn đi khi bạn cuộn, mang lại không gian tối đa cho nội dung của bạn.
- **Gợi ý tìm kiếm thông minh:** Gõ nhanh hơn với các gợi ý tìm kiếm trực tiếp từ Google.
- **Hành động nhanh:** Các nút .com, .net, /, Paste ngay trên bàn phím giúp bạn nhập URL nhanh hơn bao giờ hết.
- **AdBlocker tích hợp:** Chặn các quảng cáo và tracker phiền nhiễu (tính năng Pro).

### 🔒 Kho Bảo mật Tuyệt đối (Secure Vault)
- **Mã hóa cấp quân sự:** Khóa các video riêng tư của bạn bằng mã hóa AES-256. Mỗi thiết bị có một chìa khóa duy nhất, ngay cả chúng tôi cũng không thể xem được.
- **Bảo vệ bằng mã PIN & Vân tay:** Mở khóa kho bảo mật một cách an toàn và nhanh chóng.
- **Mã PIN Giả (Decoy PIN):** Tạo một mã PIN thứ hai để mở ra một kho rỗng, bảo vệ bạn trong những tình huống khó xử.

### 🎬 Trình phát Video Mạnh mẽ
- **Điều khiển bằng cử chỉ:** Vuốt để điều chỉnh âm lượng, độ sáng hoặc tua video một cách dễ dàng.
- **Phát trong nền & PiP:** Tiếp tục nghe âm thanh khi đã tắt màn hình hoặc sử dụng ứng dụng khác với chế độ Picture-in-Picture.
- **Hỗ trợ phụ đề:** Tự động tìm và hiển thị phụ đề cho video của bạn.

### ⭐ Các tính năng khác
- **Trích xuất âm thanh:** Chuyển đổi video đã tải thành file audio MP3/M4A.
- **Tải trong nền:** Quá trình tải không bị gián đoạn ngay cả khi bạn đóng app.
- **Không quảng cáo xâm lấn:** Chúng tôi tôn trọng trải nghiệm của bạn.

---

## 🛠️ Kiến trúc
- **Hybrid Architecture:** Kết hợp sức mạnh của Flutter cho giao diện và Kotlin cho các tác vụ nền (native download).
- **Backend:** Node.js (Fastify) với BullMQ và các mô-đun extractor để xử lý các trang web phức tạp.
- **State Management:** Riverpod.
- **Database:** SQLite cho lịch sử download.
- **Security:** Mã hóa AES-256 với chìa khóa trên mỗi thiết bị (Android Keystore), PIN được hash SHA-256.

---

## 🚀 Bắt đầu
1.  Đảm bảo bạn đã cài đặt Flutter SDK.
2.  Mở thư mục ideo_downloader_app/ trong VS Code hoặc Android Studio.
3.  Chạy lutter pub get.
4.  Điền các API key cần thiết vào file .env.
5.  Chạy trên thiết bị Android thật (API 24+).

---

*Lưu ý: VideoDowload không hỗ trợ tải video từ YouTube do chính sách của Google.*
