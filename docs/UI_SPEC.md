# 🎨 UI SPEC — v5.0 | VideoDowload UI

> Luôn tham chiếu `CLAUDE.md` và `.claude/skills/taste-ui.md` khi thực thi spec này.

---

## 1. Design Tokens

| Token | Hex | Dùng cho |
|:---|:---:|:---|
| `background` | `#0B0F19` | Nền chính toàn app |
| `surface` | `#151B2C` | App bars, Bottom Sheets |
| `surfaceAlt` | `#1E293B` | Items, Cards |
| `primary` | `#FF3B30` | CTA, nút tải, trạng thái |
| `secondary` | `#06B6D4` | Format badge MP4 |
| `textPrimary` | `#F9FAFB` | Tiêu đề chính |
| `textSecondary` | `#9CA3AF` | Chú thích, phụ |
| `divider` | `#293244` | Đường chia cắt |

### Shape
- Buttons: `borderRadius: 8px`
- Cards: `borderRadius: 12px`
- Bottom Sheets: `borderRadius: 20px` (top)

---

## 2. Navigation

`BottomNavigationBar` 3 tab: **Browser** | **Downloads** | **Files**

---

## 7. Premium Subscription & Ads Layout UI

### 7.1. Màn hình Nâng cấp Premium (Pro Upgrade Screen)
- Mở khi người dùng nhấn nút "PRO" hoặc "Go Premium" (màu gradient vàng/cam neon nổi bật) ở góc trên màn hình chính hoặc Cài đặt.
- **Layout:**
  - **Header:** Nút Back ở góc trái. Icon Vương miện vàng lớn tỏa sáng lung linh ở tâm, tiêu đề "Unlock All Premium Features" (Chữ cỡ 22sp, bold, màu `textPrimary`).
  - **Features Checklist:** Grid/Danh sách các dòng mô tả kèm tích xanh:
    - *No ads (Loại bỏ 100% quảng cáo).*
    - *High-speed download (Tải siêu tốc đa luồng).*
    - *HD/4K quality unlocked (Mở khóa tải 1080p, 2K, 4K).*
    - *Multi-tab browser & Private secure vault.*
  - **Pricing Options:** 3 thẻ gói cước xếp dọc hoặc ngang:
    - *Tháng:* 49.000đ / tháng (dùng thử 3 ngày).
    - *Năm:* 249.000đ / năm (Tiết kiệm 50%).
    - *Trọn đời (Lifetime):* 499.000đ (Mua một lần dùng mãi mãi).
  - **Action Button:** Nút **"UPGRADE NOW"** lớn (màu Gradient vàng/cam neon rực rỡ, full-pill, không wrap text).
  - **Footer:** Link nhỏ: "Restore Purchase", "Terms of Service", "Privacy Policy".

### 7.2. Vị trí quảng cáo trong Layout (Free Version)
- **Banner Ads:** Một dải trống cao 50dp ở dưới cùng của **Tab Browser** và **Tab Files** (để dành chỗ cho AdMob Banner view). Phải có khoảng đệm trống (`Padding`) để tránh việc nút bấm hoặc danh sách bị che mất bởi quảng cáo.
- **Interstitial Ads (Xen kẽ):** Không có UI tĩnh. Hiển thị dưới dạng Full-screen ad của hệ thống. Kích hoạt khi:
  1. Người dùng nhấn nút "DOWNLOAD" (sau khi đổi tên) trước khi hiển thị dialog bắt đầu tải.
  2. Khi tệp video đã hoàn thành tải 100% và người dùng quay lại màn hình Progress/Files.
- **Rewarded Ad Prompt Dialog:** Khi người dùng Free chọn chất lượng video > 720p hoặc bấm biểu tượng Secure Vault:
  - Hiển thị hộp thoại: *"Premium Feature: Watch a short video to unlock this high-quality option/vault for 24 hours!"*
  - Hai nút bấm: **"Watch Ad to Unlock"** (có icon video play nhỏ) và **"Go Pro"** (mở màn hình Subscription).

---

## 8. Verification Strategy cho UI
1. **Lighthouse / Playwright Screenshots:** Chạy playwright chụp ảnh màn hình các trang để xác minh tỷ lệ tương phản và độ bo góc của các component.
2. **Widget Test:** Giả lập trạng thái trống (Empty state), đang load (Skeletal loading), lỗi (Error state) và đảm bảo UI hiển thị đúng thiết kế.
3. **Manual Check:** Xác thực mượt mà của các hiệu ứng Motion (Spring transitions) trên các dòng máy Android thật.

---

## 3. Browser Screen

- `InAppWebView` với URL bar
- `shouldInterceptRequest` phát hiện `.mp4`, `.webm`, `.m3u8`, `video/*`, `audio/*`
- FAB floating hiển thị số lượng media detected
- Thanh progress download dưới cùng khi đang tải
- **Fallback:** Sau 2 giây nếu không detect media → gọi `BackendApiService`

---

## 4. Quality Picker

- Bottom sheet dark mode
- Format badges màu sắc: **MP4** cyan, **WEBM** green, **M3U8** amber
- Tên file + icon download bên phải
- Tap → bắt đầu download

---

## 5. Downloads Screen

- Danh sách download tasks
- Progress bar cho running tasks
- Icon: `hourglass_empty` (pending), `check_circle` (completed)
- Trạng thái: "No downloads yet" khi rỗng

---

## 6. Files Screen

- Grid view 2 cột
- Thumbnail icon `play_circle_fill`
- Tên file + dung lượng
- Empty state: icon `video_library_outlined` + "No video files yet" + nút Refresh
- Nút bug_report (test Crashlytics)

---

## 7. Player Screen

- `media_kit` player fullscreen đen
- AppBar với title
- MaterialVideoControls mặc định
