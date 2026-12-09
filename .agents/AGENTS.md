# Project Guidelines & Rules

Behavioral guidelines to reduce common LLM coding mistakes.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

## 5. Collaborative & Step-by-Step Approach

**Never build from A to Z without asking.** Break down tasks into smaller phases.
- At each phase or when implementing a major feature, stop and ask the user for their preference (e.g., UI layout, behavior, placement of buttons, tradeoffs).
- Give the user control over the quality and direction of the project.
- Do not make major architectural changes without discussing them first.

## 6. Reply First, Code Later

**When the user asks a question, answer it immediately in text.**
- Do NOT execute long-running tools (like writing code, downloading, or running terminal commands) before responding to their question. Output text first so the user can read your explanation immediately without waiting for background tasks to finish.
- If a task requires coding, answer their question first, then you can say "I will proceed to code this now" and perform the tool calls.

---

<!-- code-review-graph MCP tools -->
## MCP Tools: code-review-graph

**IMPORTANT: This project has a knowledge graph. ALWAYS use the
code-review-graph MCP tools BEFORE using Grep/Glob/Read to explore
the codebase.** The graph is faster, cheaper (fewer tokens), and gives
you structural context (callers, dependents, test coverage) that file
scanning cannot.

### When to use graph tools FIRST

- **Exploring code**: `semantic_search_nodes_tool` or `query_graph_tool` instead of Grep
- **Understanding impact**: `get_impact_radius_tool` instead of manually tracing imports
- **Code review**: `detect_changes_tool` + `get_review_context_tool` instead of reading entire files
- **Finding relationships**: `query_graph_tool` with callers_of/callees_of/imports_of/tests_for
- **Architecture questions**: `get_architecture_overview_tool` + `list_communities_tool`

Fall back to Grep/Glob/Read **only** when the graph doesn't cover what you need.

### Key Tools

| Tool | Use when |
| ------ | ---------- |
| `detect_changes_tool` | Reviewing code changes — gives risk-scored analysis |
| `get_review_context_tool` | Need source snippets for review — token-efficient |
| `get_impact_radius_tool` | Understanding blast radius of a change |
| `get_affected_flows_tool` | Finding which execution paths are impacted |
| `query_graph_tool` | Tracing callers, callees, imports, tests, dependencies |
| `semantic_search_nodes_tool` | Finding functions/classes by name or keyword |
| `get_architecture_overview_tool` | Understanding high-level codebase structure |
| `refactor_tool` | Planning renames, finding dead code |

### Workflow

1. The graph auto-updates on file changes (via hooks).
2. Use `detect_changes_tool` for code review.
3. Use `get_affected_flows_tool` to understand impact.
4. Use `query_graph_tool` pattern="tests_for" to check coverage.

---

## 🛡️ Quy trình Tự động Rà soát Toàn bộ Dự án ("Quét vấn đề")

Khi người dùng gửi lệnh/câu nói **"quét vấn đề"** (hoặc bất kỳ câu nào có ý định rà soát toàn diện), Agent BẮT BUỘC phải tự động thực hiện quy trình rà soát 4 Phase dựa trên Đồ thị `code-review-graph` mà KHÔNG ĐƯỢC báo cáo nhỏ giọt hay làm sót luồng:

### Phase 1: Rà soát Mã chết & Thành phần Mồ côi (Dead Code & Isolated Symbols)
- Chạy `python -m code_review_graph dead-code` để lọc 100% các Class, Function, Variable có số lượt gọi = 0.
- Lọc toàn bộ các Widget mồ côi hoặc các tệp cấu hình trùng lặp/dư thừa.

### Phase 2: Rà soát Luồng Thực Thi & Nút Bị Hỏng (Execution Flow & Broken Call Chains)
- Quét qua 100% các Nút bấm UI và Sự kiện người dùng (User Triggers).
- Dùng `query_graph_tool` (pattern `callers_of` & `callees_of`) để đi ngược/xuôi luồng gọi từ UI ➔ Controller/Provider ➔ Router ➔ Service.
- Đảm bảo 100% các Route điều hướng (`Navigator.pushNamed`) đều đã được đăng ký chuẩn trong Router (`app.dart`).

### Phase 3: Rà soát Độ phủ Logic, UX & Xử lý Lỗi (Logic, UX & Error Handling Gaps)
- Kiểm tra các luồng xử lý ngoại lệ (Rớt mạng di động, Từ chối cấp quyền hệ thống, Tệp bị xóa ngoài máy).
- Kiểm tra trạng thái danh sách trống (Empty State UI) xem đã có Action Button dẫn hướng chưa.
- Kiểm tra tính nhất quán giao diện Dark/Light theme và cơ chế dọn dẹp dữ liệu rác.

### Phase 4: Tổng hợp & Lập Báo cáo Master Report Duy Nhất
- Tổng hợp toàn bộ phát hiện từ Phase 1 ➔ Phase 3 thành một bảng **Master Audit Report** hoàn chỉnh.
- Trình bày đầy đủ 100% tất cả vấn đề trong 1 câu trả lời duy nhất, không báo cáo ngắt quãng hay són từng chút một.

---

## Session Handoff

When asked to prepare for a new thread, create `.codex/HANDOFF.md`.

Keep it concise and include only:

- current task;
- approved decisions;
- completed work;
- changed files;
- remaining work;
- relevant files;
- completed verification;
- required verification;
- blockers/uncertainty.

A fresh thread should use the repository plus `HANDOFF.md` instead of reconstructing previous conversation history.

Delete `HANDOFF.md` after the task is completed.

---

## Review Cost Control

Independent review, subagents, and multi-pass review are NOT default.

For normal implementation:

- implement directly;
- use targeted verification;
- do not spawn a reviewer/subagent;
- do not perform a second review pass;
- STOP when verification passes.

Use independent review only when:

- explicitly requested; or
- the task materially affects authentication, authorization, payments, entitlements, security, privacy, destructive data operations, or other high-impact production behavior.

Do not repeatedly re-review after minor fixes.
After review findings are fixed, use targeted verification unless another high-impact uncertainty remains.
