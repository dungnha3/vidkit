# 📥 VidShield: Video Downloader & Vault

[![CI/CD](https://github.com/dmluc/videodowload/actions/workflows/pr_checks.yaml/badge.svg)](https://github.com/dmluc/videodowload/actions)
[![Architecture](https://img.shields.io/badge/Architecture-Pure_Client_Flutter-blue.svg)](https://flutter.dev)

A highly optimized, zero-infrastructure cost, privacy-first Video Downloader application built with **Flutter (Riverpod v3)**. It features an integrated Ad-blocking browser, multi-threaded background downloads, and a highly secure AES-256-GCM encrypted Private Vault.

---

## ✨ Core Features

- **🚀 Smart Video Detection**: Auto-detect videos (MP4, M3U8/HLS, MKV) from web streams.
- **🛡️ AdBlock Browser**: Built-in AdBlock Plus standard engine. Blocks intrusive ads, trackers, and popup windows.
- **🔐 Secure Private Vault**: Local AES-256-GCM encryption with Keystore/Keychain backing. Includes **Real PIN** and **Decoy PIN (Vault Giả)** security system.
- **⚡ Background Download Manager**: True background downloading, auto-retry on network failure, concurrent downloads limit, and missing file auto-purge.
- **🚫 Anti-Spam Ad Spacing**: Enforces a minimum 5-minute persistent interval between interstitial ads to protect app store ratings.
- **📖 Multi-Page Feature Guides**: Interactive walkthrough dialogs for Web Browser, Secret Vault, Audio Converter, and Fast Clipboard Download.
- **🎨 Premium UI/UX**: Micro-animations, dark/light themes, and Haptic feedback.
- **🌐 Multi-lingual (L10n)**: Built-in support for English, Tiếng Việt, Hindi, Spanish, and Chinese (100% UTF-8 compliant).

---

## 🏗️ Architecture (Very Good Ventures Standard)

This project strictly follows the **Very Good Ventures (VGV) Architecture** principles:
- **State Management**: Riverpod v3 (Notifier/AsyncNotifier).
- **Separation of Concerns**: UI, Providers, Services, and Notifiers are strictly decoupled.
- **Automated verification**: static analysis and the test suite are run by CI; current results must be read from the CI badge rather than treated as a permanent claim.
- **Zero Server Infrastructure Fee**: 100% client-side processing with no application server to host ($0/month).
- **CI/CD Pipeline**: GitHub Actions auto-verify `dart analyze`, `flutter test`, and release APK/AAB bundles.

---

## 🛠️ Tech Stack

- **Framework**: Flutter (Stable Channel)
- **State Management**: `flutter_riverpod`
- **Database**: `sqflite` (SQLite)
- **Downloader Engine**: `flutter_downloader`, `dio`
- **In-App Browser**: `flutter_inappwebview`
- **Audio Extraction**: `ffmpeg_kit_flutter_new` (MavenCentral backed)
- **Encryption**: `crypto`, `pointycastle`, `flutter_secure_storage` (AES-256-GCM)
- **Monetization**: `google_mobile_ads` (AdMob)
- **Analytics**: `firebase_analytics`, `firebase_crashlytics`

---

## 🚀 Getting Started

The supported release targets are Android and iOS. Desktop and web folders are retained for Flutter tooling and development experiments, but are not production-supported targets.

### Production release configuration

Release builds fail closed when signing or production identifiers are missing. Configure the Android keystore in `android/key.properties`, set `ADMOB_APP_ID_ANDROID`, and pass the platform AdMob unit IDs plus `REVENUECAT_API_KEY_ANDROID` using `--dart-define`. GitHub releases additionally require the matching repository secrets and `ANDROID_CERT_SHA256` for certificate verification. Development builds continue to use Google's documented test ad identifiers.

Large UI entry points are split into Dart library parts: `MainShell`, browser tab orchestration, settings presentation helpers, download items, and file actions. Their public routes and providers remain exposed through the original entry files.

### Prerequisites
- Flutter SDK (stable channel)
- Java 17+ (for Android Build)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/dmluc/videodowload.git
   cd videodowload/video_downloader_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run Static Analysis**
   ```bash
   dart analyze lib/ test/
   ```

4. **Run the VGV Test Suite**
   ```bash
   flutter test
   ```

5. **Run the App**
   ```bash
   flutter run
   ```

---

## 📄 License & Privacy

VidShield operates 100% client-side. See [PRIVACY_POLICY.md](PRIVACY_POLICY.md) for privacy details.
