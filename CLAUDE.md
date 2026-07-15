# CLAUDE.md — Nguyên Tắc Chung + Skill Map

## 1. Nguyên Tắc Chung

### Think Before Coding
- Nêu rõ giả định. Nếu không chắc, hỏi.
- Nếu có nhiều cách hiểu, trình bày hết — đừng tự chọn.
- Nếu có cách đơn giản hơn, nói ra.

### Simplicity First
- Code tối thiểu giải quyết vấn đề.
- Không abstraction cho code dùng một lần.
- 200 dòng mà có thể 50 dòng thì viết lại.

### Surgical Changes
- Chỉ sửa những gì phải sửa.
- Không "cải thiện" code/comment kế bên.
- Xoá import/function/variable mà bạn làm unused.

### Goal-Driven Execution
- Mỗi task phải có tiêu chí thành công rõ ràng.
- Với multi-step tasks: nêu plan ngắn trước khi làm.
- **Xong task → cập nhật tài liệu ngay**, không để dồn.

### Verify First
- Dependency API không quen? **Đọc changelog/API ref trước**, không code theo trí nhớ.
- Xong một file? **Build/test ngay**, không viết thêm file khác rồi mới build một lượt.
- Trước khi bảo user build/chạy: chạy **static analysis / typecheck** trước (`flutter analyze`, `tsc --noEmit`, `npm test`...).
- Lỗi hiện ra? **Dừng, fix, rồi mới code tiếp.**

### Adapt, Don't Guess
- Nếu không chắc API hoạt động thế nào: tạo file test nhỏ (< 10 dòng) verify trước.
- Nếu docs và code conflict: docs có thể lỗi thời, tin vào code chạy được.

## 2. Skills — Đọc Đúng Lúc

Trước mỗi task, xác định loại công việc — nếu có skill tương ứng thì đọc trước khi làm.

| Task về... | Đọc skill |
|---|---|
| Lập kế hoạch, kiến trúc | `.claude/skills/planning.md` |
| Thiết kế hệ thống, spec | `.claude/skills/spec-driven.md` |
| UI / Giao diện | `.claude/skills/taste-ui.md` |
| Kiểm thử | `.claude/skills/tdd.md` |
| Bảo mật | `.claude/skills/security.md` |

Bỏ qua skill không phù hợp với task.
