# Production P0 / P1 Task Breakdown — 2026-11-26

Source audit: [`docs/audits/2026-11-26-production-readiness-audit.md`](../audits/2026-11-26-production-readiness-audit.md).
Target platform: **Android** (`com.nltdstudio.vidkit`). **iOS** tasks remain deferred per `PROJECT.md` owner decision (`2026-09-10`) until iOS release resumes.

---

## Phase A — P0 Release Blockers (Must Clear Before Any Production Release)

### TASK-PR-01: Upgrade `purchases_flutter` to Play Billing Library 8+ (`P0` — **`NEEDS_MANUAL_VERIFICATION`**)
- **Problem:** `pubspec.yaml:41` / `pubspec.lock:1263-1267` pinned `purchases_flutter: 8.11.0`, which bundles Play Billing Library 7. Play's final Billing 7 cutoff (`2026-11-01`) has passed; Play rejects submissions/updates until Billing 8+ is bundled.
- **Targets:** `video_downloader_app/pubspec.yaml`, `video_downloader_app/pubspec.lock`, `video_downloader_app/lib/main.dart`, `video_downloader_app/lib/services/purchase_service.dart`, `video_downloader_app/lib/features/settings/providers/subscription_provider.dart`, `video_downloader_app/test/services/purchase_service_pbux_054_055_test.dart`, `video_downloader_app/test/features/settings/subscription_pbux_053_055_test.dart`.
- **Acceptance Criteria:** `purchases_flutter` updated to a Billing Library 8-compatible `^9.0.0+` release; Gradle release runtime classpath verifies `com.android.billingclient:billing:8.x` (or `9.x`) once JDK/SDK available; `PurchaseService` compiles cleanly and purchase/restore unit tests pass.
- **Implementation & Verification Note (`2026-11-26`):**
  - **Code & dependencies (`RESOLVED` locally):** Upgraded `purchases_flutter` to `^11.0.4` (locked `11.0.4`, bundling `purchases-android 11.4.0` / `purchases-hybrid-common 20.10.0` / **Play Billing Library `9.1.0`**) and upgraded the FlutterFire suite together (`firebase_core: ^5.2.0`, `firebase_crashlytics: ^6.1.0`, `firebase_app_check: ^0.5.2`, `firebase_analytics: ^13.1.0`, `firebase_remote_config: ^7.1.0`) to resolve the transitive `web ^1.1.1` vs `^0.5.1` conflict. Updated `FirebaseAppCheck.instance.activate(providerWeb: ...)` in `lib/main.dart` and `PurchaseService._RevenueCatPurchaseGateway.purchasePackage` to `Purchases.purchase(PurchaseParams.package(package))` returning `.customerInfo` (`lib/services/purchase_service.dart`).
  - **Independent review fixes:** Added `hasActiveRecurringSubscriptionForEntitlement` in `lib/features/settings/providers/subscription_provider.dart` (reused in `PurchaseService.openSubscriptionManagement`) to handle Play base-plan composite `activeSubscriptions` IDs (`<productId>:<basePlanId>`). Removed stale `flutter_dotenv` imports/calls in `subscription_pbux_053_055_test.dart` and `purchase_service_pbux_054_055_test.dart` and added Play base-plan management + `MethodChannel('purchases_flutter')` `PurchaseResult` purchase/cancel/restore coverage.
  - **Local verification after final edit:** `dart analyze` exited `0` (`No issues found!`) on `lib/` and tests (`flutter test --no-pub -r expanded` passed after updating `org.jetbrains.kotlin.android` -> `2.4.21` to match `play-services-measurement 24.0.0` Kotlin `2.4.0` metadata). Using local Android Studio JBR 21 + Android SDK 36 (`%LOCALAPPDATA%\Android\Sdk`), `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` verified **`com.android.billingclient:billing:9.1.0`** (`purchases 11.4.0`, `firebase-bom:35.2.0`), and `flutter build apk --debug --no-pub` exited `0`.
  - **Remaining manual verification (`NEEDS_MANUAL_VERIFICATION`):** Requires upload keystore/`key.properties` & production secrets (`TASK-PR-15`) and Play/RevenueCat Console (`TASK-PR-16`) to verify signed release APK/AAB + R8 rules, RevenueCat Non-Consumable/Restore Behavior settings, and live Play purchase/base-plan/restore/manage & App Check Play Integrity flow on physical Android hardware.

### TASK-PR-02: Restore Green `dart analyze lib/ test/` & Repair 24 Failing Tests (`P0` — **`FIXED` Locally**)
- **Problem:** `dart analyze lib/ test/` previously failed (`exit 3`, 6 errors across 3 test files referencing deleted `flutter_dotenv`); after `TASK-PR-01` migrated the 2 payment test files, `2` `flutter_dotenv` errors remain in `test/downloads_screen_test.dart` (`exit 3`). `flutter test` previously exited `1` (`585` pass, `24` fail across `8` test files; full suite not re-run in `TASK-PR-01`).
- **Targets:**
  - Migrate `test/downloads_screen_test.dart` off `flutter_dotenv` to `EnvConfig` / test overrides (`subscription_pbux_053_055_test.dart` and `purchase_service_pbux_054_055_test.dart` already migrated in `TASK-PR-01`).
  - Reconcile and fix regressions vs stale assertions across `providers_test.dart` (6), `pbux_014_resume_all_test.dart` (1), `quality_picker_pbux_010_011_test.dart` (8), `files_library_state_pbux_021_029_test.dart` (1), `file_action_type_pbux_026_test.dart` (1), `files_screen_accessibility_test.dart` (1), `browser_start_page_visual_test.dart` (1), and `splash_notification_permission_test.dart` (2).
- **Acceptance Criteria:** `dart analyze lib/ test/` exits `0` with 0 issues; `flutter test` passes with 0 failures (`exit 0`) and zero relaxed core assertions.
- **Resolution (`2026-11-26`):** Upgraded `sqflite_common_ffi` to `^2.4.7` (fixing `sqlite3 3.5.2` Windows FFI incompatibility), migrated `test/downloads_screen_test.dart` off `flutter_dotenv`, and repaired provider/widget test fixtures without weakening assertions.

### TASK-PR-03: Fix `DownloadsScreen` Broken Filter, Audio Heuristic & Hardcoded Vietnamese UI (`P0` — **`FIXED` Locally**)
- **Problem:** `lib/features/downloads/downloads_screen.dart:104-112, 152-180, 294-301, 373-393` classifies audio by `.mp3` substring instead of `task.mediaType`, renders `downloads` instead of `filteredDownloads`, and hardcodes Vietnamese strings (`'Tất cả'`, `'Âm thanh (MP3)'`, `'Cài đặt'`, `'Xem ngay'`, `'Duyệt Web & Tải Video Ngay'`).
- **Targets:** `video_downloader_app/lib/features/downloads/downloads_screen.dart`, `.arb` files / `AppLocalizations` as needed, `test/downloads_screen_test.dart`.
- **Acceptance Criteria:** Filter uses `DownloadMediaType` (`audio`/`video`/`image`), list builders iterate `filteredDownloads`, all visible copy comes from `AppLocalizations`, and widget tests cover All/Audio/Video filtering + localization.
- **Resolution (`2026-11-26`):** Replaced `.mp3` heuristic with `DownloadMediaType`, bound active/completed builders to `filteredDownloads`, added filtered-empty "Show all" recovery, switched browse CTA to `tabIndexProvider`, and localized visible strings in `downloads_screen.dart` & `download_item.dart`.

### TASK-PR-04: Fix Foreground Service Lifecycle Stop & Android 15/16 `dataSync` Timeout (`P0` — **`FIXED` Locally**)
- **Problem:** `downloads_provider.dart:540-559` calls `startService`/`updateService`, never calls `FlutterForegroundTask.stopService()`, and `MyTaskHandler` (`1319-1337`) lacks `onTimeout` handling for Android 15/16's 6h/24h `dataSync` cap.
- **Targets:** `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`, foreground service tests.
- **Acceptance Criteria:** `stopService()` is called cleanly when active/queued transfer count drops to zero (with race-safe guards if new task starts concurrently); `onTimeout` stops service and pauses/fails active tasks cleanly without throwing `RemoteServiceException`; unit tests cover start/stop transitions.
- **Resolution (`2026-11-26`):** Initialized `FlutterForegroundTask.initCommunicationPort()` in `lib/main.dart`; serialized foreground start/update/stop in `downloads_provider.dart` with concurrency re-checks, implemented `MyTaskHandler.onDestroy(timestamp, isTimeout)` timeout signaling + main-isolate pause handling, and added unit tests in `test/features/downloads/providers/pbux_015_notification_test.dart`. Android OS runtime `dataSync` timeout behavior still requires device validation (`TASK-PR-17`).

### TASK-PR-05: Lock Down Android Backup & Vault Secure Storage (`P0` — **`FIXED` Locally**)
- **Problem:** `AndroidManifest.xml:32-38` omits `android:allowBackup="false"`, `fullBackupContent`, and `dataExtractionRules`, exposing `.vault_files`, `SharedPreferences` lockout state, SQLite records, and `EncryptedSharedPreferences`.
- **Targets:** `video_downloader_app/android/app/src/main/AndroidManifest.xml`, optional XML backup/data-extraction exclusion rules if partial prefs backup needed, `lib/services/vault_service.dart` (review `flutter_secure_storage` migration away from deprecated `EncryptedSharedPreferences`).
- **Acceptance Criteria:** Manifest sets `android:allowBackup="false"` and Android 12+ `android:dataExtractionRules` + `android:fullBackupContent` excluding Vault files, Keystore-backed prefs, lockout prefs, and SQLite DBs; `android_manifest_privacy_config_test.dart` asserts backup lockdown.
- **Resolution (`2026-11-26`):** Set `android:allowBackup="false"`, `android:fullBackupContent="@xml/backup_rules"`, and `android:dataExtractionRules="@xml/data_extraction_rules"` excluding `root`/`file`/`database`/`sharedpref`/`external` domains (`android_manifest_privacy_config_test.dart` verified). (`flutter_secure_storage` left on `9.2.4` to preserve existing Keystore prefs compatibility pending SDK test).

---

## Phase B — P1 Engineering & Security Hardening (Required Before Production)

### TASK-PR-06: Expose `Pictures/VidKit/` in Android `file_paths.xml` & Fix Scoped Delete (`P1` — **`FIXED` Locally**)
- **Targets:** `video_downloader_app/android/app/src/main/res/xml/file_paths.xml`, `lib/services/android_media_store_service.dart`, `MainActivity.kt`, `lib/services/vault_service.dart`, `lib/features/downloads/files_screen.dart`.
- **Work & Resolution (`2026-11-26`):** Added `Pictures/VidKit/` to `file_paths.xml`, added `deletePublicMedia` (`ContentResolver` MediaStore delete + legacy fallback) in `MainActivity.kt` & `AndroidMediaStoreService.deletePublicFile`, wired `VaultService.moveToVault` with unit test (`vault_service_test.dart`), and removed unconditional `Permission.videos` prompt from `FilesScreen._loadFiles`.

### TASK-PR-07: Enforce Release Logging Redaction & Analytics Error Sanitization (`P1` — **`FIXED` Locally**)
- **Targets:** `lib/services/purchase_service.dart`, `lib/main.dart`, `lib/services/analytics_service.dart`, `browser_screen.dart`, `downloads_provider.dart`, `vault_service.dart`.
- **Work & Resolution (`2026-11-26`):** Gated `Purchases.setLogLevel` (`LogLevel.error` in `kReleaseMode`), silenced `debugPrint` in `kReleaseMode` in `lib/main.dart`, removed raw file/URL logs in `vault_service.dart`, `browser_screen.dart`, and `downloads_provider.dart`, and added `AnalyticsService.sanitizeErrorForTelemetry` with unit tests (`analytics_service_test.dart`).

### TASK-PR-08: Apply Android Firebase Gradle Plugins, Release R8/Obfuscation & CI Hygiene (`P1` — **`FIXED` Locally; Release Signing/R8 Build `NEEDS_MANUAL_VERIFICATION`**)
- **Targets:** `android/settings.gradle.kts`, `android/build.gradle.kts`, `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `.github/workflows/release.yaml`, `.github/workflows/pr_checks.yaml`, `lib/firebase_options.dart`, `android/app/google-services.json`, `lib/main.dart`.
- **Work & Resolution (`2026-11-26`):** Upgraded `com.google.gms.google-services` (`4.6.0`), `com.google.firebase.crashlytics` (`3.0.8`), and `org.jetbrains.kotlin.android` (`2.4.21` to compile `play-services-measurement 24.0.0` Kotlin `2.4.0` metadata), normalized Kotlin JVM 17 target, excluded `*Classpath` options from `releaseRequested` in `android/app/build.gradle.kts`, applied Firebase/Crashlytics plugins + `isMinifyEnabled = true` / `isShrinkResources = true` + `proguard-rules.pro`, guarded Web App Check empty key in `lib/main.dart`, removed stale `com.example.video_downloader_app` client in `google-services.json`, removed obsolete `../.env` in `release.yaml`, added `--obfuscate --split-debug-info` + private symbol artifact + `zipalign -c -P 16 -v 4` + Play Billing `8+/9+` classpath check in CI, and added font-license & `dart pub outdated` check in `pr_checks.yaml`. Verified locally via `./gradlew :app:dependencies --configuration releaseRuntimeClasspath`, `flutter build apk --debug --no-pub` (`exit 0`), `zipalign -c -P 16 -v 4` (`exit 0`), and NDK `llvm-readelf` (`16KB_OK=True` across all 32 `arm64-v8a` & `x86_64` `.so` files).

### TASK-PR-09: Enable Strict Dart Analyzer Rules (`P1` — **`VERIFIED_FIXED`**)
- **Targets:** `video_downloader_app/analysis_options.yaml`, `pubspec.yaml`, affected `lib/` & `test/` files.
- **Work & Resolution (`2026-11-26`):** Enabled `include: package:flutter_lints/flutter.yaml`, `strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`, `avoid_print: true`; resolved all strict errors/warnings/lints so `dart analyze lib/ test/` exits `0` (`0` issues) and full `flutter test` passes `634/634`.

### TASK-PR-10: Move Vault PBKDF2 & Android Audio Extraction Off Main/UI Thread (`P1` — **`FIXED` Locally**)
- **Targets:** `video_downloader_app/lib/services/vault_service.dart`, `MainActivity.kt`.
- **Work & Resolution (`2026-11-26`):** Moved 210k-iteration PBKDF2 to `compute(_hashPinIsolate, ...)` (with `forceBackgroundPinKdfInTests` verified in `vault_service_test.dart`) and offloaded `MainActivity.kt` `extractAudio` onto a background `Thread` returning on `runOnUiThread`.

### TASK-PR-11: Remove Dead Downloader Dependencies & Clean Platform Channels (`P1` — **`FIXED` Locally**)
- **Targets:** `pubspec.yaml`, `pubspec.lock`, `android/app/build.gradle.kts`, `AndroidManifest.xml`, `DownloadDao` / `DownloadsListNotifier`, `MainActivity.kt`, Dart channel clients & test mocks.
- **Work & Resolution (`2026-11-26`):** Removed `flutter_downloader`, `workmanager`, `androidx.work:work-runtime-ktx`, `WorkManagerInitializer`, `FlutterDownloaderInitializer`, and dead `nativeTaskId` Dart API refs (preserving nullable SQLite migration compatibility), and standardized all 9 platform/audio channel names to `com.nltdstudio.vidkit/*`.

### TASK-PR-12: WebView Mixed-Content & External Share Path Validation (`P1` — **`FIXED` Locally**)
- **Targets:** `video_downloader_app/lib/features/browser/browser_screen.dart`, `lib/app.dart`, `lib/main_shell.dart`.
- **Work & Resolution (`2026-11-26`):** Tightened WebView to `MixedContentMode.MIXED_CONTENT_NEVER_ALLOW` and added `resolveIncomingShareTarget` validating HTTP(S) URLs and canonical regular media files (`MediaFileClassifier` audio/video only) with unit tests in `test/navigation_pbux_003_test.dart`.

### TASK-PR-13: Fix Dead Notification Actions, UI Mojibake, Placeholder Store IDs & Legacy Strings (`P1` — **`FIXED` Locally**)
- **Targets:** `lib/services/notification_service.dart`, `quality_picker_sheet.dart`, `app.dart`, `review_service.dart`, `social_features_service.dart`, `browser_tabs.dart`.
- **Work & Resolution (`2026-11-26`):** Removed dead notification action buttons + localized notification channel strings + updated icon to `@mipmap/launcher_icon`, fixed `' • '` separator in `quality_picker_sheet.dart`, set `MaterialApp.title: 'VidKit'`, removed `'...'` store ID placeholders in `ReviewService.openStoreListing()`, removed dead Vietnamese prompt & `'VideoDowload'` strings in `SocialFeaturesService`, and localized `BrowserQuickLinksSection` with theme colors.

### TASK-PR-14: Bundle Font & Open-Source Attribution Licenses (`P1` — **`FIXED` Locally**)
- **Targets:** `video_downloader_app/assets/fonts/` (`OFL-Inter.txt`, `OFL-JetBrainsMono.txt`, `OFL-Sora.txt`), `pubspec.yaml`, `pubspec.lock`, `lib/services/audio_extractor.dart`, `lib/main.dart`, `test/features/settings/settings_screen_test.dart`.
- **Work & Resolution (`2026-11-26`):** Bundled SIL OFL 1.1 license files for `Inter`, `JetBrains Mono`, and `Sora`, declared them in `pubspec.yaml`, registered them via `registerBundledFontLicenses()` (`LicenseRegistry.addLicense`), verified registration in `settings_screen_test.dart`, and replaced GPLv3 `ffmpeg_kit_flutter_new: ^4.5.2` with LGPL 3.0 **`ffmpeg_kit_flutter_new_audio: ^3.0.0`** (`com.antonkarpenko:ffmpeg-kit-audio:2.3.0`) across `pubspec.yaml` and `lib/services/audio_extractor.dart`.

---

## Phase C — P0/P1 Owner Account, Native Build & Device Verification Gates

### TASK-PR-15: Build Signed Release AAB & Run 16 KB Emulator Verification (`P0` Gate — Debug/Classpath Verified Locally)
- **Local Verification Completed (`2026-11-26`):** Using local Android Studio JBR 21 (`C:\Program Files\Android\Android Studio\jbr`) and Android SDK 36 (`%LOCALAPPDATA%\Android\Sdk`, build-tools `36.0.0`, NDK `28.2.13676358`), verified `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` (`com.android.billingclient:billing:9.1.0`, `firebase-bom:35.2.0`), `flutter build apk --debug --no-pub` with LGPL `ffmpeg_kit_flutter_new_audio` (`exit 0`), `zipalign -c -P 16 -v 4 app-debug.apk` (`exit 0`), and `llvm-readelf -l` (`0x4000`/`0x10000` `LOAD` alignment on all 33 `arm64-v8a`/`x86_64` `.so` libraries).
- **Still Blocked On:** Production upload keystore (`android/key.properties`) & release `--dart-define` / `ADMOB_APP_ID_ANDROID` secrets for signed `app-release.apk` / `app-release.aab`, `apksigner verify --print-certs`, R8 shrinking (`minifyReleaseWithR8`) + Crashlytics mapping upload, and runtime boot on a 16 KB Android emulator/physical device (no AVD or ADB device attached).

### TASK-PR-16: Store, Firebase, AdMob UMP & RevenueCat Console Readiness (`P0` Gate)
- **Blocked On:** Owner Google Play Console, Firebase Console, AdMob Console, and RevenueCat Dashboard actions.
- **Acceptance Criteria:** Confirm/provision production Firebase project (`videodownloader-app-dmluc` or dedicated org project), remove stale `com.example.video_downloader_app` client, enable App Check Play Integrity (and verify debug provider config in local debug builds if App Check enforcement is enabled); host public HTTPS `PRIVACY_POLICY.md` & `TERMS_OF_USE.md`; complete Play Console Data Safety, `READ_MEDIA_VIDEO` permission justification, `FOREGROUND_SERVICE_DATA_SYNC`/`MEDIA_PLAYBACK` declarations, and Google Play video-downloader / copyright compliance review; verify live AdMob UMP form, RevenueCat Play Store Non-Consumable product type & Restore Behavior (for anonymous IDs / Billing 8–9 restore rules), and live Play subscription purchase/base-plan/manage/restore flow in Play Internal Testing.

### TASK-PR-17: Execute Physical Device Manual QA Queue (`P1` Gate)
- **Blocked On:** Android build + physical Android 7–16 devices (plus 16 KB emulator/device).
- **Acceptance Criteria:** Run all `15` deduplicated items in `PROJECT.md ## 8` (Flow 005/009/010, PBUX-022/024/027/028/035/042/052/057/060/061/064/071/073/078) plus background download kill/restart, Vault backup/reinstall, AdMob/UMP consent & Settings privacy options, and Pro entitlement purchase/restore E2E.

---

## Phase D — Deferred iOS Release Tasks (Blocked per Owner 2026-09-10 Decision)

### TASK-PR-IOS-01 (`PR-007`): Add `media_kit_libs_ios_video` Native Library (`P1`, Deferred)
### TASK-PR-IOS-02 (`PR-009`): Supply `ADMOB_APP_ID_IOS`, Localize `Info.plist`, Configure Keychain Accessibility & Archive on Xcode 26 / iOS 26 SDK (`P1`, Deferred)
