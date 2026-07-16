# 🎨 UI SPEC — v3.0 | Premium Dark Downloader UI (Executable)
> Luôn tham chiếu `CLAUDE.md` và `.claude/skills/taste-ui.md` khi thực thi spec này.

---

## 1. Design Tokens & Foundations

> **Implementation Hint:** Các giá trị này nên được định nghĩa trong `ThemeData` của file `main.dart`. Nếu có `figma` plugin, dùng nó để xác thực lại các giá trị hex.

| Token | Hex | Dùng cho |
|---|---|---|
| `background` | `#0B0F19` | nền app |
| `surface` | `#151B2C` | app bar, sheet |
| `surfaceAlt` | `#1E293B` | item/card |
| `primary` | `#FF3B30` | CTA chính |
| `secondary` | `#06B6D4` | progress, selected state |
| `textPrimary` | `#F9FAFB` | title |
| `textSecondary` | `#9CA3AF` | subtitle |
| `divider` | `#293244` | separator |

---

## 2. Navigation

- **Cấu trúc:** `BottomNavigationBar` với 3 tab: Browser, Downloads, Files.
- **Component:** `NavigationBar` widget của Material 3.
- `PlayerScreen` không nằm trong tab, được điều hướng riêng.

---

## 3. Browser Screen

### 3.1. Layout & Components
- **URL Bar:** `TextField` với `InputDecoration` được style theo tokens.
- **Web View:** `InAppWebView`.
- **Detect FAB:** `FloatingActionButton.extended`. Hiển thị có điều kiện dựa trên `detectedMediaProvider`.

### 3.2. Quality Picker Bottom Sheet
- **Mô tả:** Mở khi nhấn FAB, hiển thị danh sách các media link có thể tải.
- **Layout:**
    ```text
    ┌──────────────────────────────┐
    │            ───               │ (Drag Handle)
    │ Title video...               │ (Max 2 dòng)
    │ example.com                  │ (Domain)
    │ ┌──────────────────────────┐ │
    │ │ 720p  MP4     45 MB   ↓  │ │ (List các media items)
    │ └──────────────────────────┘ │
    └──────────────────────────────┘
    ```
- **Quy tắc:**
    - `shape`: `RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20)))`.
    - `constraints`: `maxHeight` bằng 70% chiều cao màn hình.
    - **Implementation Hint:** Dùng `showModalBottomSheet`, bên trong là `Column` chứa các `ListTile` hoặc `InkWell` được custom.

---

## 4. Downloads Screen

### 4.1. Layout & Components
- **Cấu trúc:** `Scaffold` với `AppBar` và `ListView.builder`.
- **Tabs (tương lai):** Có thể dùng `TabBar` và `TabBarView` để chia Active/History.
- **Download Card:** `Card` hoặc `Material` widget với `surfaceAlt` color. Bên trong là `Row` chứa `Thumbnail`, `Column` (Title, Subtitle), và `ProgressBar`.

### 4.2. Trạng thái
- **Implementation Hint:** Dùng Riverpod `watch` để lắng nghe `downloadsListProvider`. UI sẽ tự cập nhật khi trạng thái task thay đổi (`running`, `completed`, `failed`).
- **Progress Bar:** `LinearProgressIndicator` với value được tính từ `task.progress`.

---

## 5. Files Screen & Player Screen

### 5.1. Files Screen
- **Layout:** `GridView.builder` với `gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2)`.
- **File Item:** `Card` chứa `Stack` (Thumbnail và Duration badge), bên dưới là `Column` (Filename, Metadata).
- **Menu:** Dùng `PopupMenuButton` cho các action (Play, Share, Delete).

### 5.2. Player Screen
- **Implementation Hint:** Dùng `media_kit` package. Bọc `Video` widget trong một `Scaffold` nền đen và bật chế độ full-screen.
- **Controls:** `media_kit` cung cấp bộ điều khiển mặc định. Có thể custom nếu cần.

---

## 6. Verification Strategy chung cho UI

Mỗi khi một màn hình hoặc component được implement hoặc sửa đổi, các bước sau phải được thực hiện:

1.  **Static Analysis:** Chạy `flutter analyze` và đảm bảo không có lỗi.
2.  **Widget Test:** Viết hoặc cập nhật widget test trong thư mục `test/` để xác minh các trạng thái UI khác nhau (e.g., loading, empty, has data).
3.  **E2E Test (Web):** Dùng `playwright` plugin để chạy phiên bản web của app, tương tác với luồng vừa thay đổi, và **chụp ảnh màn hình**. So sánh ảnh chụp với spec này.
4.  **Code Review:** Dùng `code-review` plugin để tự động phân tích code trước khi tạo PR.
5.  **Manual Check (nếu cần):** Với các tính năng phức tạp về giao diện hoặc animation, yêu cầu người dùng kiểm tra lại trên thiết bị thật.
