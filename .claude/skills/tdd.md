# 🧪 TDD Skill — Test-Driven Development
> v2.0 | Project "Self-Sustaining System"

Tài liệu này định nghĩa quy trình Test-Driven Development (TDD) cho dự án. Luôn đọc và tuân thủ skill này trước khi viết bất kỳ bài test hoặc code logic nào.

---

## 1. Triết lý

**Viết test thất bại trước, sau đó mới viết code để làm cho nó pass.**

Mục tiêu không phải là "100% code coverage", mà là "100% sự tự tin" vào các luồng nghiệp vụ quan trọng. Test là một phần không thể thiếu của "code", không phải là một bước làm sau.

---

## 2. Khi nào cần viết Test?

- **Luôn luôn** cho business logic mới (e.g., logic trong Notifier, service, hàm tính toán).
- **Luôn luôn** khi sửa một bug (viết test tái hiện bug trước, sau đó sửa để test pass).
- **Hầu như luôn luôn** cho các component UI mới hoặc được sửa đổi.
- **Cân nhắc** cho các phần code đơn giản, chỉ mang tính kết nối hoặc cấu hình.

---

## 3. Hierarchy of Tests (Kim tự tháp kiểm thử)

Ưu tiên viết các test ở bậc cao hơn (nhanh, rẻ) trước.

1.  **Unit Tests (Nhanh & Rẻ):**
    *   **Mục tiêu:** Test một hàm hoặc một lớp riêng lẻ, không có dependency.
    *   **Ví dụ:** Test logic của `DetectedMediaNotifier`, hàm `isBlockedDomain`.
    *   **Công cụ:** `vitest` cho backend, `test` package của Dart cho Flutter.

2.  **Widget Tests (Flutter):**
    *   **Mục tiêu:** Test một widget riêng lẻ, xác nhận UI hiển thị đúng và phản hồi lại tương tác.
    *   **Ví dụ:** Test `QualityPickerSheet` có hiện đúng danh sách media không.
    *   **Công cụ:** `flutter_test` package.
    *   **Lưu ý quan trọng:** Tránh widget test các màn hình chứa plugin native phức tạp (ví dụ: `InAppWebView`, `google_maps_flutter`). Thay vào đó, hãy dùng `integration_test` cho các màn hình này để đảm bảo môi trường test đầy đủ.

3.  **Integration / E2E Tests (Chậm & Đắt):**
    *   **Mục tiêu:** Test một luồng người dùng hoàn chỉnh.
    *   **Chiến lược ưu tiên:**
        *   **`playwright` trên bản Web:** Ưu tiên hàng đầu cho các luồng UI không phụ thuộc native. Công cụ này cho phép "nhìn" và chụp ảnh màn hình, cung cấp bằng chứng xác thực mạnh mẽ nhất.
        *   **`integration_test` trên Native:** Dùng cho các luồng bắt buộc phải chạy trên thiết bị thật/ảo để kiểm tra code native (ví dụ: `DownloadForegroundService`, `MediaStore`).
    *   **Ví dụ:** Viết một kịch bản `playwright` để test luồng "browse -> detect -> click FAB -> see sheet".

---

## 4. Workflow (Red → Green → Refactor)

1.  **Red:** Viết một bài test (unit, widget, hoặc E2E) cho tính năng bạn sắp làm. Chạy test và thấy nó thất bại (màu đỏ).
2.  **Green:** Viết lượng code tối thiểu nhất có thể để bài test đó pass (màu xanh).
3.  **Refactor:** Dọn dẹp, tối ưu hóa code vừa viết mà không làm thay đổi hành vi (bộ test vẫn phải xanh).
4.  Lặp lại cho đến khi hoàn thành tính năng.
