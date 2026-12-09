# VidKit production-readiness audit

**Date:** 2026-09-09  
**Repository:** `video_downloader_app`  
**Commit / branch:** `81021ad` / `feature/vgv-architecture-testing-and-cleanup`  
**Audit result:** **FAIL — not release-ready**

This is a production-readiness discovery record, not an implementation change.
Only the two dated documents named in this audit request are added. The
worktree already contains 108 modified files, 1 deletion, and 120 untracked
paths; those changes were not interpreted as audit work and were preserved.

## Decision and evidence boundary

The app has a substantial implemented client capability set, but the release
gate is closed by three confirmed P1 defects and by missing production/device,
signing, store-account, and iOS evidence. No new P0 *implementation* defect was
asserted solely from an unavailable runtime check. P0 rows below are critical
release-evidence holds or the placeholder production identity, not a claim that
all unverified behavior is a P0 bug.

Status vocabulary:

- **PASS** — the stated scope has concrete source and/or focused automated
  evidence. It does not imply mobile-runtime proof where the row says otherwise.
- **FAIL** — a present, reproducible defect or release-gate failure is known.
- **BLOCKED** — required evidence or external authority is unavailable in this
  environment.
- **UNVERIFIED** — implementation evidence exists, but runtime, account, or
  release-artifact evidence is not sufficient.
- **N/A** — the capability is not part of the product; the reason is stated.

## Capability inventory

The audited product is a client-only Flutter utility for Android and iOS. The
actual reachable capabilities are:

- **Browser and source intake:** InAppWebView browsing with navigation and
  multiple tabs; per-tab media detection; ad blocking; history; bookmarks and
  nested folders; cache/cookie cleanup; clipboard URL preview; Android text
  share-intent intake; legal-domain blocking and copyright confirmation.
- **Download engine:** direct HTTP/media download queue; pause, resume, retry,
  cancel and delete; batch scanning/selection; audio, image, and video media
  types; Wi-Fi-only policy; collision-safe names; staging, atomic publication,
  SQLite journaling and restart recovery; Android MediaStore publication.
- **Files and media library:** local Files and device-media views; filtering,
  rename, move, delete, share/copy-link, retryable failures; playlists and
  playlist persistence.
- **Playback:** media_kit audio/video playback; playlist controls; thumbnails;
  Android picture-in-picture; audio_service/media controls; brightness and
  volume controls. iOS visual playback is not yet production-capable because
  the resolved native library set is Android-only (PR-007).
- **Vault:** AES-256-GCM protected local media; secure-storage keys; PIN and
  decoy PIN; lockout/wipe thresholds; biometric fallback; authorization guards;
  encrypted staging, stale-plaintext cleanup, restore, and permanent delete.
- **Monetization:** RevenueCat purchases/restore/manage-subscription; Pro
  entitlement and no-ads/batch gates; one-video rewarded pass and consumption;
  Google Mobile Ads banner/interstitial/rewarded ads with UMP consent.
- **Cloud/diagnostics:** Firebase Core, Analytics, Crashlytics, App Check, and
  Remote Config. Diagnostic sharing is intended to be opt-in; Firebase is not
  an application-owned backend.
- **Persistence and operations:** sqflite/DAO migrations and journal, shared
  preferences, flutter_secure_storage, temporary-file cleanup, local
  notifications, foreground downloads, battery-optimization guidance,
  feedback email, in-app review, and settings/help/legal surfaces.
- **Presentation:** five locales (English, Spanish, Hindi, Vietnamese, Chinese),
  generated localization, theme switching, semantic labels, large-text-safe
  layouts, and accessible settings/feedback flows.

There is no supported account signup/login, app-owned backend, camera,
microphone, location, deep-link/app-link contract, or cloud sync feature.

## Evidence collected

- `pubspec.yaml:17-67` identifies the WebView, download, storage, media,
  Firebase, AdMob, RevenueCat, notification, foreground-task, and localization
  dependencies. The resolved lockfile has `media_kit_video` 1.2.5,
  `media_kit_libs_android_video` 1.3.8, `purchases_flutter` 8.11.0, and
  `ffmpeg_kit_flutter_new` 4.5.2.
- `lib/main.dart:26-99` initializes Vault cleanup, dotenv, release validation,
  MediaKit, foreground work, Firebase/App Check, and diagnostics. `env_config.dart`
  accepts Android/iOS RevenueCat `--dart-define` values at lines 132-151 and
  requires platform release values at lines 159-187.
- `lib/services/purchase_service.dart:108-124` instead resolves the RevenueCat
  key from dotenv only and throws in release mode when `.env` lacks it. The
  release workflow passes only `--dart-define` values (see below).
- `.github/workflows/pr_checks.yaml` runs `dart analyze lib/ test/` and
  `flutter test --coverage`; `.github/workflows/release.yaml:55-83` builds an
  Android APK and AAB and passes Android AdMob and RevenueCat defines.
- `android/app/build.gradle.kts:61-109` statically sets `compileSdk = 36`,
  `targetSdk = 36`, and fail-closed Android release signing/AdMob checks. The
  application ID remains `com.example.video_downloader_app`.
- `ios/Runner.xcodeproj/project.pbxproj:406,586,608` retains the placeholder
  iOS bundle ID `com.example.videoDownloaderApp`. `ios/Flutter/Production.xcconfig:1-3`
  has a blank `ADMOB_APP_ID_IOS`; `ios/scripts/validate_release_config.sh`
  intentionally fails a release with that value blank.
- `android/app/src/main/AndroidManifest.xml:4-30,42-55,121-141` documents the
  actual Android permissions, AdMob metadata, PiP, MediaStore-related access,
  audio service, and foreground service. `ios/Runner/Info.plist:71-82`
  documents Face ID, photo-library, AdMob, and opt-out Firebase defaults.
- Fresh command run on 2026-09-09 from `video_downloader_app`:
  `dart analyze lib/ test/` **failed** with three issues:
  `test/features/downloads/providers/pbux_013_019_lifecycle_test.dart:117`
  invalid `destinationFor` override (non-nullable `bool` and missing nullable
  `DownloadMediaType?`); unused import at
  `test/features/browser/history_lifecycle_pbux_063_066_test.dart:9`; unused
  local at `test/features/settings/providers/preference_lifecycle_pbux_056_057_test.dart:56`.

## Confirmed release findings

### PR-006 — RevenueCat release key path mismatch (P1 FAIL)

`release.yaml:60-67,75-82` passes
`REVENUECAT_API_KEY_ANDROID` only as `--dart-define`. Although
`EnvConfig.getRevenueCatApiKey()` accepts that define (`env_config.dart:132-151`),
`PurchaseService._revenueCatApiKey` reads `dotenv.maybeGet()` only
(`purchase_service.dart:110-120`) and throws in a release build when the key is
not in `.env`. The Android release artifact can therefore fail during purchase
initialization. The remediation and acceptance criteria are in the companion
plan.

### PR-007 — iOS visual playback native library missing (P1 FAIL)

`pubspec.yaml` declares `media_kit_video` and only
`media_kit_libs_android_video`; the resolved `media_kit_video` 1.2.5 iOS pod
falls back to its Classes/stub path when a compatible iOS native media library
is not supplied. The Dart player surface exists, but native iOS visual playback
is not a production capability. Select and pin the compatible iOS media-kit
library, install pods, archive, and exercise visual playback before release.

### PR-008 — CI analyzer/test gate is currently red (P1 FAIL)

The fresh analyzer command above fails in a CI-covered test and reports two
additional warnings. Because `pr_checks.yaml` runs that exact analyzer command,
the current PR gate cannot be considered healthy. Repair the fake override to
match `DownloadFileStore.destinationFor` (including nullable `mediaType`),
remove the unused import/local, then rerun analysis and the focused/full test
commands.

### iOS release configuration and evidence (P1 FAIL/UNVERIFIED)

`Production.xcconfig` has an empty iOS AdMob app ID and the release validator
fails closed. The release workflow builds Android only; there is no equivalent
iOS release/archive lane or evidence here. iOS RevenueCat/AdMob production
values, signing, archive/install, and device behavior remain unverified.

### Placeholder production identity (P0 release blocker)

Android and iOS still use `com.example...` identifiers. This is a fundamental
submission blocker until the owner supplies the final package/bundle IDs and
matching Firebase/store configuration. It is recorded as a P0 release gate,
not as permission to invent an identity or change it in this audit.

## Current official requirements consulted

These are time-sensitive requirements and must be rechecked at submission:

- Google Play currently lists API 36 for new apps and updates from 2026-08-31
  (existing-app availability remains API 35): [Target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en).
- Google Play Billing PBL7's deadline is 2026-08-31 with an extension to
  2026-11-01; PBL8's deadline is 2027-08-31: [Billing deprecation FAQ](https://developer.android.com/google/play/billing/deprecation-faq).
- Play update enforcement for 16 KB page-size support on API 35+ begins
  2027-02-01: [16 KB page sizes](https://developer.android.com/guide/practices/page-sizes).
- Apple requires apps submitted to App Store Connect to use the iOS/iPadOS 26
  SDK from 2026-04-28: [Apple SDK requirement](https://developer.apple.com/news/?id=ueeok6yw).
- Apple review guidance requires explicit authorization for third-party media
  downloads under guideline 5.2.3: [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).
- UMP consent and privacy options must be exercised in the AdMob Flutter
  integration: [AdMob UMP for Flutter](https://developers.google.com/admob/flutter/privacy).

## Full PRODUCTION domain index (1–58)

| # | Domain | Actual capability mapped | Status | Evidence, boundary, or required follow-up |
|---:|---|---|---|---|
| 1 | Status | Release readiness across all domains | **FAIL** | PR-006/007/008 and iOS/identity gates prevent release. |
| 2 | Release priorities | P0/P1/P2 classification | **FAIL** | P0 identity/evidence holds and confirmed P1 defects remain; unverified is not automatically P0. |
| 3 | Capability discovery | Browser, intake, download, files, player, Vault, monetization, diagnostics, persistence, settings | **PASS** | Inventory above is grounded in `pubspec.yaml`, `main.dart`, feature/services, Android manifest, and iOS plist. |
| 4 | Release gate | Critical journeys, production config, tests, devices, artifacts, security/privacy/store checks | **FAIL** | Required P1 fixes and release evidence are incomplete. |
| 5 | Test strategy | Unit/widget contracts for queue, persistence, Vault, subscriptions, browser, and settings | **FAIL** | Strategy and focused tests exist, but the CI analyzer command currently fails. |
| 6 | Unit testing | Validation, state transitions, persistence codecs/journals, Vault, gates | **UNVERIFIED** | Focused test files exist; fresh suite execution is blocked by PR-008. |
| 7 | Widget/component testing | Browser, Files, Player, Vault, subscription, settings, dialogs | **UNVERIFIED** | Many widget tests exist; no clean full run or mobile rendering evidence. |
| 8 | Integration/journey testing | Browse/paste → preview → queue → publish → Files/Player; purchase/restore | **UNVERIFIED** | End-to-end external sites, stores, and filesystem need release-device runs. |
| 9 | Manual/exploratory QA | Mobile critical journeys and high-risk failures | **BLOCKED** | Current host has no supported Android/iOS device or emulator; iOS needs macOS/Xcode. |
| 10 | Static quality | Dart analysis, warnings, TODO/debug review | **FAIL** | Fresh `dart analyze lib/ test/` has one invalid override and two unused diagnostics. |
| 11 | CI | Flutter setup, dependency resolution, analysis, tests, Android dry-run | **FAIL** | `pr_checks.yaml` invokes the failing analyzer; release-specific lanes are incomplete. |
| 12 | CD/release automation | Android APK/AAB release workflow, signing, artifact upload | **FAIL** | Android workflow has PR-006 key mismatch; no iOS release lane/evidence. |
| 13 | Environments/configuration | dotenv and `--dart-define`, production AdMob/RevenueCat values | **FAIL** | EnvConfig supports defines but PurchaseService does not; iOS production AdMob is blank. |
| 14 | Secrets | CI secrets, signing credentials, public SDK identifiers, logs | **UNVERIFIED** | Secret references are externalized, but account permissions, rotation/history, and release logs were not audited. |
| 15 | Authentication | Signup/login/session/recovery | **N/A** | No app account or user authentication exists; Vault PIN/biometrics are local security controls. |
| 16 | Authorization | Vault authorization guard and paid feature gates | **UNVERIFIED** | Fail-closed local guards and focused contracts exist; device auth, store entitlement, and revoke behavior are not proven. |
| 17 | Backend/cloud | Application API/backend, server auth, rules, backups | **N/A** | No app-owned backend; Firebase telemetry/config is covered in domains 32, 33, and 35. |
| 18 | Database/persistent data | sqflite DAO, migrations, task metadata, playlists, mutation journal | **PASS** | DAO/journal/migration code and focused recovery tests provide deterministic evidence; mobile upgrade execution remains domain 47. |
| 19 | Local storage | Shared preferences, secure storage, temp/cache, Vault files | **UNVERIFIED** | Source and cleanup contracts exist; corruption, backup, storage pressure, and device behavior need runtime evidence. |
| 20 | Networking | Dio transfers, connectivity/Wi-Fi policy, HTTPS WebView requests | **UNVERIFIED** | URL/network policies and bounded queue behavior are implemented; real sites, TLS, offline, and large-transfer runs are absent. |
| 21 | Input/external data | URL parsing, media extraction metadata, filenames, HLS/direct-media filtering | **PASS** | Validators and direct-media policy have focused tests; live hostile/external inputs remain a runtime boundary. |
| 22 | Files/media/storage access | Paths, collisions, atomic staging, MediaStore, extraction, share | **UNVERIFIED** | Collision/journal/atomic contracts exist; actual Android MediaStore, iOS library, low storage, and share targets are unverified. |
| 23 | Permissions | Android media/notifications/foreground/biometric and iOS photos/Face ID | **UNVERIFIED** | Manifest/plist and rationale flows are present; grant/deny/permanent-deny behavior needs supported-device testing. |
| 24 | Platform components | Android activity, services, receivers, providers, PiP, FileProvider | **UNVERIFIED** | Export/lifecycle declarations are source-visible; merged release manifest and device lifecycle are not verified. |
| 25 | Background work | Foreground downloads, WorkManager dependency, wake/Wi-Fi locks | **UNVERIFIED** | Queue/recovery code exists; process death, OEM limits, cancellation, battery, and duplicate work need device evidence. |
| 26 | Notifications/push | Local progress/completion/failure notifications | **UNVERIFIED** | Local notification and permission code exists; there is no push contract and no real delivery/tap test. |
| 27 | Deep links/app links | External URL routing and Android text share intake | **N/A** | No supported deep-link/app-link scheme; share and WebView navigation are covered by domains 24, 28, and 50. |
| 28 | WebView/embedded web | InAppWebView browsing, tabs, navigation policy, cookies, ad blocking | **UNVERIFIED** | Source policies and tab isolation exist; real WebView lifecycle, TLS errors, sessions, and page compatibility need devices. |
| 29 | Camera/microphone/location/sensors | Device capture or location access | **N/A** | No such feature or permission is requested; audio playback is not microphone capture. |
| 30 | Advertising | AdMob banner/interstitial/rewarded plus UMP consent and Pro suppression | **FAIL** | iOS production app ID is blank and release validation fails; Android IDs are injected but live consent/no-fill/device behavior is unverified. |
| 31 | Purchases/payments/subscriptions | RevenueCat purchase, restore, manage, Pro and rewarded pass | **FAIL** | PR-006 makes Android release initialization fail; sandbox purchase/restore/revoke, product setup, billing version, and entitlement recovery are also unverified. Recheck [Billing requirements](https://developer.android.com/google/play/billing/deprecation-faq). |
| 32 | Analytics/attribution | Firebase Analytics and optional diagnostic sharing | **UNVERIFIED** | Opt-in service and privacy copy exist; event schema, consent persistence, production project, and Data Safety declarations lack account/device proof. |
| 33 | Crash/error monitoring | Firebase Crashlytics and non-fatal diagnostics | **UNVERIFIED** | Collection defaults are off and integration exists; release mapping, symbolication, alerts, and real report receipt are unverified. |
| 34 | Logging | `debugPrint`/error logs across download, Vault, ads, Firebase | **UNVERIFIED** | No privileged secret was found in the inspected configuration, but a release log/redaction review was not completed. |
| 35 | Remote config/feature flags | Firebase Remote Config for policy/config defaults | **UNVERIFIED** | Safe local defaults and fetch-after-consent intent exist; production parameters, rollback, and invalid/missing fetch behavior need account evidence. |
| 36 | Reliability/recovery | Queue retries, pause/resume, staging journal, Vault recovery, actionable errors | **UNVERIFIED** | Deterministic recovery contracts exist; process interruption, storage failure, network changes, and external SDK failures need device runs. |
| 37 | Concurrency/races | Single-flight queue actions, generation guards, FIFO playlist/history mutations | **UNVERIFIED** | Focused regression tests/source guards exist, but the current analyzer failure and no device lifecycle run prevent a clean claim. |
| 38 | Performance | WebView tabs, large media, transfer/storage, background battery | **UNVERIFIED** | Performance/memory services exist; no representative-device profiling or sustained transfer evidence. |
| 39 | Accessibility | Semantics, touch targets, text scaling, theme contrast | **UNVERIFIED** | Five-locale large-text/semantic source coverage exists; screen-reader, contrast, and 200% device rendering are not manually verified. |
| 40 | Localization/internationalization | English, Spanish, Hindi, Vietnamese, Chinese generated l10n | **PASS** | Five ARB files and generated localization classes are present (not six); visual overflow/RTL/date-number QA remains unverified under domains 39/41. |
| 41 | Time/date/time zones | History Today/Yesterday/date grouping, subscription periods, timestamps | **UNVERIFIED** | Date grouping and store periods exist; timezone/DST/device-clock behavior has no runtime evidence. |
| 42 | Privacy/data inventory | Clipboard, browsing/cookies, files/Vault, Firebase, AdMob, RevenueCat | **FAIL** | Privacy text and opt-ins exist, but release declarations, provider/account settings, retention/deletion verification, and store submissions are incomplete. |
| 43 | Account lifecycle | Account creation, login, deletion, sync | **N/A** | Product explicitly has no NLTD Studio account; local data controls are covered by domains 19, 42, and 47. |
| 44 | Dependencies/supply chain | Flutter plugins, media-kit, ffmpeg fork, Firebase, ads, RevenueCat | **UNVERIFIED** | Versions are lockfile-resolved; current vulnerability/license/maintenance review and iOS native dependency selection remain open. Do not substitute the retired upstream FFmpeg package for the declared `ffmpeg_kit_flutter_new` fork without review. |
| 45 | Build reproducibility | pubspec lock, Flutter/Dart SDK, Android Gradle, iOS pods/config | **UNVERIFIED** | Lockfile and CI setup exist; exact toolchain pinning, iOS pod resolution, and clean signed artifact reproduction are not evidenced. |
| 46 | App lifecycle | Cold/warm start, background/foreground, termination, restoration | **UNVERIFIED** | Startup cleanup and lifecycle guards exist; supported Android/iOS interruption/relaunch behavior is unverified. |
| 47 | Install/update/reinstall | Fresh install, DAO migrations, persisted preferences/Vault | **UNVERIFIED** | Migration and persistence code/tests exist; real upgrade/reinstall and backup interaction need release artifacts/devices. |
| 48 | Device/OS compatibility | Android minSdk 24/target 36, iOS release target, PiP/media/permissions | **BLOCKED** | Android API 36 source configuration is a static PASS; representative Android/iOS device and macOS/Xcode testing are unavailable. Native 16 KB support remains unverified; see [16 KB guidance](https://developer.android.com/guide/practices/page-sizes). |
| 49 | Backup/restore/sync | Local files/Vault and platform backup implications | **UNVERIFIED** | No cloud sync contract; platform backup inclusion/exclusion and sensitive Vault restore behavior still require explicit product/store verification. |
| 50 | User-generated/external content | User URLs, third-party pages/media, downloads, browser content | **UNVERIFIED** | Copyright confirmation and restricted-domain handling exist (`legal_compliance_service.dart:22-64,138-238`); Apple authorization evidence and live policy behavior remain external gates. |
| 51 | Legal/content/licensing | Terms, privacy, copyright notice, assets/fonts/plugins, service terms | **UNVERIFIED** | Terms/privacy and rights notices are present; font/asset/SDK license inventory and professional/store-policy review are not complete. |
| 52 | Release configuration | IDs, version/build, AdMob/RevenueCat, signing, debug/release flags | **FAIL** | Placeholder Android/iOS IDs, blank iOS AdMob, PR-006, missing iOS lane, and unavailable signing/artifact evidence. |
| 53 | Store readiness | Play/App Store target rules, metadata, declarations, payments, account | **BLOCKED** | Current official rules were consulted, but store accounts, final IDs, signing, metadata, privacy declarations, and submission evidence are unavailable. |
| 54 | Internal/pre-release testing | Release-like APK/AAB/iOS archive, fresh install, critical journeys | **BLOCKED** | No supported mobile test target or iOS/macOS environment is available; Android release is also held by PR-006 and signing/config inputs. |
| 55 | Rollout | Notes, staged rollout, halt/monitoring strategy | **UNVERIFIED** | No production rollout has occurred; staged release and halt plan must be selected after artifact/store readiness. |
| 56 | Rollback/hotfix/incident response | Halt, hotfix, migration/credential compromise response | **UNVERIFIED** | No deployed artifact or operational runbook evidence; define before first staged release. |
| 57 | Post-release | Crash/error/feedback/performance monitoring and review | **N/A** | There is no production release to monitor yet; Firebase and feedback integrations remain pre-release evidence items. |
| 58 | Production audit procedure | Capability discovery, domain mapping, official-source check, prioritized tasks | **PASS** | This document applies all 58 domains, records evidence boundaries, cites current official sources, and produces the focused P0/P1 plan below. |

## Release-gate summary

| Gate | Result | Reason |
|---|---|---|
| P0 implementation defects | No new confirmed defect in this pass | Existing functional P0 implementation closure is not re-opened by inference. |
| P0 identity/release evidence | **BLOCKED** | Final package/bundle IDs and critical core/paid journey evidence are not supplied. |
| P1 implementation defects | **FAIL** | PR-006, PR-007, and PR-008 are confirmed. |
| P1 config/signing/privacy/device evidence | **FAIL/BLOCKED** | iOS production config, signing, declarations, store accounts, and supported devices are missing. |
| Android target API | **PASS (static only)** | `compileSdk` and `targetSdk` are 36; build/device evidence remains unverified. |
| Native 16 KB page-size support | **UNVERIFIED** | Requires release-native artifact inspection/device or approved build evidence. |
| Billing policy compatibility | **UNVERIFIED** | Current policy deadlines are cited above; the resolved RevenueCat SDK/store billing path needs account verification. |

The executable P0/P1 worklist, acceptance criteria, and stop conditions are in
[`docs/plans/2026-09-09-production-p0-p1-tasks.md`](../plans/2026-09-09-production-p0-p1-tasks.md).
