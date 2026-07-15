# 🎨 UI SPEC — Premium Dark Downloader UI
> v2.1 | Cập nhật: 2026-07-15  
> Design tokens, layout, components. Áp dụng taste-ui skill (`.claude/skills/taste-ui.md`) cho UI methodology & anti-patterns.

---

## 1. Hướng Thiết Kế

Ảnh tham chiếu là icon app tải video màu đỏ. Không sao chép trực tiếp. Direction nên là:

- Brand riêng.
- Tối, hiện đại, dễ đọc.
- Tập trung vào thao tác: browse → detect → chọn chất lượng → tải → xem lại.
- Không dùng biểu tượng/tên/logo của YouTube, Facebook, TikTok, Instagram trong icon hoặc UI chính.

Tone: utility premium, không marketing rườm rà.

---

## 2. Design Tokens

### Colors

| Token | Hex | Dùng cho |
|---|---|---|
| `background` | `#0B0F19` | nền app |
| `surface` | `#151B2C` | app bar, sheet |
| `surfaceAlt` | `#1E293B` | item/card |
| `primary` | `#FF3B30` | CTA chính, lấy cảm hứng đỏ từ icon nhưng không clone |
| `secondary` | `#06B6D4` | progress, selected state |
| `success` | `#22C55E` | completed |
| `warning` | `#F59E0B` | retry/storage warning |
| `danger` | `#EF4444` | delete/error |
| `textPrimary` | `#F9FAFB` | title |
| `textSecondary` | `#9CA3AF` | subtitle |
| `divider` | `#293244` | separator |

Không để toàn bộ app thành một màu đỏ. Đỏ chỉ là CTA/brand accent.

### Typography

- Font ưu tiên: Inter.
- Heading: 18-22sp.
- Body: 14-16sp.
- Metadata: 12-13sp.
- Button: 14-15sp medium.

Không scale font theo viewport width. Text phải có ellipsis hoặc wrap rõ ràng.

### Shape & Spacing

- App container/card radius: 8-12dp.
- Bottom sheet top radius: 20dp.
- Icon button touch target: tối thiểu 44dp.
- Page padding: 16dp.
- Card gap: 10-12dp.

---

## 3. Navigation

Bottom navigation gồm 3 tab:

1. Browser
2. Downloads
3. Files

Player là màn hình full-screen mở từ Files hoặc Downloads, không nằm trong bottom tab.

---

## 4. Browser Screen

Layout:

```text
┌────────────────────────────────────┐
│ ←  →  ↻  [ URL / search bar     ] ⋮ │
├────────────────────────────────────┤
│                                    │
│             InAppWebView           │
│                                    │
│                       [⬇ Tải] ②    │
└────────────────────────────────────┘
```

Components:

- Top bar cao 56dp, nền `surface`.
- Back/Forward/Reload là icon button.
- URL bar nền `background`, radius 24dp.
- HTTPS có lock icon nhỏ.
- Menu chỉ chứa MVP actions: copy URL, clear history nếu đã build.

Detect FAB:

- Chỉ hiện khi có media hợp lệ.
- Label mặc định: `Tải`.
- Nếu nhiều media: badge count.
- Animation: slide up + fade, 180-240ms.
- Không rung liên tục; chỉ pulse nhẹ một lần khi detect mới.

Empty/browser state:

- Không làm landing page.
- Nếu chưa nhập URL, hiển thị URL bar focus và recent history đơn giản.

---

## 5. Quality Picker Bottom Sheet

Mở khi bấm FAB.

Layout:

```text
┌──────────────────────────────┐
│            ───               │
│ Title video...               │
│ example.com                  │
│ ┌──────────────────────────┐ │
│ │ 720p  MP4     45 MB   ↓  │ │
│ │ 360p  MP4     18 MB   ↓  │ │
│ │ HLS   M3U8    --      ↓  │ │
│ └──────────────────────────┘ │
└──────────────────────────────┘
```

Rules:

- Bottom sheet tối đa 70% chiều cao.
- Title tối đa 2 dòng.
- Mỗi format là một row/card nhỏ.
- Nút tải dùng icon download, không cần chữ dài nếu chật.
- Nếu format cần replay/cookie, hiển thị chip nhỏ `session`.
- Nếu URL sắp expire, hiển thị trạng thái `refreshing`.

---

## 6. Downloads Screen

Tabs nội bộ:

- Active
- History

Download card:

- Thumbnail 16:9 bên trái.
- Title 2 dòng.
- Quality/ext + size.
- Progress bar `secondary`.
- Speed + downloaded/total.
- Actions:
  - pause/resume icon
  - cancel/delete icon
  - retry icon nếu failed

States:

- `pending`: icon clock.
- `running`: progress + speed.
- `paused`: pause label.
- `failed`: error text ngắn + retry.
- `completed`: check + open.

---

## 7. Files Screen

Grid 2 cột trên mobile portrait.

File item:

- Thumbnail 16:9.
- Duration badge nếu có.
- File name 2 dòng.
- Size + date.
- Overflow menu:
  - Play
  - Share
  - Rename nếu đã implement an toàn
  - Delete

Delete phải có confirm dialog. Không dùng swipe-to-delete trong MVP nếu dễ gây mất file ngoài ý muốn.

---

## 8. Player Screen

Full-screen dark.

Controls:

- Tap để hiện/ẩn overlay.
- Auto-hide sau 3 giây.
- Back button top-left.
- Title top, ellipsis.
- Bottom:
  - play/pause
  - current/duration
  - seek bar
  - fullscreen/orientation nếu cần

Gestures MVP:

- Double tap left/right seek ±10s.
- Vertical volume/brightness chỉ bật nếu test ổn định trên thiết bị thật.

Không nhồi quá nhiều nút trong MVP.

---

## 9. Icon Direction

Không clone ảnh tham chiếu.

Gợi ý icon riêng:

- Nền squircle đỏ/coral hoặc nền tối.
- Biểu tượng download + play/video strip tự vẽ.
- Tránh chữ `V` lớn giống ảnh.
- Tránh dùng biểu tượng thương hiệu nền tảng khác.

Deliverable icon sau này:

- 512x512 Play Store.
- Adaptive icon foreground/background.
- Monochrome icon Android 13+.

---

## 10. Accessibility & Polish

- Contrast tối thiểu đủ đọc trên dark mode.
- Tất cả icon-only button có tooltip/semantic label.
- Tap target tối thiểu 44dp.
- Trạng thái lỗi nói rõ user có thể làm gì.
- Không dùng text quá dài trong button.
- Không để progress/card resize nhảy layout khi speed thay đổi.
