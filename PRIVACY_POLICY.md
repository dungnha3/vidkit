# Privacy Policy — Video Downloader

**Last updated:** July 19, 2026

This privacy policy governs your use of the software application **Video Downloader** ("Application", "we", "our") for mobile devices, which was created by the developer. The Application is a media downloader utility featuring a secure local vault, a private browser, and an ad blocker.

---

## 1. User Account & Registration

The Application does **NOT** require any user accounts, registrations, or logins. You can use all functions of the Application without providing any email address, username, phone number, or personal credentials.

---

## 2. Information Collection and Use

### 2.1. Personally Identifiable Information (PII)
We do **NOT** collect, store, or transmit any Personally Identifiable Information (PII) such as names, phone numbers, email addresses, or location data. 

### 2.2. Locally Stored Data (Offline Only)
The Application stores the following data locally on your device in a secure SQLite database and device directory. This data **NEVER** leaves your device and is not sent to any developer servers:
- **Browsing History:** Websites you visit within the Application.
- **Bookmarks:** Bookmarked URLs for easy access.
- **Downloaded Media Files:** Stored in your device's local storage.
- **Secure Vault Files:** Videos added to the vault are protected locally with AES-256 encryption.

### 2.3. Analytics & Diagnostics (Anonymized Third-Party SDKs)
To monitor application stability and improve features, the Application utilizes standard Google Firebase SDKs. These SDKs may collect anonymous technical identifiers (like anonymous installation IDs, device model, and OS version):
- **Firebase Crashlytics:** Collects anonymized stack traces and crash details to help us debug application errors.
- **Firebase Analytics:** Collects aggregate, anonymized usage statistics (e.g., button clicks, download triggers, active user counts).
- **Firebase App Check:** Verifies that requests come from authentic versions of our Application to prevent abuse.

For more details, please refer to the [Google Firebase Privacy & Security Policies](https://firebase.google.com/support/privacy).

---

## 3. Advertising

The Application includes third-party advertisements served by **Google AdMob (Google Mobile Ads SDK)**. AdMob may collect and use device identifier information (such as the Advertising ID) to show relevant ads. You can manage your ad personalization settings in your Android device's Google settings menu.

Review Google's practices at: [Google Advertising Policy](https://policies.google.com/technologies/ads).

---

## 4. Permissions Required by the Application

To perform its tasks, the Application requests the following system permissions:
- **INTERNET (`android.permission.INTERNET`):** Required to load websites in the built-in browser and download selected files.
- **FOREGROUND SERVICE (`android.permission.FOREGROUND_SERVICE`):** Required to run background downloads, preventing the system from interrupting your active tasks when you lock your screen.
- **POST NOTIFICATIONS (`android.permission.POST_NOTIFICATIONS`):** Required on Android 13+ to display current download progress notifications in the status bar.
- **READ MEDIA VIDEO (`android.permission.READ_MEDIA_VIDEO`):** Required on Android 13+ to browse and play downloaded videos offline.
- **READ/WRITE EXTERNAL STORAGE:** Required on older Android versions (12 and below) to save downloaded media files to your device's shared directory.

---

## 5. Security & Encryption

We are committed to securing your data. All media downloads in the Application use encrypted HTTPS connections. For vault storage, files are protected using local **AES-256 encryption** with keys secured inside the **Android Keystore**, ensuring that even if someone accesses your device files, they cannot open the vault files without your PIN.

---

## 6. Children's Privacy

We do not use the Application to knowingly solicit data from or market to children under the age of 13. If a parent or guardian becomes aware that his or her child has provided us with information without their consent, he or she should contact us immediately.

---

## 7. Data Deletion Instructions

Because all of your history, bookmarks, and downloads are stored locally, you have total control over your data:
- To delete your history or bookmarks: Clear them inside the Application settings.
- To delete all data completely: Open your device's **Settings > Apps > Video Downloader > Storage** and select **Clear Data** (or uninstall the Application). This will permanently delete all history, configurations, and secure vault files.

---

## 8. Compliance (GDPR & CCPA)

The Application is fully compliant with the General Data Protection Regulation (GDPR) and California Consumer Privacy Act (CCPA) because:
- No personal data is harvested or processed on external developer databases.
- Users hold 100% ownership and deletion rights over their local storage files.

---

## 9. Contact Us

If you have any questions regarding privacy while using the Application, please contact the developer via the official repository link:
[https://github.com/dungnha3/videodowload](https://github.com/dungnha3/videodowload)
