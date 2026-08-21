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
  String get navBrowser => 'Home';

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

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingTermsAgree => 'I agree to the ';

  @override
  String get onboardingTerms => 'Terms of Service';

  @override
  String get onboardingPrivacy => 'Privacy Policy';

  @override
  String get onboardingAgreePrompt =>
      'Please agree to the Terms of Service to continue';

  @override
  String get onboardingStartTrial => 'Try Pro 3 Days Free';

  @override
  String get onboardingContinueFree => 'Continue with Free Version';

  @override
  String get onboardingTrialActive =>
      'Activated 3 days Pro trial! Enjoy all premium features.';

  @override
  String get onboardingFreeVsProTitle => 'Choose Your Plan';

  @override
  String get onboardingFeatureNoAds => 'No Ads';

  @override
  String get onboardingFeature4K => '4K & HD Downloads';

  @override
  String get onboardingFeatureVault => 'Secure Vault';

  @override
  String get onboardingFeatureTabs => 'Unlimited Browser Tabs';

  @override
  String get onboardingFeatureFree => 'Free Plan';

  @override
  String get onboardingFeaturePro => 'Pro Plan';

  @override
  String get onboardingFeatureAdUnlock => '24h via Ad Unlock';

  @override
  String get onboardingFeatureUnlimited => 'Unlimited';

  @override
  String get onboardingFeatureLimit3 => 'Max 3 tabs';

  @override
  String get onboardingFeatureStandard => 'Standard Quality';

  @override
  String get slide1Title => 'Smart Web Browsing';

  @override
  String get slide1Desc =>
      'Search and explore your favorite websites with a safe, built-in browser.';

  @override
  String get slide2Title => 'Auto-Detect Video Streams';

  @override
  String get slide2Desc =>
      'Simply play a video, and the app will immediately capture the download link.';

  @override
  String get slide3Title => 'High Quality & Secure';

  @override
  String get slide3Desc =>
      'Choose download resolution and keep videos encrypted in the Secure Vault.';

  @override
  String get splashSubtitle => 'BROWSE Â· SAVE Â· ORGANIZE';

  @override
  String get tabSuspendedTitle => 'Tab paused to save memory';

  @override
  String get tabSuspendedDesc => 'Tap to automatically reload page';

  @override
  String get tabReloadAction => 'Reload page';

  @override
  String get feedbackTitle => 'Feedback';

  @override
  String get feedbackSuccess =>
      'Thank you for your feedback! We will review and improve as soon as possible.';

  @override
  String get downloadsProTip =>
      'Tip: Upgrade to Pro to boost download speed up to 8x!';

  @override
  String get downloadsEmptyDesc =>
      'Videos you download from the browser will appear and be managed here.';

  @override
  String get downloadsActive => 'DOWNLOADING';

  @override
  String get downloadsDoneTitle => 'COMPLETED';

  @override
  String get downloadsWaitingMax => 'Waiting... (Max 3 concurrent downloads)';

  @override
  String get downloadsStarting => 'Starting...';

  @override
  String get downloadsSpeedPrefix => 'Speed: ';

  @override
  String get legalNoYtTitle => 'YouTube Not Supported';

  @override
  String get legalNoYtDesc =>
      'Due to Google Terms of Service and Play Store policies, downloading from YouTube is not supported.';

  @override
  String get legalGotIt => 'I Understand';

  @override
  String get legalCopyrightTitle => 'Copyright Confirmation';

  @override
  String get legalCopyrightDesc =>
      'This app only supports downloading video resources you legally own or for non-commercial purposes. You are solely responsible if you use the app to download copyrighted content.\\n\\nPress \" Agree\\';

  @override
  String get legalDecline => 'Decline';

  @override
  String get legalAgree => 'Agree';

  @override
  String get diagnosticsConsentTitle => 'Share diagnostic data';

  @override
  String get diagnosticsConsentSubtitle =>
      'Optional; you can change this in Settings.';

  @override
  String get operationFailed =>
      'The operation could not be completed. Please try again.';

  @override
  String get contentLoadFailed => 'Content could not be loaded.';

  @override
  String get vaultPlaybackFailed => 'The secure file could not be opened.';

  @override
  String get vaultRestoreFailed => 'The file could not be restored.';

  @override
  String get fileMoveFailed => 'The file could not be moved.';

  @override
  String get fileRenameFailed => 'The file could not be renamed.';

  @override
  String get fileDeleteFailed => 'The file could not be deleted.';

  @override
  String get cacheCleanupFailed => 'The cache could not be cleared.';
}
