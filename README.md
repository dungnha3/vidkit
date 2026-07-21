# 📥 VidShield: Video Downloader & Vault

[![CI/CD](https://github.com/dmluc/videodowload/actions/workflows/pr_checks.yaml/badge.svg)](https://github.com/dmluc/videodowload/actions)
[![Coverage](https://codecov.io/gh/dmluc/videodowload/branch/main/graph/badge.svg)](https://codecov.io/gh/dmluc/videodowload)

A highly optimized, privacy-first Video Downloader application built with **Flutter (Riverpod v3)**. It features an integrated Ad-blocking browser, background downloads, and a highly secure AES-256 encrypted Private Vault.

## ✨ Core Features

- **🚀 Smart Video Detection**: Auto-detect videos (MP4, M3U8/HLS, MKV) from websites.
- **🛡️ AdBlock Browser**: Built-in AdBlock Plus standard engine. Blocks intrusive ads, trackers, and popup windows for a seamless browsing experience.
- **🔐 Secure Private Vault**: AES-256 encryption. Keep your downloaded media hidden with a secure PIN lock.
- **⚡ Background Download Manager**: True background downloading, auto-retry on failure, concurrent downloads limit, and speed capping.
- **🎨 Premium UI/UX**: Fluid micro-animations, customizable dark/light themes, and Haptic feedback.
- **🌐 Multi-lingual**: Built-in support for English, Vietnamese, Hindi, Spanish, and Chinese.

---

## 🏗 Architecture (Very Good Ventures Standard)

This project strictly follows the **VGV Architecture** principles:
- **State Management**: Riverpod v3 (Notifier/AsyncNotifier).
- **Separation of Concerns**: UI, Providers, Services, and DAOs are strictly decoupled.
- **Test-Driven**: 100% Code Coverage on core business logic (Monetization, Vault, AdBlock, Features Gate).
- **CI/CD Strict Checks**: GitHub Actions block any PR that has formatting issues, analyzer warnings, or failing tests.

---

## 🛠️ Tech Stack

- **Framework**: Flutter 3.19.0+
- **State Management**: `flutter_riverpod`
- **Database**: `sqflite` (SQLite)
- **Downloader Engine**: `flutter_downloader`
- **In-App Browser**: `flutter_inappwebview`
- **Encryption**: `crypto`, `encrypt` (AES-256)
- **Monetization**: `google_mobile_ads`
- **Analytics**: `firebase_analytics`

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (stable channel)
- Java 17+ (for Android Build)
- Node 22+ (for Backend Extractors)

### Installation
1. **Clone the repository**
   ```bash
   git clone https://github.com/dmluc/videodowload.git
   cd videodowload/video_downloader_app
   ```

2. **Setup environment**
   - Copy `.env.example` to `.env` and fill in your AdMob & Firebase credentials.

3. **Install dependencies & Generate Code**
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run the App**
   ```bash
   flutter run
   ```

---

## 🧪 Testing

We take testing seriously. The business logic is 100% covered.

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Format and analyze code
dart format .
flutter analyze
```

---

## 📝 License
Copyright © 2026. All Rights Reserved.
