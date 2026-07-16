# 🎨 UI SPEC — v6.0 | VideoDowload UI

> Luôn tham chiếu `CLAUDE.md` và `.claude/skills/taste-ui.md` khi thực thi spec này.

---

## 1. Design Tokens & Foundations

| Token | Hex | Dùng cho |
|:---|:---:|:---|
| `background` | `#0B0F19` | Nền chính toàn app (AMOLED Deep Dark) |
| `surface` | `#151B2C` | App bars, Bottom Sheets, Dialogs |
| `surfaceAlt` | `#1E293B` | Items, Cards, Text fields |
| `primary` | `#FF3B30` | Nút CTA chính, Accent chính |
| `secondary` | `#06B6D4` | Progress bar, các chip và thông số active |
| `success` | `#22C55E` | Trạng thái tải hoàn tất, nút an toàn |
| `warning` | `#F59E0B` | Cảnh báo lưu trữ/tối ưu pin |
| `danger` | `#EF4444` | Nút xóa file, cảnh báo nguy hiểm |
| `textPrimary` | `#F9FAFB` | Tiêu đề chính, văn bản sáng màu |
| `textSecondary` | `#9CA3AF` | Chú thích, phụ, text mờ |
| `divider` | `#293244` | Đường viền ngăn cách các card/item |

### Shape & Geometry
- **Buttons (Pills/Medium):** `borderRadius: 8px` hoặc `20px` (full pill cho CTA lớn).
- **Cards/Containers:** `borderRadius: 12px` để đồng bộ góc bo.
- **Bottom Sheets:** `borderRadius: BorderRadius.vertical(top: Radius.circular(20))`
- **Banned:** Không dùng `backdrop-filter` kính mờ quá mức trên thiết bị di động để tránh gây giật/lag. Ưu tiên các khối màu phẳng/rắn (Solid) nhưng có viền mỏng (`1px` `#293244`) để tăng độ tương tương phản.

---

## 2. Navigation & App Shell

- `BottomNavigationBar` 3 tab cơ bản: **Browser** | **Downloads** | **Files**.
- Chuyển tab lập trình được qua Riverpod `tabIndexProvider`.

---

## 3. Browser Screen & Bookmarks/History

- **App Bar (Browser Toolbar):**
  - **Leading (Dọc trái):** Nút Lùi `←` (Mờ đi khi không `canGoBack`), nút Trang chủ (Home).
  - **Center:** Khung nhập URL bo góc 20dp nền `surfaceAlt`. Có icon khóa và nút Refresh (đổi thành xoay tròn khi loading).
  - **Trailing (Dọc phải):** Nút Tiến `→`, Badge hiển thị số tab `[1]` (viền trắng) và Nút ba chấm dọc menu.
- **Browser Menu Options (⋮):**
  - **Desktop site:** Checkbox bật chế độ giao diện máy tính.
  - **Clear Cache:** Xóa cache và cookies.
  - **Bookmarks / History UI:** Mở màn hình phụ liệt kê danh sách các trang web đã đánh dấu và lịch sử duyệt qua (dạng List có nút xóa).

### 3.1. Batch Grabber Bottom Sheet (Tải hàng loạt)
- Mở khi người dùng nhấn giữ FAB hoặc từ Menu Webview.
- **Layout:**
  - Tiêu đề: *"Batch Grabber - Select Media to Download"*
  - **Grid 3 cột:** Hiển thị thumbnail của tất cả ảnh và link video được phát hiện trên trang web hiện tại.
  - Mỗi item có một checkbox màu `secondary` ở góc trên cùng.
  - **Footer:** Nút **"Download Selected (X)"** lớn màu `primary` chạy dọc dưới chân sheet.

---

## 4. Quality Picker & Audio Extractor

- Bottom sheet dark mode (`surface` background).
- Format badges: **MP4** màu `secondary` (Cyan), **WEBM** màu `success` (Green), **M3U8** màu `warning` (Amber).
- **Option "Extract Audio" (M4A/MP3):** Hiển thị một tùy chọn bổ sung cuối danh sách: *"Extract Audio Only (M4A/MP3)"* để người dùng tải nhạc thay vì video.
- Input TextField cho phép **Rename** đổi tên tệp trực tiếp trước khi nhấn nút Tải xuống.

---

## 5. Downloads Screen

- Danh sách download tasks dạng ListView với các Card `surfaceAlt` bo góc 12dp.
- Progress bar (`LinearProgressIndicator` màu `secondary`) cho các tác vụ đang tải.
- Hiển thị tốc độ tải realtime (ví dụ: `5.63 MB/S`) và số byte ước tính.
- Nút **Globe** (quả địa cầu) mở lại trang nguồn và nhảy tab về Browser.

### 5.1. Battery Optimization Dialog (Tối ưu pin)
- Hiển thị khi người dùng tải tệp tin > 100MB lần đầu.
- **Layout:**
  - Icon cảnh báo màu `warning` lớn ở đỉnh.
  - Nội dung: *"Tắt tối ưu hóa pin để tải xuống không bị gián đoạn khi khóa màn hình."*
  - Nút: **"Go to Settings"** và **"Skip"**.

---

## 6. Files Screen & Secure Vault (Decoy PIN)

- Grid view 2 cột quản lý video đã tải.
- Menu 3 chấm trên mỗi card: Play, Rename, Delete, **Extract Audio** (tách nhạc offline bằng FFmpeg).
- Icon chiếc khóa màu đỏ góc phải trên AppBar mở màn hình **Secure Vault**.

### 6.1. Decoy Vault PIN Lock Screen
- Yêu cầu mã PIN bàn phím số (Numeric keyboard) phong cách tối giản.
- **Cơ chế mã khóa ngụy trang (Decoy):**
  - Nhập **PIN Thật** (ví dụ `1234`): Giải mã và hiển thị kho video bảo mật thực tế.
  - Nhập **PIN Giả** (ví dụ `9999`): Mở ra một giao diện ngụy trang hoàn toàn trống hoặc chứa video bài học ảo để ngụy trang đối phó.

---

## 7. Player Screen (Gestures, PiP & Subtitles)

- Trình phát màn hình ngang full-screen đen hoàn toàn.
- **Swipe Gesture Overlays (Cử chỉ vuốt màn hình):**
  - *Vuốt bên trái màn hình:* Hiện thanh trượt Độ sáng dọc (Brightness HUD).
  - *Vuốt bên phải màn hình:* Hiện thanh trượt Âm lượng dọc (Volume HUD).
  - *Vuốt ngang màn hình:* Hiện văn bản tua nhanh/chậm (ví dụ `+00:15` / `-00:10`).
- **PiP Button:** Icon nằm trong thanh điều khiển phát của Player để đưa video vào cửa sổ nhỏ ngoài màn hình.
- **Subtitle Selector Button:** Cho phép chọn file phụ đề `.srt` / `.vtt` đã tải về để hiển thị đè lên video.

---

## 8. Micro-animations & Polish
- **FAB Pulse:** FAB Tải xuống tự động phồng to/thu nhỏ nhẹ nhàng khi phát hiện link mới (kích thích tương tác).
- **Scale Button Transitions:** Các nút CTA chính co nhỏ lại một chút (`scale: 0.95`) khi nhấn giữ trước khi thực hiện hành động.
- **Skeletal Loaders:** Sử dụng thanh xương (Shimmer loading) thay cho xoay tròn tải thông thường tại danh sách Progress và Files khi đang quét.
- **Checkmark Scale:** Tick xanh hoàn tất tải phình to theo hiệu ứng nảy (spring) khi tệp vừa hoàn thành.
