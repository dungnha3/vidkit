<div align="center">

<img src="video_downloader_app/assets/logo.svg" width="84" alt="VidKit logo" />

# VidKit

**Privacy-first mobile browser, multi-threaded media downloader, local media toolkit & encrypted vault built with Flutter and Riverpod v3.**

[![CI/CD](https://github.com/dungnha3/vidkit/actions/workflows/pr_checks.yaml/badge.svg)](https://github.com/dungnha3/vidkit/actions)
[![Dart](https://img.shields.io/badge/Dart-%5E3.12.2-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Flutter](https://img.shields.io/badge/Flutter-3.44.6-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![State Management](https://img.shields.io/badge/Riverpod-v3-2D8CFF)](https://riverpod.dev)
[![Tests](https://img.shields.io/badge/Tests-671_passing-2EA043)](#quality--localization)
[![Locales](https://img.shields.io/badge/Locales-5_languages-6F42C1)](#quality--localization)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

</div>

---

## Overview

**VidKit** is an offline-capable, on-device media toolkit for Android and iOS. It combines an ad-blocking in-app browser with a crash-safe multi-threaded download manager, local audio/video playback, and an AES-256-GCM encrypted Private Vault — without operating any application backend for user media or vault storage.

Websites visited in the browser, app stores, and third-party SDKs communicate directly only as needed for their features.

---

## Engineering Highlights

- **Multi-Threaded HTTP Range Download Engine**
  - Chunked concurrent downloading via `dio` with Byte-Range partitioning, pause/resume recovery, and foreground execution backed by `flutter_foreground_task`.
  - Durable SQLite (`sqflite`) task persistence with schema migrations (v7), background storage fallbacks, and orphan file/notification lifecycle synchronization.
- **Crash-Safe File Mutation Journal**
  - `FileMutationCoordinator` backed by `SqliteFileMutationJournal` persists intent and commit state before propagating renames, deletions, and vault transfers across SQLite, playlists, Android `MediaStore`, and `.thumbnails` cleanup.
  - Incomplete mutations recover safely on startup or user retry without duplicating filesystem operations.
- **Zero-Knowledge On-Device Private Vault**
  - Encrypts media files locally using **AES-256-GCM** (`pointycastle`) with **PBKDF2** key derivation executed in background isolates and master secrets stored via `flutter_secure_storage`.
  - Supports Biometric unlock (`local_auth`), **Real PIN + Decoy PIN** modes, lockout protection, and Android `FLAG_SECURE` screen-capture blocking on native `Window`.
- **Built-In AdBlock Browser & Stream Detector**
  - Powered by `flutter_inappwebview` with `AdBlockManager` supporting EasyList-style domain (`||domain^`), subdomain, path, and exception (`@@||`) rules, popup blocking, and multi-tab management.
  - Automatically detects MP4, HLS (M3U8), and MKV media streams during browsing or via shared URLs/clipboard.
- **Media Player & Local Audio Extraction**
  - Hardware-accelerated video & playlist playback via `media_kit` + `audio_service`, Picture-in-Picture (`MainActivity.kt`), and on-device MP3 audio extraction using `ffmpeg_kit_flutter_new_audio` / native Android `MediaExtractor`.

### Quality & Localization

- **671 automated unit & widget tests** passing under `flutter test` with strict `flutter analyze` (0 issues).
- Automated GitHub Actions workflow ([`.github/workflows/pr_checks.yaml`](.github/workflows/pr_checks.yaml)) running `dart analyze`, `flutter analyze`, `flutter test --coverage`, bundled font license verification, and Gradle dry-run checks.
- Full localization across **5 languages**: English (`en`), Vietnamese (`vi`), Spanish (`es`), Chinese (`zh`), and Hindi (`hi`).

---

## Architecture

```mermaid
flowchart TD
    UI["Feature UI Layer<br/>(Browser · Downloads · Player · Vault · Settings)"]
    State["Riverpod v3 State<br/>(Notifiers & AsyncNotifiers)"]
    Domain["Domain Services<br/>(DownloadEngine · AdBlockManager · FileMutationCoordinator · VaultService · AudioExtractor)"]
    Storage["Local Persistence & Security<br/>(SQLite v7 · Secure Storage · AES-256-GCM Vault · Cache)"]
    Native["Android Native Bridge (MainActivity.kt)<br/>(MediaStore Publication · PiP · FLAG_SECURE · Targeted Share · MediaExtractor)"]

    UI --> State
    State --> Domain
    Domain --> Storage
    Domain --> Native
```

---

## Project Structure

```text
video_downloader_app/
├── lib/
│   ├── config/          # Environment & release build configuration
│   ├── core/            # Platform utilities & app-wide Riverpod providers (locale, theme, storage)
│   ├── features/
│   │   ├── browser/     # In-app WebView, AdBlock, tabs, bookmarks, history
│   │   ├── downloads/   # Multi-thread download engine, queue, file library, quality picker
│   │   ├── onboarding/  # Splash screen, onboarding flow, permission prompts
│   │   ├── player/      # Video/audio player, playlists, background audio service
│   │   ├── security/    # Private Vault, Real/Decoy PIN, biometrics, vault settings
│   │   └── settings/    # App preferences, feature guides, subscription, legal screens
│   ├── l10n/            # ARB localization resources (en, vi, es, zh, hi) & generated delegates
│   ├── models/          # Shared data models
│   ├── services/        # SQLite DAO, mutation journal, crypto, thumbnails, analytics, ads
│   ├── theme/           # Light/dark Material 3 themes & design tokens
│   └── widgets/         # Reusable UI components
├── android/app/src/main/kotlin/com/nltdstudio/vidkit/
│   └── MainActivity.kt  # Scoped MediaStore publishing, PiP, FLAG_SECURE, share & audio bridges
└── test/                # 671 unit & widget tests
```

---

## Tech Stack

| Layer | Technologies |
| --- | --- |
| **Framework & Language** | Flutter (3.44.6), Dart (`^3.12.2`), Kotlin |
| **State Management** | `flutter_riverpod` (v3 `Notifier` / `AsyncNotifier`) |
| **Networking & Downloads** | `dio`, `connectivity_plus`, `flutter_foreground_task`, `flutter_local_notifications` |
| **Persistence** | `sqflite`, `shared_preferences`, `path_provider` |
| **Security & Crypto** | `pointycastle` (AES-256-GCM, PBKDF2), `crypto`, `flutter_secure_storage`, `local_auth` |
| **Browser & Media** | `flutter_inappwebview`, `media_kit`, `media_kit_video`, `audio_service`, `ffmpeg_kit_flutter_new_audio`, `video_thumbnail`, `photo_manager` |
| **Telemetry & Monetization** | `firebase_core`, `firebase_analytics`, `firebase_crashlytics`, `firebase_app_check`, `firebase_remote_config`, `google_mobile_ads`, `purchases_flutter` |
| **Testing & CI** | `flutter_test`, `mocktail`, `mockito`, `sqflite_common_ffi`, GitHub Actions |

---

## Getting Started

> Supported production targets are **Android** and **iOS**.

### Prerequisites

- Flutter SDK (stable channel, Dart `^3.12.2`)
- Java 17+ (for Android builds)

### Local Setup

```bash
git clone https://github.com/dungnha3/vidkit.git
cd vidkit/video_downloader_app
flutter pub get
flutter analyze
flutter test
flutter run
```

### Release Hardening

Release builds are configured to **fail closed** when signing credentials or production SDK identifiers are absent:

- Provide Android release signing credentials in `android/key.properties`.
- Supply production AdMob and RevenueCat identifiers via `--dart-define` (`ADMOB_APP_ID_ANDROID`, AdMob unit IDs, `REVENUECAT_API_KEY_ANDROID`).
- GitHub Actions release builds additionally validate `ANDROID_CERT_SHA256` and repository secrets; development builds automatically use Google's documented test ad IDs.

---

## Documentation & Legal

- [Project Architecture & Engineering Ledger (`PROJECT.md`)](PROJECT.md)
- [Design System & UX Specification (`DESIGN.md`)](DESIGN.md)
- [Production Readiness & Release Checklist (`PRODUCTION.md`)](PRODUCTION.md)
- [Privacy Policy (`PRIVACY_POLICY.md`)](PRIVACY_POLICY.md)
- [Terms of Use (`TERMS_OF_USE.md`)](TERMS_OF_USE.md)
- [License (`LICENSE`)](LICENSE)
