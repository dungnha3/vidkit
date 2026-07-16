# Phase 7 — Top 5 Priority Tasks Implementation Plan

> **For agentic workers:** Use superpowers:subagent-driven-development (recommended) or inline execution.

**Goal:** Implement 5 highest-priority features to catch up with competitor: AdBlocker, Link Sniffer, History/Bookmarks, Secure Vault, Multi-tab.

**Architecture:** Flutter/Riverpod, each task is independent and can be built in parallel.

**Tech Stack:** Flutter 3.12+, Dart 3.x, Riverpod 3.x, dio, flutter_inappwebview, local_auth, encrypt.

## Global Constraints
- Follow existing Riverpod patterns (NotifierProvider, Notifier)
- New services → `lib/services/`, providers → `lib/providers/`, widgets → `lib/widgets/`
- `flutter analyze` must be clean (0 errors)
- `flutter test` must pass (existing 20 tests + new ones)
- Commit after each task

---

### Task A: AdBlocker (~15 min)

**Files:**
- Create: `lib/services/adblock_manager.dart`
- Create: `test/adblock_manager_test.dart`
- Modify: `lib/screens/browser_screen.dart` — block in `shouldInterceptRequest`

- [ ] **Step 1: Write AdBlockManager**

```dart
// lib/services/adblock_manager.dart
class AdBlockManager {
  static const _blocked = [
    'doubleclick.net', 'googleadservices.com', 'googlesyndication.com',
    'googleanalytics.com', 'amazon-adsystem.com', 'facebook.com/tr',
    'outbrain.com', 'taboola.com', 'adservice.google.com',
  ];

  static bool isBlocked(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return _blocked.any((d) => host.contains(d));
  }
}
```

- [ ] **Step 2: Write test**

```dart
// test/adblock_manager_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
void main() {
  group('AdBlockManager', () {
    test('blocks known ad domains', () {
      expect(AdBlockManager.isBlocked('https://doubleclick.net/ads'), isTrue);
      expect(AdBlockManager.isBlocked('https://example.com'), isFalse);
    });
  });
}
```

- [ ] **Step 3: Integrate into BrowserScreen**

```dart
// Trong shouldInterceptRequest, thêm đầu hàm:
if (AdBlockManager.isBlocked(request.url.toString())) {
  return null; // block
}
```

- [ ] **Step 4: Commit**

```bash
git add lib/services/adblock_manager.dart test/adblock_manager_test.dart lib/screens/browser_screen.dart
git commit -m "feat: add AdBlocker with domain blocklist"
```

---

### Task B: Clipboard Link Sniffer (~25 min)

**Files:**
- Create: `lib/services/clipboard_service.dart`
- Create: `test/clipboard_service_test.dart`
- Modify: `lib/main.dart` — clipboard check on launch
- Modify: `android/app/src/main/AndroidManifest.xml` — share intent filter

- [ ] **Step 1: Write ClipboardService**

- [ ] **Step 2: Write test**

- [ ] **Step 3: Add manifest intent filter**

- [ ] **Step 4: Wire into main.dart**

- [ ] **Step 5: Commit**

---

### Task C: History & Bookmarks (~35 min)

**Files:**
- Create: `lib/providers/history_provider.dart`
- Create: `lib/providers/bookmarks_provider.dart`
- Create: `lib/screens/history_screen.dart`
- Create: `lib/screens/bookmarks_screen.dart`
- Modify: `lib/screens/browser_screen.dart` — menu items
- Create: `test/history_provider_test.dart`

- [ ] **Step 1: Write HistoryProvider**

- [ ] **Step 2: Write BookmarksProvider**

- [ ] **Step 3: Write HistoryScreen + BookmarksScreen UI**

- [ ] **Step 4: Wire menu**

- [ ] **Step 5: Test + commit**

---

### Task D: Secure Vault (~35 min)

**Files:**
- Create: `lib/services/vault_service.dart`
- Modify: `lib/screens/files_screen.dart` — replace mock with real vault
- Modify: `pubspec.yaml` — add `local_auth`, `encrypt`
- Create: `test/vault_service_test.dart`

- [ ] **Step 1: Add dependencies + pub get**

- [ ] **Step 2: Write VaultService with local_auth**

- [ ] **Step 3: Write test**

- [ ] **Step 4: Replace mock PIN dialog**

- [ ] **Step 5: Commit**

---

### Task E: Multi-tab Browser (~60 min)

**Files:**
- Create: `lib/models/tab_instance.dart`
- Create: `lib/providers/tabs_provider.dart`
- Modify: `lib/screens/browser_screen.dart` — IndexedStack + TabBar
- Create: `test/tabs_provider_test.dart`

- [ ] **Step 1: Write TabInstance model + TabsProvider + test**

- [ ] **Step 2: Modify BrowserScreen**

- [ ] **Step 3: Test + commit**

---

## Thứ tự thực thi

```
A. AdBlocker  →  B. Clipboard  →  C. History  →  D. Vault  →  E. Multi-tab
  (dễ nhất)      (dễ)           (trung bình)    (trung bình)   (khó nhất)
```
