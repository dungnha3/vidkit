# Privacy Policy

**Last Updated:** August 21, 2026

**NLTD Studio** (the "Publisher", "we," "our," or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application, **VidShield: Video Downloader & Vault** (the "App").

## 1. Information We Collect

### A. Personal Data & Pure Client-Side Architecture
Core downloading and Vault storage run locally. Some optional SDK-backed features described below communicate with their providers; the App does not operate its own application server.

### B. Usage Data & Analytics (Firebase)
With your optional consent, we use **Google Firebase Analytics** and **Firebase Crashlytics**. Collection is disabled until consent is granted and can be disabled later in Settings. Depending on the SDK and platform, transmitted diagnostics may include:
- Device hardware specifications (OS version, screen density, device model)
- Application crash stack traces and performance benchmarks
- Aggregated feature usage frequency (e.g., number of downloads completed)

The consent choice is stored locally. Disabling collection stops future collection through these SDKs; provider-side retention of data already sent is governed by Google's policies.
Firebase Remote Config uses local defaults until diagnostic consent is granted; only then may it contact Firebase to retrieve updated feature configuration.

### C. Advertising Data (Google AdMob)
The App uses **Google AdMob** to display non-intrusive advertisements. 
- AdMob may collect device advertising IDs to serve relevant ads.
- **Anti-Spam Spacing:** The App strictly enforces a minimum 5-minute persistent interval between interstitial ads to ensure a smooth, non-intrusive experience.
- You can opt out of personalized advertising anytime in your device settings ("Opt out of Ads Personalization" on Android).

Purchases and subscriptions are processed through the platform store and RevenueCat. These providers may process purchase identifiers, product and entitlement state, and device/app metadata needed to validate purchases. The App does not receive full payment-card details.

## 2. Device Permissions Requested

To provide its core functionality, the App requests the following device permissions:
- **Storage & Media Access:** To save downloaded video/audio files to your device gallery and encrypt/decrypt private files inside the Vault.
- **Network & Internet Access:** To load websites in the built-in browser, detect media streams, and process background downloads.
- **Biometric Authentication (Optional):** To allow fingerprint or Face ID unlocking of your Private Vault. Biometric data stays exclusively inside the hardware Secure Enclave and is never accessed by the App.
- **Clipboard (Optional):** If clipboard detection is enabled, clipboard text is read locally to identify downloadable links. It is not uploaded by the App as analytics content.

## 3. The Private Vault & AES-256 Encryption Security

Our App includes a high-security **Private Vault** with dual-layer PIN protection:
- **Local AES-256-GCM Encryption:** Files moved into the Vault are encrypted locally using AES-256-GCM encryption backed by hardware Android Keystore / iOS Keychain.
- **Real PIN vs. Decoy PIN (Vault Giả):** Entering your Real PIN opens your true encrypted files. Entering a Decoy PIN opens an empty, decoy vault interface to prevent forced disclosure.
- **No Cloud Backup:** We do not back up or transmit your Vault files or PIN code to any external servers. If you lose your PIN or uninstall the App without un-vaulting your files, vaulted content cannot be recovered by us.
- **Retention:** Vault files remain until you remove or un-vault them; local settings and browser data remain until cleared in the App or by deleting App data. Temporary download/decryption files are removed during cleanup, though operating-system backups or forensic recovery may have separate behavior.

## 4. Built-in Browser & AdBlock Protection

The App features an integrated browser with built-in AdBlock Plus rule matching:
- **Zero Server Tracking:** Your browsing history, search queries, and bookmarks remain stored strictly on your local device.
- **Local Storage Purge:** Clearing browsing history or app data permanently deletes all cached web data.

## 5. Children's Privacy

The App is intended for a general audience (12+). We do not knowingly collect personal information from children under the age of 13.

## 6. Changes to This Privacy Policy

We may update this Privacy Policy from time to time to reflect app updates. Any modifications will be updated with a new "Last Updated" date at the top of this document.

## 7. Contact Us

If you have any questions or feedback regarding this Privacy Policy, please contact us at: **support@nltdstudio.com**.
