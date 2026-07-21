// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Video Downloader';

  @override
  String get navBrowser => 'Browser';

  @override
  String get navDownloads => 'Downloads';

  @override
  String get navVault => 'Vault';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get downloadsEmpty => 'No videos downloaded';

  @override
  String get downloadsPaused => 'Paused';

  @override
  String get downloadsCompleted => 'Completed';

  @override
  String get downloadsFailed => 'Failed';

  @override
  String get actionResume => 'Resume';

  @override
  String get actionPause => 'Pause';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionCopyLink => 'Copy Link';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get vaultPinPrompt => 'Enter PIN';

  @override
  String get vaultSetupPin => 'Setup new PIN';

  @override
  String get vaultConfirmPin => 'Confirm PIN';

  @override
  String get vaultWrongPin => 'Incorrect PIN';

  @override
  String get browserSearchHint => 'Enter URL or search...';

  @override
  String get browserAdblockTitle => 'Adblocker';

  @override
  String get browserAdblockDesc => 'Block ads and trackers on websites';

  @override
  String get clipboardTitle => 'Clipboard';

  @override
  String get clipboardSub => 'Download copied link';

  @override
  String get pauseAll => 'Pause All';

  @override
  String get resumeAll => 'Resume All';

  @override
  String queuedTasks(int count) {
    return '$count tasks queued';
  }

  @override
  String get vaultTitle => 'Vault';

  @override
  String get vaultLocked => 'Locked';

  @override
  String get vaultUnlockPrompt => 'Enter PIN to unlock';

  @override
  String get browserHome => 'Home';

  @override
  String get browserBookmarks => 'Bookmarks';

  @override
  String get browserHistory => 'History';

  @override
  String get vaultDecrypting => 'Decrypting securely...';

  @override
  String vaultDecryptError(String error) {
    return 'Secure file playback error: $error';
  }

  @override
  String get actionDeletePermanently => 'Delete Permanently';

  @override
  String get vaultDeleteConfirmMsg =>
      'Are you sure you want to permanently delete this file from the vault?';

  @override
  String vaultRestoreError(String error) {
    return 'Restore error: $error';
  }

  @override
  String get vaultEmpty => 'Vault is empty';

  @override
  String get vaultEmptySub => 'Secured videos will appear here';

  @override
  String get actionRestore => 'Restore';
}
