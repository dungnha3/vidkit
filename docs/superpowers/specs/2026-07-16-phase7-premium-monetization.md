# Phase 7 — Premium & Monetization Design

> Ngày: 2026-07-16
> Dựa trên `TASK_SPEC.md` Phase 7 và phân tích 32 ảnh đối thủ "Ace Player"

---

## 1. Tổng quan

Phase 7 gồm 3 mảng lớn:
1. **Tính năng Premium** (multi-tab, adblock, vault, link sniffer, player nâng cao) — nâng UX
2. **Monetization** (AdMob, RevenueCat) — kiếm tiền
3. **Giới hạn Free vs Pro** — kết nối 1 và 2

---

## 2. Task 7.1 — Multi-tab & Desktop Site

### 2.1. Mô tả
Cho phép mở nhiều tab trình duyệt cùng lúc, chuyển đổi User-Agent giữa Mobile và Desktop.

### 2.2. Kiến trúc
```
tabsListProvider (Riverpod) — quản lý List<TabInstance>
  ├── TabInstance { id, title, url, controller, isDesktop }
  ├── addTab(url) → tạo InAppWebView mới
  ├── closeTab(id) → dispose controller
  └── switchTab(id) → đổi active WebView

BrowserScreen UI:
  ├── Tab bar: cuộn ngang, hiển thị title + close button
  ├── Desktop Site toggle: trong AppBar hoặc menu
  ├── "+ New Tab" trong menu
  └── Tab Manager: Grid các tab đang mở (giống Chrome tab switcher)
```

### 2.3. Files thay đổi
- **Mới:** `lib/providers/tabs_provider.dart`
- **Mới:** `lib/models/tab_instance.dart`
- **Mới:** `lib/widgets/tab_bar_widget.dart`
- **Mới:** `lib/widgets/tab_manager_screen.dart`
- **Sửa:** `lib/screens/browser_screen.dart` — thay single WebView bằng IndexedStack
- **Sửa:** `lib/widgets/bottom_nav.dart` — thêm badge số tab (nếu cần)

### 2.4. Verification
- Widget test: thêm tab → đóng tab → chuyển tab
- Unit test: addTab, closeTab, switchTab trên provider
- Desktop UA test: check header trong `shouldInterceptRequest`

---

## 3. Task 7.2 — AdBlocker

### 3.1. Mô tả
Chặn request đến domain quảng cáo trước khi WebView tải. Tăng tốc load trang 3-5 lần, bảo vệ người dùng khỏi popup độc hại.

### 3.2. Kiến trúc
```
AdBlockManager (Dart)
  ├── Danh sách domain từ EasyList (JSON, ~500 domain phổ biến)
  ├── isBlocked(url) → bool (so sánh hostname)
  ├── applyToSettings(InAppWebViewSettings) → set contentBlockers
  └── injectAntiAdCSS(controller) → ẩn element quảng cáo sau khi load

Gọi ở:
  ├── BrowserScreen.initState() → tải rules → apply
  └── Mỗi lần tạo tab mới (Task 7.1)
```

### 3.3. Rules format
File JSON nhẹ (~50KB), nhúng trong assets:
```json
[
  { "trigger": { "url-filter": ".*doubleclick.net.*" }, "action": { "type": "block" } },
  { "trigger": { "url-filter": ".*googleadservices.com.*" }, "action": { "type": "block" } }
]
```

Dùng `InAppWebViewSettings.contentBlockers` cho iOS hoặc override `shouldInterceptRequest` cho Android.

### 3.4. Files thay đổi
- **Mới:** `lib/services/adblock_manager.dart`
- **Mới:** `assets/adblock_rules.json`
- **Sửa:** `lib/screens/browser_screen.dart` — apply rules vào WebView settings
- **Sửa:** `pubspec.yaml` — thêm assets

### 3.5. Verification
- Unit test: test domain list, verify `doubleclick.net` bị block
- Widget test: giả lập request → check isBlocked
- Manual: vào trang có quảng cáo → verify không hiển thị

---

## 4. Task 7.3 — Smart Link Sniffer

### 4.1. Mô tả
Tự động phát hiện link video khi:
1. Người dùng copy link vào clipboard → mở app → popup
2. Người dùng share link từ MXH → mở app → auto-download dialog

### 4.2. Kiến trúc
```
ClipboardService:
  ── App launch → đọc clipboard
     └─ Nếu chứa URL hợp lệ (TikTok, Insta, etc.) → show BottomSheet "Download này?"
        └─ Người dùng OK → gọi BackendApiService.extract(url)

ShareReceiver:
  ── AndroidManifest.xml → intent-filter cho text/plain
     └─ Khi nhận share → redirect tới BrowserScreen hoặc auto download
```

### 4.3. Files thay đổi
- **Mới:** `lib/services/clipboard_service.dart`
- **Sửa:** `lib/main.dart` — init clipboard listener
- **Sửa:** `android/app/src/main/AndroidManifest.xml` — intent filter
- **Mới:** `lib/widgets/auto_download_dialog.dart` — popup xác nhận tải nhanh

### 4.4. Verification
- Unit test: mock clipboard → verify detect đúng URL
- Manual test: copy link TikTok → mở app

---

## 5. Task 7.4 — Secure Vault & Sync Gallery

### 5.1. Mô tả
Cho phép lưu video trong thư mục riêng tư, khoá bằng PIN/vân tay, tuỳ chọn đồng bộ ra Gallery.

### 5.2. Kiến trúc
```
VaultService:
  ├── Xác thực: PIN hoặc Biometric (local_auth)
  ├── Fake passcode: nhập mã sai → mở kho video giả
  ├── AES-256 encrypt/decrypt file video
  ├── Sync to Gallery ON → MediaStore public
  └── Sync to Gallery OFF → App-private + .nomedia file
```

### 5.3. Files thay đổi
- **Mới:** `lib/services/vault_service.dart` — xác thực + quản lý vault
- **Mới:** `lib/services/crypto_service.dart` — AES-256 encrypt/decrypt
- **Sửa:** `lib/screens/files_screen.dart` — thêm tab Vault + nút khoá
- **Sửa:** `lib/models/download_task.dart` — thêm `isPrivate` flag
- **Sửa:** `lib/services/download_dao.dart` — thêm cột `is_private`
- **Mới:** `lib/widgets/fake_vault_screen.dart` — kho giả khi nhập sai PIN

### 5.4. Verification
- Unit test: encrypt → decrypt → trùng file gốc
- Manual test: tắt Sync to Gallery → file không hiện trong Gallery
- Manual test: nhập sai PIN → mở kho giả

---

## 6. Task 7.5 — Player Nâng Cao (Supercharged Player)

### 6.1. Mô tả
Nâng cấp trình phát từ cơ bản lên cao cấp với cử chỉ, PiP, background audio, phụ đề.

### 6.2. Tính năng

| Tính năng | Mô tả | Độ khó |
|:---|:---|:---:|
| **Swipe Gestures** | Vuốt trái/phải → seek. Vuốt trái dọc → brightness. Vuốt phải dọc → volume | Trung bình |
| **Background Audio** | Tắt màn hình vẫn phát âm thanh | Khó |
| **Picture-in-Picture (PiP)** | Cửa sổ nổi khi tắt app | Khó |
| **Phụ đề (Subtitle)** | Tải .srt/.vtt + tự động trích xuất | Dễ |
| **Chất lượng đĩa (gesture)** | Hiển thị overlay khi vuốt (giống MX Player) | Trung bình |

### 6.3. Kiến trúc
```
PlayerScreen:
  ├── media_kit player (giữ nguyên)
  ├── GestureDetector bọc ngoài
  │   ├── onVerticalDrag → brightness (trái) / volume (phải)
  │   └── onHorizontalDrag → seek (tua)
  ├── Overlay: hiển thị icon brightness/volume/seek khi vuốt
  ├── PiP: MethodChannel gọi native Android PictureInPicture
  └── Subtitle: TextStack overlay trên Video
```

### 6.4. Files thay đổi
- **Sửa:** `lib/screens/player_screen.dart` — thêm gestures, PiP, subtitle, background
- **Mới:** `lib/widgets/gesture_overlay.dart` — overlay hiển thị khi vuốt
- **Mới:** `lib/services/subtitle_service.dart` — tải + parse .srt/.vtt
- **Sửa:** `lib/services/player_service.dart` — quản lý background audio

### 6.5. Verification
- Manual: vuốt trái/phải → tua
- Manual: vuốt dọc trái → brightness
- Manual: tắt màn hình → audio vẫn chạy
- Unit: parse file .srt → đúng danh sách subtitle

---

## 7. Task 7.6 — Batch Grabber & Extract Audio

### 7.1. Mô tả
Cho phép quét toàn bộ media trên trang và tải hàng loạt. Hỗ trợ tách audio từ video.

### 7.2. Kiến trúc
```
BatchGrabber:
  ├── "Quét trang" → JavaScript injection để lấy tất cả <video>, <audio>, <source>
  ├── Hiển thị danh sách: checkbox + tên + dung lượng + định dạng
  ├── "Tải tất cả" → queue từng cái
  └── "Extract Audio" → thêm option trong Quality Picker → dùng ffmpeg tách MP3

Chạy ở:
  ├── BrowserScreen: thêm nút "Grab" trong menu
  └── Sau khi grab → show BottomSheet với danh sách
```

### 7.3. Files thay đổi
- **Mới:** `lib/services/batch_grabber.dart` — quét + list
- **Mới:** `lib/widgets/batch_download_sheet.dart` — bottom sheet danh sách
- **Sửa:** `lib/screens/browser_screen.dart` — thêm nút Grab trong menu
- **Sửa:** `lib/screens/browser_screen.dart` — thêm option "Extract Audio" trong quality picker

### 7.4. Verification
- Widget test: mock danh sách → verify checkbox tất cả
- Manual: vào trang có nhiều video → Grab → chọn → tải

---

## 8. Task 7.8 — History & Bookmarks

### 8.1. Mô tả
Quản lý lịch sử duyệt web và bookmark trang yêu thích.

### 8.2. Kiến trúc
```
HistoryProvider (Riverpod):
  ├── Ghi lại mỗi lần load trang mới
  ├── Clear history + Clear cache + Clear cookies
  └── Bookmarks: thêm/xoá trang yêu thích

UI:
  ├── Trong menu Browser → History screen
  ├── Trong menu Browser → Bookmarks screen
  └── Settings → Clear history, cache, cookies
```

### 8.3. Files thay đổi
- **Mới:** `lib/providers/history_provider.dart`
- **Mới:** `lib/screens/history_screen.dart`
- **Mới:** `lib/screens/bookmarks_screen.dart`
- **Sửa:** `lib/screens/browser_screen.dart` — menu items
- **Sửa:** `lib/main.dart` — thêm routes

### 8.4. Verification
- Unit test: add → get → clear history
- Widget test: empty state, list state

---

## 9. Task 7.9 — Battery Optimization Dialog

### 9.1. Mô tả
Hiển thị popup yêu cầu người dùng tắt tối ưu hoá pin cho app để đảm bảo tải file lớn không bị ngắt.

### 9.2. Implementation
```dart
// Khi lần đầu bấm Download → check battery optimization
if (await BatteryService.isOptimizationEnabled()) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: 'Allow background download',
      content: Text('Please disable battery optimization for reliable downloads'),
      actions: [
        TextButton(onPressed: () => BatteryService.openSettings(), child: Text('Open Settings')),
      ],
    ),
  );
}
```

### 9.3. Files thay đổi
- **Mới:** `lib/services/battery_service.dart`
- **Sửa:** `lib/screens/browser_screen.dart` — gọi khi bấm Download

---

## 10. Task 7.5 — AdMob

### 10.1. Loại quảng cáo
| Loại | Vị trí | Khi nào |
|:---|:---|:---|
| Banner | Cuối màn Browser + Files | Luôn hiển thị (nếu Free) |
| Interstitial | Toàn màn hình | Khi bấm Tải / Tải xong (max 3 phút/lần) |
| Rewarded | Dialog tùy chọn | Khi Free muốn tải > 720p / dùng Vault |

### 10.2. Files thay đổi
- **Sửa:** `pubspec.yaml` — thêm `google_mobile_ads`
- **Mới:** `lib/services/ad_service.dart` — AdMob manager
- **Sửa:** `lib/screens/browser_screen.dart` — thêm Banner, trigger Interstitial
- **Sửa:** `lib/screens/files_screen.dart` — thêm Banner
- **Sửa:** `lib/providers/ad_provider.dart` — quản lý trạng thái ad

---

## 11. Task 7.6 — In-App Purchase (RevenueCat)

### 11.1. Mô tả
Màn hình Subscription với 3 gói. Dùng RevenueCat SDK để quản lý subscription.

### 11.2. Files thay đổi
- **Sửa:** `pubspec.yaml` — thêm `purchases_flutter`
- **Mới:** `lib/services/purchase_service.dart` — RevenueCat wrapper
- **Mới:** `lib/screens/upgrade_screen.dart` — màn hình subscription UI
- **Mới:** `lib/widgets/subscription_card.dart` — card từng gói
- **Mới:** `lib/providers/subscription_provider.dart` — trạng thái Pro/Free

---

## 12. Task 7.7 — Free vs Pro Gating

### 12.1. Giới hạn
| Tính năng | Free | Pro (hoặc Rewarded unlock) |
|:---|:---:|:---:|
| Multi-tab | 1 tab | ✅ Unlimited |
| Chất lượng tải | tối đa 720p | ✅ 1080p/4K |
| Tốc độ download | đơn luồng | ✅ đa luồng (8 chunk) |
| Secure Vault | ❌ | ✅ |
| AdBlocker | basic | ✅ full |
| Banner Ads | ✅ hiển thị | ❌ ẩn |
| Interstitial Ads | ✅ 3 phút/lần | ❌ ẩn |
| Batch Grabber | ❌ | ✅ |
| History & Bookmarks | ✅ cơ bản | ✅ full sync |

### 12.2. Implementation
```dart
class FeatureGate {
  static bool canUseVault() => SubscriptionProvider.isPro || RewardedAdProvider.hasUnlock;
  static bool canUseMultiTab() => SubscriptionProvider.isPro;
  static int maxDownloadChunks() => SubscriptionProvider.isPro ? 8 : 1;
  static String maxQuality() => SubscriptionProvider.isPro ? '4K' : '720p';
  static bool canUseBatchGrab() => SubscriptionProvider.isPro;
}
```

### 12.3. Files thay đổi
- **Mới:** `lib/services/feature_gate.dart`
- **Sửa:** tất cả screens kiểm tra gate trước khi hiển thị

---

## 13. Thứ tự thực thi

| Thứ tự | Task | Lý do |
|:---:|:---|:---|
| 1 | **7.3 — Link Sniffer** | Dễ nhất, 3-4 file mới |
| 2 | **7.9 — Battery Dialog** | Dễ, 1-2 file |
| 3 | **7.1 — Multi-tab** | Nặng nhất, cần test kỹ |
| 4 | **7.8 — History & Bookmarks** | Phụ thuộc 7.1 (cần tab để lưu history) |
| 5 | **7.2 — AdBlocker** | Phụ thuộc 7.1 (WebView settings) |
| 6 | **7.6 — Batch Grabber** | Phụ thuộc 7.1 (cần WebView để inject JS) |
| 7 | **7.5 — Player Nâng Cao** | Độc lập |
| 8 | **7.4 — Vault** | Độc lập |
| 9 | **7.12 — Gate** | Phụ thuộc tất cả (cần biết có gì để gate) |
| 10 | **7.10 — AdMob** | Phụ thuộc 7.12 (cần biết Free để hiển thị) |
| 11 | **7.11 — RevenueCat** | Phụ thuộc 7.12 (cần biết Pro để bỏ gate) |
