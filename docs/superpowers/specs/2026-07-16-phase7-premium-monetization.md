# Phase 7 — Premium & Monetization Design

> Ngày: 2026-07-16
> Dựa trên `TASK_SPEC.md` Phase 7

---

## 1. Tổng quan

Phase 7 gồm 3 mảng lớn:
1. **Tính năng Premium** (multi-tab, adblock, vault, link sniffer) — nâng UX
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
  └── Tab Manager: Grid các tab đang mở (giống Chrome tab switcher)
```

### 2.3. Files thay đổi
- **Mới:** `lib/providers/tabs_provider.dart`
- **Mới:** `lib/models/tab_instance.dart`
- **Mới:** `lib/widgets/tab_bar_widget.dart`
- **Mới:** `lib/widgets/tab_manager_screen.dart`
- **Sửa:** `lib/screens/browser_screen.dart` — thay single WebView bằng IndexedStack

### 2.4. Verification
- Widget test: thêm tab → đóng tab → chuyển tab
- Unit test: addTab, closeTab, switchTab trên provider
- Desktop UA test: check header trong `shouldInterceptRequest`

---

## 3. Task 7.2 — AdBlocker

### 3.1. Mô tả
Chặn request đến domain quảng cáo trước khi WebView tải.

### 3.2. Kiến trúc
```
AdBlockManager (Dart)
  ├── Danh sách domain từ EasyList (JSON, ~500 domain phổ biến)
  ├── isBlocked(url) → bool (so sánh hostname)
  └── applyToSettings(InAppWebViewSettings) → set contentBlockers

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
- **Mới:** `lib/widgets/auto_download_dialog.dart`

### 4.4. Verification
- Unit test: mock clipboard → verify detect đúng URL
- Manual test: copy link TikTok → mở app

---

## 5. Task 7.4 — Secure Vault

### 5.1. Mô tả
Cho phép lưu video trong thư mục riêng tư, khoá bằng PIN/vân tay, tuỳ chọn đồng bộ ra Gallery.

### 5.2. File thay đổi
- **Mới:** `lib/services/vault_service.dart` — xác thực + mã hoá
- **Mới:** `lib/services/crypto_service.dart` — AES-256
- **Sửa:** `lib/screens/files_screen.dart` — thêm tab Vault
- **Sửa:** `lib/models/download_task.dart` — thêm `isPrivate` flag
- **Sửa:** `lib/services/download_dao.dart` — thêm cột `is_private`

### 5.3. Verification
- Unit test: encrypt → decrypt → trùng file gốc
- Manual test: tắt Sync to Gallery → file không hiện trong Gallery

---

## 6. Task 7.5 — AdMob

### 6.1. Loại quảng cáo
| Loại | Vị trí | Khi nào |
|:---|:---|:---|
| Banner | Cuối màn Browser + Files | Luôn hiển thị (nếu Free) |
| Interstitial | Toàn màn hình | Khi bấm Tải / Tải xong (max 3 phút/lần) |
| Rewarded | Dialog tùy chọn | Khi Free muốn tải > 720p / dùng Vault |

### 6.2. Files thay đổi
- **Sửa:** `pubspec.yaml` — thêm `google_mobile_ads`
- **Mới:** `lib/services/ad_service.dart` — AdMob manager
- **Sửa:** `lib/screens/browser_screen.dart` — thêm Banner, trigger Interstitial
- **Sửa:** `lib/screens/files_screen.dart` — thêm Banner
- **Sửa:** `lib/providers/ad_provider.dart` — quản lý trạng thái ad

---

## 7. Task 7.6 — In-App Purchase (RevenueCat)

### 7.1. Mô tả
Màn hình Subscription với 3 gói. Dùng RevenueCat SDK để quản lý subscription.

### 7.2. Files thay đổi
- **Sửa:** `pubspec.yaml` — thêm `purchases_flutter`
- **Mới:** `lib/services/purchase_service.dart` — RevenueCat wrapper
- **Mới:** `lib/screens/upgrade_screen.dart` — màn hình subscription UI
- **Mới:** `lib/widgets/subscription_card.dart` — card từng gói
- **Mới:** `lib/providers/subscription_provider.dart` — trạng thái Pro/Free

---

## 8. Task 7.7 — Free vs Pro Gating

### 8.1. Giới hạn
| Tính năng | Free | Pro (hoặc Rewarded unlock) |
|:---|:---:|:---:|
| Multi-tab | 1 tab | ✅ Unlimited |
| Chất lượng tải | tối đa 720p | ✅ 1080p/4K |
| Tốc độ download | đơn luồng | ✅ đa luồng (8 chunk) |
| Secure Vault | ❌ | ✅ |
| AdBlocker | basic | ✅ full |
| Banner Ads | ✅ hiển thị | ❌ ẩn |
| Interstitial Ads | ✅ 3 phút/lần | ❌ ẩn |

### 8.2. Implementation
```dart
class FeatureGate {
  static bool canUseVault() => SubscriptionProvider.isPro || RewardedAdProvider.hasUnlock;
  static bool canUseMultiTab() => SubscriptionProvider.isPro;
  static int maxDownloadChunks() => SubscriptionProvider.isPro ? 8 : 1;
  static String maxQuality() => SubscriptionProvider.isPro ? '4K' : '720p';
}
```

### 8.3. Files thay đổi
- **Mới:** `lib/services/feature_gate.dart`
- **Sửa:** tất cả screens kiểm tra gate trước khi hiển thị

---

## 9. Thứ tự thực thi

| Thứ tự | Task | Lý do |
|:---:|:---|:---|
| 1 | **7.3 — Link Sniffer** | Dễ nhất, 3-4 file mới |
| 2 | **7.1 — Multi-tab** | Nặng nhất, cần test kỹ |
| 3 | **7.2 — AdBlocker** | Phụ thuộc 7.1 (WebView settings) |
| 4 | **7.4 — Vault** | Độc lập |
| 5 | **7.7 — Gate** | Phụ thuộc tất cả (cần biết có gì để gate) |
| 6 | **7.5 — AdMob** | Phụ thuộc 7.7 (cần biết Free để hiển thị) |
| 7 | **7.6 — RevenueCat** | Phụ thuộc 7.7 (cần biết Pro để bỏ gate) |
