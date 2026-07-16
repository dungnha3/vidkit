# Privacy Policy — VideoDowload

**Last updated:** 2026-07-16

## 1. Introduction

VideoDowload ("we", "our", "the app") is an Android application that allows users to browse websites and download media files they have legitimate access to. This privacy policy explains how the app handles user data.

## 2. Data Collection

### 2.1. What We Collect

| Data | Collected? | Purpose |
|:---|:---:|:---|
| Personal information (name, email, phone) | ❌ | Not collected |
| Account credentials | ❌ | No account system |
| Browsing history | ⚠️ | Stored locally in SQLite for convenience (not sent to servers) |
| Downloaded media URLs | ⚠️ | Stored locally in SQLite to manage download progress |
| Device identifiers | ⚠️ | Firebase Crashlytics uses Android IDs for crash reporting (anonymized) |
| Crash logs | ✅ | Firebase Crashlytics collects crash data to improve stability |
| Usage analytics | ✅ | Firebase Analytics collects anonymized usage data |

### 2.2. No Account System

The app does **not** require user registration, login, or any form of authentication. No personal data is transmitted to our servers for user management.

## 3. Network & Data Transmission

### 3.1. WebView Browser

The app includes a WebView-based browser. When you visit websites within the app, those websites may set cookies or collect data according to their own privacy policies. The app does **not** inject tracking code, read your cookies, or send browsing data to any third party beyond the website you intentionally visit.

### 3.2. Backend Service (Optional)

The app may optionally contact a backend service **only** when automatic media extraction fails and you explicitly initiate a download. The backend receives:

- The URL of the page you are on (only when you press the download button)
- No cookies, personal identifiers, or account tokens

### 3.3. Firebase Services

The app integrates Firebase (Google) for:

- **Crashlytics:** Crash and error reporting. Data is anonymized.
- **App Check:** Verifies the app integrity to prevent abuse.
- **Analytics:** Aggregated, anonymized usage statistics.

Firebase's data handling is governed by [Google's Privacy Policy](https://policies.google.com/privacy).

## 4. Local Storage

### 4.1. SQLite Database

The app stores download history and browsing history locally in an SQLite database on your device. This data never leaves your device.

### 4.2. Downloaded Files

Media files you download are saved to your device's `Downloads/VideoDownload` folder via the MediaStore API. These files remain under your full control and can be deleted at any time through the app or your device's file manager.

## 5. Permissions

| Permission | Purpose | Required? |
|:---|:---|:---:|
| `INTERNET` | WebView browsing and API calls | ✅ Yes |
| `FOREGROUND_SERVICE` | Download in background | ✅ Yes |
| `POST_NOTIFICATIONS` | Download progress notifications | ✅ Yes (Android 13+) |
| `READ_MEDIA_VIDEO` | Browse downloaded files | ✅ Yes (Android 13+) |
| `READ_EXTERNAL_STORAGE` | Legacy file browsing | ⚠️ Android 12 and below only |
| `WRITE_EXTERNAL_STORAGE` | Legacy file saving | ⚠️ Android 9 and below only |

The app **does not** request `MANAGE_EXTERNAL_STORAGE` or full device storage access.

## 6. Third-Party Services

| Service | Purpose | Data shared |
|:---|:---|:---|
| Firebase (Google) | Crash reporting, app integrity, analytics | Anonymized crash data, device info |
| Website you visit | Content browsing | Per the website's own policy |
| Backend server (optional) | Media URL extraction | Page URL you submit |

## 7. Data Security

- All network communication uses HTTPS.
- Cookies and authentication headers are never logged or stored persistently.
- Backend servers do not log full URLs, cookies, or tokens.

## 8. Children's Privacy

The app is not directed at children under 13. We do not knowingly collect data from children.

## 9. Your Rights

Since no personal data is collected by us:
- You can delete all local data by clearing the app's storage in Android Settings.
- Your downloaded files can be deleted individually via the app or file manager.
- To opt out of Firebase Analytics, disable "Analytics" in device settings or use the `FirebaseAnalytics.setAnalyticsCollectionEnabled(false)` API.

## 10. Changes to This Policy

We may update this policy. Changes will be reflected on this page.

## 11. Contact

For questions about this policy, please contact the developer through the GitHub repository:

[https://github.com/dungnha3/videodowload](https://github.com/dungnha3/videodowload)

---

## 📋 Data Safety — Google Play Declaration

When submitting to Google Play Console, use the following table for the **Data Safety** section:

### Data Collected

| Data type | Collected | Shared | Ephemeral | Purpose |
|:---|:---:|:---:|:---:|:---|
| **Crash logs** | Yes | No | No | Analytics, Fraud prevention (Firebase) |
| **Diagnostics** | Yes | No | No | Analytics (Firebase) |
| **App interactions** | Yes | No | Yes | Analytics (Firebase) |
| **Device ID** | Yes | No | No | Analytics, Fraud prevention (Firebase) |
| **Web browsing history** | Yes (local only) | No | No | App functionality (user convenience) |
| **Files & media** | Yes (local only) | No | No | App functionality (downloaded files) |

### Data NOT Collected

- Personal info (name, email, phone, address)
- Financial info
- Health & fitness
- Messages
- Photos & videos (beyond what user downloads)
- Audio files
- Contacts
- Calendar
- Location
- App activity (beyond basic interactions)
- Device ID for purposes beyond analytics and anti-fraud

### Security Practices

- **Data in transit:** Encrypted (HTTPS)
- **Data deletion:** User can delete all local data via Android Settings > Apps > VideoDowload > Storage > Clear data
- **Account:** No account required
