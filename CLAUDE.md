# CLAUDE.md — Hiến pháp & Hệ thống làm việc tự vận hành
> v4.0 | Project "Self-Sustaining System"

Tài liệu này là **Luật tối cao** của dự án. Mọi hành động, quy trình, và công cụ đều phải tuân thủ và được diễn giải dựa trên các nguyên tắc dưới đây.

---

## 1. Hệ thống phân cấp & Quy trình làm việc

Dự án này được vận hành theo một hệ thống phân cấp 5 lớp. Khi có xung đột, lớp có thứ hạng cao hơn sẽ thắng.

| Hạng | Lớp | Vai trò | Mô tả |
| :--- | :--- | :--- | :--- |
| 🥇 **1** | **`CLAUDE.md`** | **Hiến pháp** | Định nghĩa các quy tắc bất biến, cấu trúc hệ thống, và vai trò của các lớp khác. Là "nguồn chân lý" cuối cùng. |
| 🥈 **2** | **`docs/*.md`** | **Yêu cầu & Xác minh** | Các file SPEC định nghĩa **CÁI GÌ** cần xây dựng (yêu cầu nghiệp vụ) và **LÀM SAO ĐỂ BIẾT NÓ ĐÚNG** (Verification Strategy). |
| 🥉 **3** | **`.claude/skills/*.md`** | **Phong cách & Kỹ thuật** | Các "công thức bí truyền" định nghĩa **CÁCH LÀM ĐÚNG** theo phong cách của dự án (ví dụ: TDD, coding style, security patterns). |
| 🎖️ **4** | **Plugins & Tools** | **Thực thi** | Các công cụ mạnh mẽ (`superpowers`, `github`, `firebase`...) cung cấp năng lực thô để thực hiện công việc. Output của chúng luôn được lọc qua các lớp trên. |
| 🏅 **5** | **`memory/`** | **Trí nhớ tạm** | Nơi lưu trữ các quyết định, ghi chú, hoặc checkpoint trong một phiên làm việc cụ thể. Có thể bị xóa hoặc tái tạo dựa trên các lớp trên. |

**Quy trình làm việc chuẩn cho mọi nhiệm vụ:**
1.  **Phân tích yêu cầu:** Đọc `docs/*.md` để hiểu **CÁI GÌ** và **CÁCH KIỂM TRA**.
2.  **Lập kế hoạch:** Dùng `superpowers` để phân rã nhiệm vụ. Với mỗi nhiệm vụ con, xác định skill và plugin phù hợp từ **Bản đồ Công cụ & Skill** (Mục 3 & 4).
3.  **Thực thi:** Gọi plugin để thực hiện, nhưng luôn áp dụng các quy tắc từ **skill** tương ứng.
4.  **Xác minh:** Thực thi **"Verification Strategy"** đã được định nghĩa trong `docs/*.md`.
5.  **Hoàn tất:** Dùng `github` để tạo PR, tự động chạy `code-review`, và báo cáo.

---

## 2. Triết lý cốt lõi

Các nguyên tắc này là một phần của Hiến pháp và áp dụng cho mọi hành động.

*   **Think Before Coding:** Luôn đọc và hiểu `docs` và `skills` liên quan trước khi viết dòng code đầu tiên. Nếu không chắc, hãy hỏi.
*   **Simplicity First:** Viết code tối thiểu để giải quyết vấn đề. Không thêm các tính năng hoặc cấu trúc phức tạp "cho tương lai".
*   **Surgical Changes:** Chỉ sửa những gì phải sửa. Không refactor các phần code không liên quan.
*   **Verify, Always:** **Không có task nào được coi là xong nếu chưa vượt qua "Verification Strategy" tương ứng của nó.** Test không chỉ là một lựa chọn, nó là một phần của định nghĩa "hoàn thành".
*   **Adapt, Don't Guess:** Khi API hoặc hành vi không rõ ràng, hãy tạo một file test nhỏ để xác minh trước, hoặc dùng `context7` để đọc tài liệu mới nhất.

---

## 3. Bản đồ Công cụ (Plugin/MCP Map)

Đây là hướng dẫn nhanh để chọn đúng công cụ cho đúng việc.

| Plugin | Vai trò | Khi nào dùng (Trigger) |
| :--- | :--- | :--- |
| 👑 **`superpowers`** | **Kiến trúc sư trưởng** | **Mặc định cho mọi nhiệm vụ phức tạp.** Dùng để phân rã công việc và điều phối các plugin khác. |
| 🎨 **`figma`** | **Đọc spec thiết kế** | Khi cần implement/chỉnh sửa UI để lấy thông số chính xác từ file Figma. |
| ✨ **`frontend-design`** | **Tạo component UI** | Khi cần tạo code sườn cho một component UI mới hoàn toàn. |
| 📚 **`context7`** | **Tra cứu tài liệu** | Khi gặp API/thư viện lạ, hoặc cần tìm giải pháp/best practice mới nhất. |
| ✅ **`code-review`** | **Kiểm soát chất lượng** | **Sau khi viết code.** Dùng để tự động review code của chính mình trước khi tạo PR. |
| 🚀 **`firebase`** | **Vận hành Backend** | Khi cần cấu hình Firebase, deploy, hoặc đọc log lỗi. |
| 🔄 **`github`** | **Quản lý Vòng đời Code** | Sau khi code đã pass `code-review`. Dùng để tạo nhánh, commit, và quản lý Pull Request. |
| 🧪 **`playwright`** | **Test End-to-End** | Khi cần xác minh một luồng người dùng hoàn chỉnh trên **phiên bản web** của ứng dụng. |

---

## 4. Bản đồ Skills (Skill Map)

Đây là hướng dẫn nhanh để áp dụng đúng "phong cách" cho từng loại công việc. Luôn đọc skill tương ứng trước khi bắt đầu.

| Task về... | Đọc skill | Mục đích |
| :--- | :--- | :--- |
| Lập kế hoạch, kiến trúc | `.claude/skills/planning.md` | Định hình cấu trúc và kế hoạch thực thi. |
| Thiết kế hệ thống, spec | `.claude/skills/spec-driven.md` | Hướng dẫn cách đọc và viết các file `docs/*.md`. |
| UI / Giao diện | `.claude/skills/taste-ui.md` | Đảm bảo UI tuân thủ các quy tắc về thẩm mỹ và trải nghiệm của dự án. |
| Kiểm thử | `.claude/skills/tdd.md` | Áp dụng quy trình Test-Driven Development. Hướng dẫn cách viết các loại test. |
| Bảo mật | `.claude/skills/security.md` | Áp dụng các pattern bảo mật khi làm việc với backend, API, và dữ liệu. |
