# 📥 VidKit - Video Downloader & Tool

[![CI/CD](https://github.com/dmluc/videodowload/actions/workflows/pr_checks.yaml/badge.svg)](https://github.com/dmluc/videodowload/actions)
[![Architecture](https://img.shields.io/badge/Architecture-On_Device_Core-blue.svg)](https://flutter.dev)

A privacy-focused Video Downloader application built with **Flutter (Riverpod v3)**. Core media and Vault processing runs on-device, while websites, stores, and third-party SDKs communicate as needed. It features an integrated Ad-blocking browser, multi-threaded background downloads, and an AES-256-GCM encrypted Private Vault.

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

## 🏗️ Architecture

The application uses a feature-oriented Flutter architecture with on-device core media and Vault processing:
- **State Management**: Riverpod v3 (Notifier/AsyncNotifier).
- **Separation of Concerns**: UI, providers, services, and notifiers have distinct responsibilities.
- **Automated verification**: static analysis and the test suite are run by CI; current results must be read from the CI badge rather than treated as a permanent claim.
- **No NLTD Studio App Server**: NLTD Studio operates no application backend for core media or Vault processing. Websites, app stores, and third-party SDK providers still process the network requests and data needed for their features.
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

3. **Run static analysis**
   ```bash
   dart analyze lib/ test/
   ```

4. **Run the test suite**
   ```bash
   flutter test
   ```

5. **Run the App**
   ```bash
   flutter run
   ```

---

## 📄 Legal and project status

Core downloads and Vault storage are handled on-device, while websites and
third-party SDKs process data as described in the
[Privacy Policy](PRIVACY_POLICY.md). Use of VidKit is governed by the
[Terms of Use](TERMS_OF_USE.md). See
[docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md) for verified progress,
remaining work, and known limitations.
