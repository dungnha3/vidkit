// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get fileMutationRecoveryPending =>
      'A file change needs recovery. Retry will only repair saved lists, not repeat the file operation. If this message remains, the interrupted result could not be confirmed; check your files before trying again.';

  @override
  String get appTitle => 'VidKit - Video Downloader & Tool';

  @override
  String get navBrowser => 'Home';

  @override
  String get navDownloads => 'Downloads';

  @override
  String get navFiles => 'Library';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsHelpAboutSection => 'Help & about';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsChooseLanguage => 'Choose language';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageEs => 'Español';

  @override
  String get settingsLanguageZh => '中文';

  @override
  String get settingsLanguageHi => 'हिन्दी';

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
  String get actionRetry => 'Try again';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionSave => 'Save';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionCopyLink => 'Copy Link';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystemDescription =>
      'Follow your device appearance automatically';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get vaultSetupPin => 'Setup new PIN';

  @override
  String get browserSearchHint => 'Enter URL or search...';

  @override
  String get browserSearchSuggestionsEmpty => 'Type to search…';

  @override
  String browserSuggestionAction(String suggestion) {
    return 'Search for or open $suggestion';
  }

  @override
  String get browserDetectedMediaAction => 'Download detected video';

  @override
  String get browserBackAction => 'Back';

  @override
  String get browserAddressBarLabel => 'Address and search';

  @override
  String browserOpenTabsAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Open $count tabs',
      one: 'Open 1 tab',
      zero: 'Open 0 tabs',
    );
    return '$_temp0';
  }

  @override
  String browserRunningDownloadsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads in progress',
      one: '1 download in progress',
    );
    return '$_temp0';
  }

  @override
  String get browserMenuAction => 'Open browser menu';

  @override
  String get browserHistoryAction => 'History';

  @override
  String get browserAddBookmarkAction => 'Add bookmark';

  @override
  String get browserBookmarkNameLabel => 'Name';

  @override
  String get browserBookmarkFolderLabel => 'Folder';

  @override
  String get browserBookmarkRootFolder => 'Root folder';

  @override
  String get browserBookmarkNameRequired => 'Enter a bookmark name';

  @override
  String get browserBookmarkSaved => 'Bookmark saved';

  @override
  String get browserBookmarkDuplicate =>
      'This page is already bookmarked. Nothing changed.';

  @override
  String get browserManageBookmarksAction => 'Manage bookmarks';

  @override
  String get browserDownloadStorageSettingsAction =>
      'Download & storage settings';

  @override
  String get browserUserGuideAction => 'User guide';

  @override
  String get browserAddTabAction => 'Add new tab';

  @override
  String get browserCloseTabAction => 'Close tab';

  @override
  String get browserTabsTitle => 'Tabs';

  @override
  String get browserNoOpenTabs => 'No open tabs';

  @override
  String get browserQuickLinksTitle => 'Quick links';

  @override
  String get browserToolsTitle => 'Tools';

  @override
  String get browserAudioDownloadTitle => 'Download audio';

  @override
  String get browserAudioDownloadSubtitle => 'Extract MP3';

  @override
  String get browserCompressVideoTitle => 'Compress video';

  @override
  String get browserCompressVideoSubtitle => 'Reduce file size';

  @override
  String get browserComingSoon => 'Coming soon';

  @override
  String get browserDownloadOptionsTitle => 'Choose quality';

  @override
  String get downloadOptionsVideoStarted =>
      'Video download started in the background.';

  @override
  String get downloadOptionsAudioStarted =>
      'Audio download started. It will be converted to MP3.';

  @override
  String get downloadOptionsViewProgress => 'VIEW PROGRESS';

  @override
  String get downloadOptionsStreamingTitle => 'Streaming video';

  @override
  String get downloadOptionsNoFormats => 'No compatible formats found';

  @override
  String get downloadOptionsAudioStandard => 'Standard (128 kbps)';

  @override
  String get downloadOptionsAudioHigh => 'High quality (256 kbps)';

  @override
  String get downloadOptionsAudioStudio => 'Studio quality (320 kbps)';

  @override
  String get downloadOptionsDetectedStream => 'Detected stream';

  @override
  String downloadOptionsFormat(String format) {
    return 'Format: $format';
  }

  @override
  String downloadOptionsResolution(String resolution) {
    return 'Resolution: $resolution';
  }

  @override
  String downloadOptionsEstimatedSize(int size) {
    return 'Estimated size: $size MB';
  }

  @override
  String get downloadOptionsRequiresAccess => 'Requires Pro or one-video claim';

  @override
  String get downloadOptionsIncluded => 'Included';

  @override
  String get downloadOptionsVideoTab => 'Video (MP4)';

  @override
  String get downloadOptionsAudioTab => 'Audio (MP3)';

  @override
  String get browserChooseDownloadPrompt => 'Choose what to download';

  @override
  String browserDetectedVideos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos detected',
      one: '1 video detected',
    );
    return '$_temp0';
  }

  @override
  String get browserBatchGrabberTitle => 'Batch Grabber';

  @override
  String get browserBatchGrabberSubtitle => 'Grab all media on this page';

  @override
  String get browserUnknownSource => 'Unknown source';

  @override
  String browserVideoFrom(String source) {
    return 'Video from $source';
  }

  @override
  String get browserChooseQualityAction => 'Choose quality';

  @override
  String get browserBatchScanning => 'Scanning media on this page…';

  @override
  String get browserAdblockTitle => 'Adblocker';

  @override
  String get browserAdblockDesc => 'Block ads and trackers on websites';

  @override
  String get clipboardTitle => 'Clipboard link detection';

  @override
  String get clipboardSub =>
      'Check copied links locally when you return to VidKit';

  @override
  String get settingsBrowserSection => 'Browser';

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
  String get browserBookmarks => 'Bookmarks';

  @override
  String get browserBookmarksNestedTitle => 'Bookmark folder';

  @override
  String get browserCreateFolderAction => 'Create folder';

  @override
  String get browserFolderNameLabel => 'Folder name';

  @override
  String get browserFolderNameRequired => 'Enter a folder name';

  @override
  String get browserFolderCreated => 'Folder created';

  @override
  String get browserRenameAction => 'Rename';

  @override
  String get browserNameRequired => 'Enter a name';

  @override
  String get browserNameUpdated => 'Name updated';

  @override
  String get browserEditUrlAction => 'Edit URL';

  @override
  String get browserUrlLabel => 'Web address';

  @override
  String get browserUrlRequired => 'Enter a URL';

  @override
  String get browserUrlInvalid => 'Enter a valid HTTP or HTTPS URL';

  @override
  String get browserUrlUpdated => 'Link updated';

  @override
  String get browserMoveAction => 'Move';

  @override
  String get browserMoveTitle => 'Move to';

  @override
  String get browserCurrentLocation => 'Current location';

  @override
  String get browserMoved => 'Moved';

  @override
  String get browserDeleteAction => 'Delete';

  @override
  String browserDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get browserDeleteBookmarkConfirmation =>
      'This permanently deletes this bookmark.';

  @override
  String get browserDeleteFolderConfirmation =>
      'This permanently deletes this folder and everything inside it.';

  @override
  String get browserDeleted => 'Deleted';

  @override
  String get browserBookmarksLoading => 'Loading bookmarks';

  @override
  String get browserBookmarksEmpty => 'No bookmarks yet';

  @override
  String browserBookmarkOptions(String title) {
    return 'Options for $title';
  }

  @override
  String browserOpenFolderAction(String title) {
    return 'Open folder $title';
  }

  @override
  String browserOpenBookmarkAction(String title) {
    return 'Open bookmark $title';
  }

  @override
  String get browserHistory => 'History';

  @override
  String get browserHistoryClearAction => 'Clear history';

  @override
  String get browserHistoryClearShort => 'Clear';

  @override
  String get browserHistoryClearTitle => 'Clear all history?';

  @override
  String get browserHistoryClearConfirmation =>
      'This permanently removes every browsing history entry from this device. Bookmarks and downloaded files are kept.';

  @override
  String get settingsBrowserHistorySubtitle =>
      'Permanently remove visited pages from this device';

  @override
  String get browserHistoryCleared => 'History cleared';

  @override
  String get browserHistoryEmpty => 'No browsing history yet';

  @override
  String get browserHistoryToday => 'Today';

  @override
  String get browserHistoryYesterday => 'Yesterday';

  @override
  String get browserHistoryRemoveAction => 'Remove from history';

  @override
  String get browserHistoryLoading => 'Loading history';

  @override
  String get vaultDecrypting => 'Decrypting securely...';

  @override
  String get actionDeletePermanently => 'Delete Permanently';

  @override
  String get vaultDeleteConfirmMsg =>
      'Are you sure you want to permanently delete this file from the vault?';

  @override
  String get vaultDeleteFailedProtected =>
      'The file could not be deleted and remains protected. Try again.';

  @override
  String get vaultEmpty => 'Vault is empty';

  @override
  String get vaultEmptySub => 'Secured videos will appear here';

  @override
  String get onboardingNext => 'Next';

  @override
  String onboardingStepProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingTermsAgree => 'I agree to the ';

  @override
  String get onboardingTerms => 'Terms of Use';

  @override
  String get onboardingPrivacy => 'Privacy Policy';

  @override
  String get onboardingAgreePrompt =>
      'Please agree to the Terms of Use to continue';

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
  String get splashSubtitle => 'BROWSE · SAVE · ORGANIZE';

  @override
  String get tabSuspendedTitle => 'Tab paused to save memory';

  @override
  String get tabSuspendedDesc => 'Tap to automatically reload page';

  @override
  String get tabReloadAction => 'Reload page';

  @override
  String get feedbackTitle => 'Feedback';

  @override
  String get settingsFeedbackTitle => 'Send feedback';

  @override
  String get settingsFeedbackSubtitle => 'Tell us about your experience';

  @override
  String get feedbackIntro =>
      'Tell us what happened. We’ll prepare an email for you to review and send.';

  @override
  String get feedbackIssueMediaDetection =>
      'Video download button or link not found';

  @override
  String get feedbackIssueBrowsing => 'Page would not load or browsing failed';

  @override
  String get feedbackIssueAds => 'Too many disruptive ads';

  @override
  String get feedbackIssueDownloadFailed => 'Download failed or stopped midway';

  @override
  String get feedbackIssueSlowDownload => 'Download is too slow';

  @override
  String get feedbackIssuePlayback => 'Downloaded video will not play';

  @override
  String get feedbackIssueVault => 'Vault or hidden-file problem';

  @override
  String get feedbackIssueOther => 'Other feedback';

  @override
  String get feedbackDescriptionLabel =>
      'Details (optional, at least 6 characters)';

  @override
  String get feedbackDescriptionHint =>
      'Describe what happened or share an idea…';

  @override
  String get feedbackContinueEmail => 'Continue in email';

  @override
  String get feedbackEmailUnavailable =>
      'Could not open your email app. Please try again.';

  @override
  String get feedbackEmailSubject => 'VidKit feedback';

  @override
  String get feedbackEmailCategoriesLabel => 'Issue types';

  @override
  String get feedbackEmailDetailsLabel => 'Details';

  @override
  String get downloadsEmptyDesc =>
      'Videos you download from the browser will appear and be managed here.';

  @override
  String get downloadsActive => 'DOWNLOADING';

  @override
  String get downloadsDoneTitle => 'COMPLETED';

  @override
  String get downloadsWaitingWifi => 'Waiting for Wi-Fi';

  @override
  String get wifiOnlyDownloadTitle => 'Download on Wi-Fi only';

  @override
  String get wifiOnlyDownloadSubtitle =>
      'Wait and continue automatically when Wi-Fi is available';

  @override
  String get downloadsStarting => 'Starting...';

  @override
  String downloadsFailedDetail(String error) {
    return 'Error: $error';
  }

  @override
  String downloadsPausedProgress(int progress) {
    return 'Paused ($progress%)';
  }

  @override
  String get downloadsWaiting => 'Waiting…';

  @override
  String get downloadsPlaybackFileMissing =>
      'The downloaded video file could not be found.';

  @override
  String get downloadsShareFileMissing =>
      'The downloaded file could not be found for sharing.';

  @override
  String get downloadsClearTaskRecord => 'Clear task record';

  @override
  String get downloadsCancelTask => 'Cancel task';

  @override
  String get downloadsDiscardTitle => 'Discard download?';

  @override
  String get downloadsDiscardMessage =>
      'This will cancel the download and discard any resumable partial data.';

  @override
  String get downloadsDiscardConfirm => 'Discard';

  @override
  String get downloadsDiscardFailed =>
      'Could not discard the download. Please try again.';

  @override
  String get legalNoYtTitle => 'YouTube Not Supported';

  @override
  String get legalNoYtDesc =>
      'Due to Google Terms of Service and Play Store policies, downloading from YouTube is not supported.';

  @override
  String get legalNoYtAlternativesTitle => 'Official alternatives';

  @override
  String get legalNoYtAlternativePremium =>
      'Use YouTube Premium for official offline viewing';

  @override
  String get legalNoYtAlternativeMusic => 'Use YouTube Music for offline music';

  @override
  String get legalNoYtAlternativeSites =>
      'Download from other supported websites';

  @override
  String get legalGotIt => 'I Understand';

  @override
  String get legalCopyrightTitle => 'Copyright Confirmation';

  @override
  String get legalCopyrightDesc =>
      'I confirm that I created or own the selected content, it is in the public domain, or I am otherwise authorized to download it. I am responsible for respecting copyright and the source site\'s terms.';

  @override
  String get legalDecline => 'Decline';

  @override
  String get legalAgree => 'Agree';

  @override
  String get legalCopyrightNoticeTitle => 'Copyright Notice';

  @override
  String get legalTermsTitle => 'Terms of Use';

  @override
  String get legalTermsSubtitle => 'Use rules and copyright';

  @override
  String get legalPrivacyTitle => 'Privacy Policy';

  @override
  String get legalPrivacySubtitle => 'How data is handled';

  @override
  String get legalClose => 'Close';

  @override
  String get legalHelpAndLegal => 'Help & Legal';

  @override
  String get diagnosticsConsentTitle => 'Share diagnostic data';

  @override
  String get diagnosticsConsentSubtitle =>
      'Optional; you can change this in Settings.';

  @override
  String get adPrivacyOptionsTitle => 'Advertising privacy choices';

  @override
  String get adPrivacyOptionsSubtitle => 'Review how Google uses data for ads';

  @override
  String get adPrivacyOptionsUpdated =>
      'Your advertising privacy choices were updated.';

  @override
  String get adPrivacyOptionsUnavailable =>
      'Advertising privacy choices are not available right now.';

  @override
  String get adPrivacyOptionsError =>
      'Could not open advertising privacy choices. Please try again.';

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

  @override
  String get settingsClearCacheTitle => 'Clear browser cache';

  @override
  String get settingsClearCacheSubtitle =>
      'Remove temporary website and app data';

  @override
  String get clearCacheDialogTitle => 'Clear browser cache?';

  @override
  String get clearCacheDialogDescription =>
      'This removes temporary website and app data. Cookies, history, bookmarks, and downloaded files are kept.';

  @override
  String get clearCacheConfirm => 'Clear cache';

  @override
  String get cacheCleanupInProgress => 'Clearing browser cache';

  @override
  String get cacheCleanupSuccess => 'Browser cache cleared.';

  @override
  String get subscriptionTitle => 'Unlock more of VidKit';

  @override
  String get settingsProMemberTitle => 'Pro member';

  @override
  String get settingsUpgradeProTitle => 'Upgrade to Pro';

  @override
  String get settingsUpgradeProDescription =>
      'Unlock 4K quality, batch downloads, and ad-free use';

  @override
  String get settingsAppVersion => 'App version';

  @override
  String get settingsLoading => 'Loading…';

  @override
  String get settingsDefaultBrowserTitle => 'Set as default browser';

  @override
  String get settingsDefaultBrowserSubtitle =>
      'Open supported video links in VidKit';

  @override
  String get settingsSaveLocationTitle => 'File save location';

  @override
  String settingsSaveLocationChanged(String path) {
    return 'Save location changed to: $path';
  }

  @override
  String get settingsOpenSourceLicenses => 'Open-source licenses';

  @override
  String get settingsOpenSourceLicensesSubtitle => 'View third-party libraries';

  @override
  String get subscriptionSubtitle => 'Choose a plan that works for you.';

  @override
  String get subscriptionBenefitNoAds => 'Ad-free browsing and downloads';

  @override
  String get subscriptionBenefit4k => '4K download quality';

  @override
  String get subscriptionBenefitBatchDownloads => 'Batch downloads';

  @override
  String get subscriptionBenefitFastDownloads =>
      'Faster multi-thread downloads';

  @override
  String get subscriptionLoadingPackages => 'Loading packages…';

  @override
  String get subscriptionPackagesUnavailable =>
      'No subscription packages are currently available.';

  @override
  String get subscriptionPackagesError =>
      'We could not load subscription packages.';

  @override
  String get subscriptionRetry => 'Try again';

  @override
  String get subscriptionPurchase => 'Continue';

  @override
  String get subscriptionPurchaseSuccess => 'Your Pro access is active.';

  @override
  String get subscriptionPurchaseFailed => 'The purchase was not completed.';

  @override
  String get subscriptionPurchaseCancelled =>
      'Purchase cancelled. You can try again any time.';

  @override
  String get settingsPreferenceSaving => 'Saving preference…';

  @override
  String get settingsPreferenceLoadFailed =>
      'Saved preference could not be loaded.';

  @override
  String get settingsPreferenceSaveFailed => 'Preference could not be saved.';

  @override
  String get settingsPreferenceRetry => 'Retry';

  @override
  String get subscriptionRestore => 'Restore purchases';

  @override
  String get subscriptionRestoreSuccess => 'Your purchases were restored.';

  @override
  String get subscriptionRestoreNoPurchases =>
      'No active purchases were found.';

  @override
  String get subscriptionRestoreFailed =>
      'Your purchases could not be restored.';

  @override
  String get subscriptionTerms => 'Terms of Use';

  @override
  String get subscriptionPrivacy => 'Privacy Policy';

  @override
  String get subscriptionManage => 'Manage subscription';

  @override
  String get subscriptionManageFailed =>
      'Subscription management could not be opened.';

  @override
  String get subscriptionActiveRecurring =>
      'Your recurring subscription is active.';

  @override
  String get subscriptionActiveLifetime => 'Your lifetime purchase is active.';

  @override
  String get subscriptionActivePro => 'Your Pro access is active.';

  @override
  String subscriptionRecurringDisclosure(String price, String period) {
    return '$price per $period. Renews automatically until canceled in your app-store account. Cancellation stops future renewal; access continues through the paid period.';
  }

  @override
  String subscriptionPrepaidDisclosure(String price, String period) {
    return '$price for $period. This prepaid plan does not auto-renew and is subject to store terms.';
  }

  @override
  String subscriptionLifetimeDisclosure(String price) {
    return '$price one time. No auto-renewal; the entitlement is subject to store restoration rules.';
  }

  @override
  String subscriptionStoreDisclosure(String price) {
    return 'The store will confirm the billing terms for $price before purchase.';
  }

  @override
  String subscriptionPeriodDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String subscriptionPeriodWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String subscriptionPeriodMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String subscriptionPeriodYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get subscriptionDurationLifetime => 'Lifetime';

  @override
  String get subscriptionDurationUnknown => 'Subscription';

  @override
  String get subscriptionRewardedWatch => 'Watch an ad: Pro for one video';

  @override
  String get subscriptionRewardedWatching => 'Opening ad…';

  @override
  String get subscriptionRewardedSuccess => 'One Pro video pass is ready.';

  @override
  String get subscriptionRewardedUnavailable =>
      'No rewarded ad is available right now.';

  @override
  String get subscriptionRewardedDismissed =>
      'Watch the full ad to unlock Pro for one video.';

  @override
  String get subscriptionRewardedFailed =>
      'The rewarded ad could not be shown.';

  @override
  String get subscriptionRewardedPassReady => '1 Pro video pass ready';

  @override
  String get subscriptionRewardedScope =>
      'The ad pass applies only to Pro quality and speed for one download. Ads and batch downloads stay locked.';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingTermsConnector => ' and the ';

  @override
  String get clipboardUnknownLink => 'link';

  @override
  String clipboardLinkDetected(String domain) {
    return 'Detected a link in the clipboard: $domain';
  }

  @override
  String get actionOpen => 'Open';

  @override
  String downloadCompletedSingle(String title) {
    return 'Downloaded: $title';
  }

  @override
  String downloadCompletedMultiple(String title, int count) {
    return 'Downloaded: $title\nand $count more videos';
  }

  @override
  String get actionPlay => 'Play';

  @override
  String get actionShare => 'Share';

  @override
  String get shareSheetTitle => 'Share file';

  @override
  String get shareGenericAction => 'Share';

  @override
  String get shareWhatsAppAction => 'WhatsApp';

  @override
  String get shareTelegramAction => 'Telegram';

  @override
  String get shareCopyLinkAction => 'Copy link';

  @override
  String get shareCopied => 'File path copied.';

  @override
  String get shareCompleted => 'Shared successfully.';

  @override
  String get shareFailed => 'Sharing failed. Try again.';

  @override
  String get actionSecure => 'Secure';

  @override
  String get vaultMoveTitle => 'Move to Vault';

  @override
  String get vaultMoveDescription =>
      'Moving to Vault encrypts this file and removes its public copy from Files.';

  @override
  String get vaultMoveCollisionWarning =>
      'A file with this name already exists in the Vault. The existing protected file will not be overwritten.';

  @override
  String get actionMove => 'Move';

  @override
  String get vaultPinSetupRequired => 'Set up a Vault PIN in Settings first.';

  @override
  String get vaultProRequired => 'Vault security requires VIP/Pro.';

  @override
  String get vaultMoveAuthenticationTitle => 'Authenticate to move to Vault';

  @override
  String get vaultMoveSuccess => 'File moved to Vault successfully.';

  @override
  String filesVaultMoveProgress(String filename) {
    return 'Encrypting and moving $filename to Vault';
  }

  @override
  String get guideNext => 'Next';

  @override
  String get guideDone => 'Done';

  @override
  String get guideBrowseAction => 'Browse for a video';

  @override
  String get guideBrowseTitle => 'Browse and download';

  @override
  String get guideBrowseSubtitle =>
      'Detect media on a page, then choose what to save';

  @override
  String get guideBrowseStep1Title => 'Open the video page';

  @override
  String get guideBrowseStep1Description =>
      'Use the built-in browser to open the page containing the video you are allowed to download.';

  @override
  String get guideBrowseStep2Title => 'Let VidKit detect media';

  @override
  String get guideBrowseStep2Description =>
      'Start playback if needed. When media is detected, open the detected-media action.';

  @override
  String get guideBrowseStep3Title => 'Choose and download';

  @override
  String get guideBrowseStep3Description =>
      'Review the available formats and quality, then choose Download.';

  @override
  String get guidePasteTitle => 'Paste a shared link';

  @override
  String get guidePasteSubtitle => 'Preview and download a shared video link';

  @override
  String get guidePasteStep1Title => 'Copy the page link';

  @override
  String get guidePasteStep1Description =>
      'Use Share or Copy link in the source app. Only download content you have permission to save.';

  @override
  String get guidePasteStep2Title => 'Preview, then download';

  @override
  String get guidePasteStep2Description =>
      'Paste the link, wait for the page preview, and play the video if detection needs it. Download appears only after VidKit finds real media.';

  @override
  String get guideVaultTitle => 'Use the secure Vault';

  @override
  String get guideVaultSubtitle =>
      'Protect private files with a PIN and encryption';

  @override
  String get guideVaultStep1Title => 'Set a Vault PIN';

  @override
  String get guideVaultStep1Description =>
      'Open Vault and create your 4-digit PIN before moving private files.';

  @override
  String get guideVaultStep2Title => 'Move files into Vault';

  @override
  String get guideVaultStep2Description =>
      'From Files, choose Move to Vault. VidKit encrypts the file and removes its public copy.';

  @override
  String get guideVaultStep3Title => 'Access protected files';

  @override
  String get guideVaultStep3Description =>
      'Unlock Vault with your PIN to view or play encrypted files inside VidKit.';

  @override
  String get guideAudioTitle => 'Audio and playlists';

  @override
  String get guideAudioSubtitle =>
      'Extract audio, play in the background, and organize playlists';

  @override
  String get guideAudioStep1Title => 'Extract audio from a video';

  @override
  String get guideAudioStep1Description =>
      'In Files, open a downloaded video\'s actions and choose Extract audio (M4A).';

  @override
  String get guideAudioStep2Title => 'Play audio in the background';

  @override
  String get guideAudioStep2Description =>
      'Continue listening when the screen turns off or you switch apps.';

  @override
  String get guideAudioStep3Title => 'Organize playlists';

  @override
  String get guideAudioStep3Description =>
      'Open Playlists from Files, create a list, and add saved audio or video files.';

  @override
  String get guideAudioBackgroundPlaybackLabel => 'Background playback';

  @override
  String get browserGuideQueueTitle => 'Download queue';

  @override
  String get browserGuideQueueDescription =>
      'VidKit downloads up to 3 files at once. Additional files wait and start automatically as slots become available.';

  @override
  String get browserUserGuideSubtitle =>
      'Learn the browser, privacy, and download essentials';

  @override
  String get browserGuideAdBlockGlobalTitle => 'Turn protection on or off';

  @override
  String get browserGuideAdBlockGlobalDescription =>
      'Use Settings > Browser > Adblocker to control ad and tracker blocking across the browser.';

  @override
  String get browserGuideAdBlockStatusTitle => 'Check protection on a page';

  @override
  String get browserGuideAdBlockStatusDescription =>
      'The shield in the address bar means protection is active. A number beside it shows how many requests were blocked on that page.';

  @override
  String get browserGuideVaultStorageTitle => 'Move private files to Vault';

  @override
  String get browserGuideVaultStorageDescription =>
      'In Files, open a file\'s actions and choose Move to Vault. VidKit encrypts it and removes the public copy.';

  @override
  String get browserGuideVaultDecoyTitle => 'Set up a decoy PIN';

  @override
  String get pasteScreenTitle => 'Paste link';

  @override
  String get pasteScreenPrompt =>
      'Paste a TikTok, Facebook, or supported video page link';

  @override
  String get pasteUrlHint => 'https://example.com/video';

  @override
  String get pasteResolveAction => 'Preview and find video';

  @override
  String get pasteResolving => 'Opening preview…';

  @override
  String get pastePreviewReady => 'Preview ready';

  @override
  String get pastePlayToDetect =>
      'Play the preview to detect its media. If Download still does not appear, this page is not supported.';

  @override
  String pasteMediaDetected(int count, String source) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos detected from $source',
      one: '1 video detected from $source',
    );
    return '$_temp0';
  }

  @override
  String get pasteDownloadAction => 'Download';

  @override
  String get pastePreviewAction => 'Preview';

  @override
  String get pasteRetryAction => 'Retry';

  @override
  String get pasteChangeLinkAction => 'Change link';

  @override
  String get pasteInvalidLink => 'Enter a valid public HTTPS link.';

  @override
  String get pasteOpenError =>
      'Could not open this link. Check your connection and retry.';

  @override
  String get pastePrivateAddressBlocked =>
      'This destination is on a private network and cannot be opened.';

  @override
  String get pasteNetworkUnavailable =>
      'The destination could not be reached. Check your connection and retry.';

  @override
  String get pasteClipboardAction => 'Paste from clipboard';

  @override
  String get pasteLocalVideoAction => 'Choose a video from this device';

  @override
  String get pasteCancelAction => 'Cancel';

  @override
  String get pasteNoMediaAction => 'No video found?';

  @override
  String get pasteNoMediaTitle => 'No downloadable video found';

  @override
  String get pasteNoMediaDescription =>
      'Play the video in the preview first. If you already did, retry or try another public video link.';

  @override
  String get pasteDownloadStarted => 'Download started';

  @override
  String get pasteDownloadStartedDescription =>
      'Your video was added to Downloads and will continue in the background.';

  @override
  String get filesLibraryTitle => 'Library';

  @override
  String get filesVaultShortcut => 'Vault';

  @override
  String get filesOpenVault => 'Open secure vault';

  @override
  String get filesFilterTooltip => 'Filter files';

  @override
  String get filesMoreOptions => 'More options';

  @override
  String get filesFilterAll => 'All';

  @override
  String get filesFilterVideo => 'Videos';

  @override
  String get filesFilterAudio => 'Audio (MP3)';

  @override
  String get filesPlaylists => 'Playlists';

  @override
  String get playlistCreateTitle => 'Create playlist';

  @override
  String get playlistNameLabel => 'Playlist name';

  @override
  String get playlistEmptyTitle => 'No playlists yet';

  @override
  String get playlistEmptyDescription =>
      'Create one to organize saved audio and video.';

  @override
  String playlistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String playlistOptionsTooltip(String name) {
    return 'Options for $name';
  }

  @override
  String get playlistPlayTooltip => 'Play playlist';

  @override
  String get playlistDetailEmptyTitle => 'This playlist is empty';

  @override
  String get playlistDetailEmptyDescription =>
      'Add files from the Library to start listening.';

  @override
  String playlistRemoveTooltip(String name) {
    return 'Remove $name from playlist';
  }

  @override
  String get playlistUnavailableTitle => 'Playlist unavailable';

  @override
  String playlistMissingFileLabel(String name) {
    return '$name is no longer on this device';
  }

  @override
  String get playlistNoPlayableTitle => 'No playable files';

  @override
  String get playlistNoPlayableDescription =>
      'Remove files that are no longer on this device before playing this playlist.';

  @override
  String get filesActionAddToPlaylist => 'Add to playlist';

  @override
  String get playlistSelectTitle => 'Add to playlist';

  @override
  String get playlistAddFilesAction => 'Add files';

  @override
  String playlistAddedSuccess(String name) {
    return 'Added to $name';
  }

  @override
  String get playlistLoading => 'Loading playlists';

  @override
  String get playlistLoadError => 'Could not load playlists';

  @override
  String get playlistLoadErrorDescription =>
      'Your playlists could not be loaded. Try again.';

  @override
  String get playlistRetry => 'Try again';

  @override
  String get playlistNameRequired => 'A playlist name is required.';

  @override
  String get playlistOperationFailed =>
      'Could not save this change. Try again.';

  @override
  String get playlistRenameTitle => 'Rename playlist';

  @override
  String get playlistDeleteTitle => 'Delete playlist?';

  @override
  String get playlistDeleteDescription =>
      'The media files will remain on this device.';

  @override
  String get playlistDeleteAction => 'Delete playlist';

  @override
  String get playlistRemoveTitle => 'Remove file from playlist?';

  @override
  String get playlistRemoveDescription =>
      'The media file will remain on this device.';

  @override
  String get playlistRemoveAction => 'Remove';

  @override
  String get filesDeviceMedia => 'Media on this device';

  @override
  String get deviceMediaLoading => 'Loading videos';

  @override
  String get deviceMediaPermissionDenied => 'Video access is unavailable';

  @override
  String get deviceMediaError => 'Couldn\'t load videos from this device.';

  @override
  String get deviceMediaOpenSettings => 'Open Settings';

  @override
  String get deviceMediaLoadMore => 'Load more videos';

  @override
  String get deviceMediaLoadingMore => 'Loading more videos';

  @override
  String get deviceMediaAllLoaded => 'All available videos are loaded';

  @override
  String get deviceMediaEmpty => 'No videos found on this device';

  @override
  String get filesSettings => 'Settings';

  @override
  String get filesEmpty => 'No downloaded files yet';

  @override
  String get filesLoadError => 'Couldn\'t load your downloaded files.';

  @override
  String get filesFilterAudioName => 'Audio';

  @override
  String get filesFilterVideoName => 'Video';

  @override
  String filesFilteredEmpty(String type) {
    return 'No $type files match this filter.';
  }

  @override
  String get filesShowAll => 'Show all files';

  @override
  String get filesRefresh => 'Refresh files';

  @override
  String get filesLoading => 'Loading downloaded files';

  @override
  String filesFileOptions(String filename) {
    return 'Options for $filename';
  }

  @override
  String filesActionSheetLabel(String filename) {
    return 'File actions for $filename';
  }

  @override
  String get filesActionPlayVideo => 'Play video';

  @override
  String get filesActionPlayAudio => 'Play audio';

  @override
  String get filesActionExtractAudio => 'Extract audio (M4A)';

  @override
  String filesAudioExtracting(String filename) {
    return 'Extracting audio from $filename…';
  }

  @override
  String filesAudioSaved(String filename) {
    return 'Audio saved as $filename.';
  }

  @override
  String get filesAudioFailed => 'Audio extraction failed. Try again.';

  @override
  String get filesVaultSetupTitle => 'Set up secure vault PIN';

  @override
  String get filesVaultAccessTitle => 'Enter secure vault PIN';

  @override
  String get filesVaultSetupDescription =>
      'Create a 4-digit PIN to protect your private videos.';

  @override
  String get filesVaultAccessDescription =>
      'Enter your PIN to open the secure vault.';

  @override
  String get filesVaultPrimaryPinHint => 'Primary PIN';

  @override
  String get filesVaultAccessPinHint => 'PIN';

  @override
  String get filesVaultDecoyDescription =>
      'Optional: a decoy PIN opens an empty vault if someone forces you to unlock it.';

  @override
  String get filesVaultDecoyPinHint => 'Decoy PIN (opens an empty vault)';

  @override
  String get filesVaultCreatePin => 'Create PIN';

  @override
  String get filesVaultSetupFailed =>
      'Vault setup failed. Your request is still available to retry.';

  @override
  String get filesVaultSetupSavedRetry =>
      'Your PIN was saved, but Vault could not open yet. Unlock with that PIN to continue.';

  @override
  String get filesVaultSecurityUnavailable =>
      'Vault security is temporarily unavailable. Please try again.';

  @override
  String get filesVaultBiometricFallback =>
      'Biometric unlock is unavailable. Enter your PIN to continue.';

  @override
  String get filesVaultBiometricCancelled =>
      'Biometric unlock was cancelled. Enter your PIN to continue.';

  @override
  String get vaultIndexLoadFailed =>
      'Vault files could not be loaded. Your protected files are still safe.';

  @override
  String get filesVaultOpenAction => 'Open vault';

  @override
  String get filesVaultPinLengthError => 'Enter exactly 4 digits.';

  @override
  String get filesVaultDecoyPinLengthError =>
      'Enter 4 digits or leave the decoy PIN blank.';

  @override
  String get filesVaultDecoyPinMatchError =>
      'The decoy PIN must differ from the primary PIN.';

  @override
  String get filesVaultPinCreated => 'Secure vault PIN created.';

  @override
  String filesVaultLocked(int seconds) {
    return 'Secure vault is locked. Try again in $seconds seconds.';
  }

  @override
  String filesVaultWrongPin(int attempts) {
    return 'Incorrect PIN. $attempts attempts remaining.';
  }

  @override
  String get filesVaultWipeTitle => 'Secure vault locked';

  @override
  String get filesVaultWipeAttemptsExceeded =>
      'Too many incorrect PIN attempts.';

  @override
  String get filesVaultWipeDescription =>
      'You can wait for the lockout to end, or permanently erase every file and PIN in the secure vault to reset it. This cannot be undone.';

  @override
  String get filesVaultWipeAction => 'Erase vault data';

  @override
  String get filesVaultWipeAuthTitle =>
      'Authenticate to erase secure vault data';

  @override
  String get filesVaultWipeSuccess => 'Secure vault data was erased and reset.';

  @override
  String get filesVaultWipeFailed =>
      'Secure vault reset could not be completed. Check your vault before trying again.';

  @override
  String get filesActionMoveToVault => 'Move to secure vault';

  @override
  String get filesActionRename => 'Rename file';

  @override
  String get filesActionShare => 'Share file';

  @override
  String get filesActionDelete => 'Delete file';

  @override
  String get filesRenameTitle => 'Rename file';

  @override
  String get filesRenameHint => 'New file name';

  @override
  String get filesRenameAction => 'Rename';

  @override
  String filesDeleteTitle(String filename) {
    return 'Delete $filename?';
  }

  @override
  String filesDeleteConfirmation(String filename) {
    return 'This permanently removes $filename from this device.';
  }

  @override
  String get settingsClearCookiesTitle => 'Clear cookies';

  @override
  String get settingsClearCookiesSubtitle =>
      'You may need to sign in to websites again';

  @override
  String get clearCookiesDialogTitle => 'Clear all browser cookies?';

  @override
  String get clearCookiesDialogDescription =>
      'This signs you out of websites in VidKit. History, bookmarks, and downloaded files are kept.';

  @override
  String get clearCookiesConfirm => 'Clear cookies';

  @override
  String get clearCookiesInProgress => 'Clearing browser cookies';

  @override
  String get clearCookiesFailed =>
      'Cookies could not be cleared. Please try again.';

  @override
  String get clearCookiesSuccess => 'Browser cookies cleared.';

  @override
  String get settingsDownloadsStorageSection => 'Downloads & storage';

  @override
  String get settingsDownloadNotificationsTitle => 'Download notifications';

  @override
  String get settingsDownloadNotificationsSubtitle =>
      'Show download progress and completion or failure alerts';

  @override
  String get settingsBackgroundDownloadsTitle =>
      'Background download reliability';

  @override
  String get settingsBackgroundDownloadsSubtitle =>
      'Review Android battery settings for long downloads';

  @override
  String get batteryOptimizationDialogTitle =>
      'Allow fewer download interruptions?';

  @override
  String get batteryOptimizationDialogDescription =>
      'Android may pause long downloads to save battery. You can optionally review VidKit in system battery settings. Allowing unrestricted background activity can use more battery.';

  @override
  String get batteryOptimizationNotNow => 'Not now';

  @override
  String get batteryOptimizationOpenSettings => 'Open settings';

  @override
  String get batteryOptimizationAlreadyEnabled =>
      'VidKit is already allowed to run without battery optimization.';

  @override
  String get batteryOptimizationSettingsOpened =>
      'Battery settings opened. Choose VidKit if you want to allow background activity.';

  @override
  String get batteryOptimizationUnsupported =>
      'Battery optimization settings are only available on Android.';

  @override
  String get batteryOptimizationOpenFailed =>
      'Battery settings could not be opened. Please try again.';

  @override
  String get settingsRetryFailedTitle => 'Retry failed downloads';

  @override
  String get settingsRetryFailedSubtitle =>
      'Put failed downloads back in the queue';

  @override
  String get settingsRetryFailedInProgress => 'Retrying failed downloads';

  @override
  String get settingsRetryFailedNone =>
      'There are no failed downloads to retry.';

  @override
  String settingsRetryFailedSuccess(int count) {
    return 'Failed downloads requeued: $count.';
  }

  @override
  String settingsRetryFailedPartial(int retried, int failed) {
    return 'Requeued: $retried. Could not retry: $failed.';
  }

  @override
  String get settingsRetryFailedError =>
      'Failed downloads could not be requeued. Please try again.';

  @override
  String get settingsClearCompletedTitle => 'Clear completed download records';

  @override
  String get settingsClearCompletedSubtitle =>
      'Downloaded files stay on this device';

  @override
  String get settingsClearCompletedDialogTitle => 'Clear completed records?';

  @override
  String get settingsClearCompletedDialogDescription =>
      'This removes only completed download records from the list. Downloaded files stay on this device.';

  @override
  String get settingsClearCompletedConfirm => 'Clear records';

  @override
  String get settingsClearCompletedInProgress =>
      'Clearing completed download records';

  @override
  String get settingsClearCompletedNone =>
      'There are no completed download records to clear.';

  @override
  String settingsClearCompletedSuccess(int count) {
    return 'Completed download records cleared: $count.';
  }

  @override
  String settingsClearCompletedPartial(int cleared, int failed) {
    return 'Cleared: $cleared. Could not clear: $failed.';
  }

  @override
  String get settingsClearCompletedError =>
      'Completed download records could not be cleared. Try again.';

  @override
  String get settingsPrivacySecuritySection => 'Privacy & security';

  @override
  String get settingsDiagnosticsSubtitle =>
      'Optional. Shares app and device information, usage events, and crash details with Google Firebase.';

  @override
  String get settingsDiagnosticsUpdating =>
      'Updating diagnostic sharing preference';

  @override
  String get settingsDiagnosticsUpdateFailed =>
      'Diagnostic sharing could not be updated. Please try again.';

  @override
  String get notificationPermissionTitle => 'Stay updated on downloads';

  @override
  String get notificationPermissionDescription =>
      'VidKit can show download progress and tell you when a file finishes or fails. You can change this later in Settings.';

  @override
  String get notificationPermissionNotNow => 'Not now';

  @override
  String get notificationPermissionContinue => 'Continue';

  @override
  String get notificationPermissionDenied =>
      'Download notifications remain off. You can enable them later in system settings.';

  @override
  String get vaultLockedTitle => 'Secure vault is locked';

  @override
  String get vaultLockedDescription =>
      'Authenticate again to continue, or leave the secure vault.';

  @override
  String get vaultCurrentPinLabel => 'Current PIN';

  @override
  String get vaultUnlockAction => 'Unlock';

  @override
  String get vaultUseBiometricsAction => 'Use biometrics';

  @override
  String get vaultRestoring => 'Restoring…';

  @override
  String vaultFileOptions(String filename) {
    return 'Options for $filename';
  }

  @override
  String get vaultPlaySecureAction => 'Play securely';

  @override
  String get vaultRestoreAction => 'Restore to Library';

  @override
  String vaultRestoreCollisionMessage(String filename) {
    return 'A file named \"$filename\" already exists. Restore as a separate copy?';
  }

  @override
  String vaultFilesProtected(int count) {
    return 'Encrypted · $count files protected';
  }

  @override
  String get vaultSettingsTooltip => 'Vault settings';

  @override
  String get vaultSettingsAuthenticationTitle =>
      'Authenticate to open Vault settings';

  @override
  String get vaultAuthenticationTitle => 'Authenticate Vault access';

  @override
  String get vaultAuthenticateAction => 'Authenticate';

  @override
  String get vaultSettingsTitle => 'Security settings';

  @override
  String get vaultSettingsLockedTitle => 'Vault settings are locked';

  @override
  String get vaultLeaveSettingsAction => 'Leave Vault settings';

  @override
  String get vaultPinManagementSection => 'PIN management';

  @override
  String get vaultChangePrimaryPinTitle => 'Change primary PIN';

  @override
  String get vaultChangePrimaryPinSubtitle =>
      'Used to unlock your private files';

  @override
  String get vaultSetDecoyPinTitle => 'Set up decoy PIN';

  @override
  String get vaultSetDecoyPinSubtitle =>
      'Opens an empty vault if you are forced to unlock';

  @override
  String get vaultBiometricsSection => 'Biometrics';

  @override
  String get vaultBiometricUnlockTitle => 'Unlock with fingerprint or face';

  @override
  String get vaultAuthenticatePinChangeTitle => 'Authenticate PIN change';

  @override
  String get vaultNewPrimaryPinHint => 'New PIN (4 digits)';

  @override
  String get vaultNewDecoyPinHint => 'Decoy PIN (4 digits)';

  @override
  String get vaultPrimaryPinDescription =>
      'This PIN opens the secure vault containing your private files.';

  @override
  String get vaultDecoyPinDescription =>
      'The decoy PIN opens an empty vault if someone forces you to unlock. It must differ from your primary PIN.';

  @override
  String get vaultPinUpdated => 'PIN updated.';

  @override
  String get vaultCredentialUpdateFailed =>
      'The PIN could not be saved. Your previous PIN remains active. Try again.';

  @override
  String get vaultBiometricSupportUnavailable =>
      'Biometric unlock is not available on this device.';

  @override
  String get vaultBiometricChecking => 'Checking biometric availability…';

  @override
  String get vaultBiometricEnableCancelled =>
      'Biometric setup was cancelled. The setting remains off.';

  @override
  String get vaultBiometricEnableFailed =>
      'Biometric unlock could not be updated. Try again.';

  @override
  String get vaultPrimaryDecoyMatchError =>
      'The primary PIN must differ from the decoy PIN.';

  @override
  String get fakeVaultTitle => 'My videos';

  @override
  String get fakeVaultFlutterIntro => 'Flutter basics';

  @override
  String get fakeVaultCookingBasics => 'Cooking basics';

  @override
  String get fakeVaultMorningExercise => 'Morning exercise';

  @override
  String get playerBack => 'Back';

  @override
  String get playerPictureInPicture => 'Picture in picture';

  @override
  String get playerMoreOptions => 'More playback options';

  @override
  String get playerPrevious => 'Previous video';

  @override
  String get playerNext => 'Next video';

  @override
  String get playerPlaybackPosition => 'Playback position';

  @override
  String get playerPlaybackSpeed => 'Playback speed';

  @override
  String get playerLoading => 'Loading video…';

  @override
  String get playerErrorTitle => 'Could not play this video';

  @override
  String get playerErrorDescription =>
      'Check the file or your connection, then try again.';

  @override
  String get playerRetry => 'Try again';

  @override
  String playerTrackPosition(int current, int total, String name) {
    return '$current of $total: $name';
  }

  @override
  String get playerMissingMediaTitle => 'Media no longer available';

  @override
  String get playerMissingMediaDescription =>
      'This file is no longer available. Return to the playlist and remove it, or choose another file.';

  @override
  String get playerReturnToPlaylist => 'Back to playlist';

  @override
  String get playerPictureInPictureFailed =>
      'Picture in picture is unavailable right now.';

  @override
  String playerBrightness(int value) {
    return 'Brightness: $value%';
  }

  @override
  String playerVolume(int value) {
    return 'Volume: $value%';
  }

  @override
  String get batchMediaSheetLabel => 'Select multiple media items to download';

  @override
  String batchMediaFound(int count) {
    return 'Found $count media';
  }

  @override
  String get batchSelectAll => 'Select all';

  @override
  String get batchDeselectAll => 'Deselect all';

  @override
  String get batchEmptyState => 'No media found on this page';

  @override
  String batchDownloadSelected(int count) {
    return 'Download ($count)';
  }

  @override
  String get batchScanError => 'Could not scan this page.';

  @override
  String get batchScanRetry => 'Retry';

  @override
  String get batchScanClose => 'Close';

  @override
  String get batchScanStale => 'The page changed while scanning. Scan again.';

  @override
  String get batchRescan => 'Scan again';

  @override
  String batchQueueQueued(int count) {
    return 'Queued $count item(s).';
  }

  @override
  String batchQueueSummary(int accepted, int failed) {
    return 'Queued $accepted; $failed failed.';
  }

  @override
  String get batchQueueRetry => 'Retry failed';

  @override
  String get batchViewProgress => 'View progress';

  @override
  String get batchDone => 'Done';

  @override
  String get filesSearchAction => 'Search files';

  @override
  String get filesSearchHint => 'Search library files...';

  @override
  String get filesSortTooltip => 'Sort files';

  @override
  String get filesSortNewest => 'Newest first';

  @override
  String get filesSortOldest => 'Oldest first';

  @override
  String get filesSortName => 'Name (A–Z)';

  @override
  String get filesSortSize => 'Largest first';

  @override
  String get filesSelectAction => 'Select';

  @override
  String get filesSelectAllAction => 'Select all';

  @override
  String filesSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String filesBulkDeleteTitle(int count) {
    return 'Delete $count files?';
  }

  @override
  String filesBulkDeleteConfirmation(int count) {
    return 'This permanently removes $count selected files from this device.';
  }

  @override
  String filesBulkMoveTitle(int count) {
    return 'Move $count files to Vault?';
  }

  @override
  String filesBulkDeletedCount(int count) {
    return 'Deleted $count file(s).';
  }

  @override
  String filesBulkMovedCount(int count) {
    return 'Moved $count file(s) to Vault.';
  }

  @override
  String get filesActionViewImage => 'View image';

  @override
  String get downloadsConverting => 'Converting to MP3…';

  @override
  String downloadsConvertingProgress(int progress) {
    return 'Converting to MP3 ($progress%)…';
  }

  @override
  String get downloadsPublishing => 'Saving to device…';

  @override
  String get downloadsClearCompletedAction => 'Clear completed';

  @override
  String downloadsClearedCompletedMessage(int count) {
    return 'Cleared $count completed record(s).';
  }

  @override
  String get deviceMediaAllAlbums => 'All videos';

  @override
  String get deviceMediaAlbumLabel => 'Album';

  @override
  String get deviceMediaRefresh => 'Refresh';

  @override
  String get browserBookmarksSearchHint => 'Search bookmarks...';

  @override
  String get browserBookmarksNoMatches => 'No bookmarks match your search.';

  @override
  String get browserStartPageBookmarkBlocked =>
      'Open a webpage before saving a bookmark.';

  @override
  String get settingsRateAppTitle => 'Rate VidKit';

  @override
  String get settingsRateAppSubtitle =>
      'Share your feedback with a store review';

  @override
  String get downloadsNotificationDownloadingTitle => 'Downloading video';

  @override
  String downloadsNotificationProcessing(String title) {
    return '$title (Processing)';
  }

  @override
  String get downloadsStoragePermissionRequired =>
      'Storage permission is required to save to public folders';

  @override
  String get downloadsNetworkInterrupted => 'Network connection interrupted';

  @override
  String get downloadsInterruptedTapRetry => 'Interrupted — tap to retry';

  @override
  String get downloadsNotificationInterruptedTitle => 'Download interrupted';

  @override
  String downloadsNotificationInterruptedBody(String title) {
    return '\"$title\" is incomplete. Tap to retry.';
  }

  @override
  String downloadsCompletionError(String error) {
    return 'Could not finish download: $error';
  }

  @override
  String downloadsInterruptedError(String error) {
    return 'Download interrupted: $error';
  }

  @override
  String get downloadsFileNotFoundError => 'Downloaded file was not found';

  @override
  String downloadsPersistConversionError(String error) {
    return 'Could not save conversion state: $error';
  }

  @override
  String get downloadsConversionFailed =>
      'Could not convert downloaded file to MP3';

  @override
  String downloadsPersistPublishError(String error) {
    return 'Could not save file status: $error';
  }

  @override
  String downloadsVerifyFileError(String error) {
    return 'Could not verify saved file: $error';
  }

  @override
  String downloadsPrepareDestinationError(String error) {
    return 'Could not prepare save destination: $error';
  }

  @override
  String downloadsSaveToDeviceError(String error) {
    return 'Could not save file to device storage: $error';
  }

  @override
  String downloadsPersistCompleteError(String error) {
    return 'Could not save completed state: $error';
  }

  @override
  String get downloadsNotificationCompletedTitle => 'Download completed';

  @override
  String downloadsRecoverConversionError(String error) {
    return 'Could not resume conversion: $error';
  }

  @override
  String get downloadsSaveFailedTapRetry => 'Save failed — tap to retry';

  @override
  String get downloadsNotificationSaveFailedTitle => 'Could not save download';

  @override
  String downloadsDiscardError(String error) {
    return 'Could not discard download: $error';
  }

  @override
  String get guideMockupBrowserTitle => 'VidKit Browser';

  @override
  String get guideMockupVideoSites => 'Video sites';

  @override
  String get shieldsPanelTitle => 'VidKit Shields';

  @override
  String get shieldsGlobalSubtitle => 'Global browser protection';

  @override
  String get shieldsStatusUp => 'Shields are UP';

  @override
  String get shieldsStatusDown => 'Shields are DOWN';

  @override
  String get shieldsBlockedThisPage => 'This page';

  @override
  String get shieldsBlockedTotal => 'Total blocked';

  @override
  String get shieldsProtectionLevelLabel => 'Blocking mode';

  @override
  String get shieldsLevelStandard => 'Standard';

  @override
  String get shieldsLevelStandardDesc =>
      'Blocks ads, known trackers, and popups without breaking most sites.';

  @override
  String get shieldsLevelAggressive => 'Aggressive';

  @override
  String get shieldsLevelAggressiveDesc =>
      'Adds strict third-party analytics blocking and anti-scroll-lock recovery.';

  @override
  String get shieldsPopupsTitle => 'Block popups';

  @override
  String get shieldsPopupsDesc => 'Prevent unwanted popup windows on this site';

  @override
  String get shieldsTrackingParamsTitle => 'Strip tracking parameters';

  @override
  String get shieldsTrackingParamsDesc =>
      'Remove utm_*, fbclid, and gclid trackers from links';

  @override
  String get shieldsFingerprintTitle => 'Fingerprint protection & GPC';

  @override
  String get shieldsFingerprintDesc =>
      'Send Global Privacy Control and mask canvas/hardware signals';

  @override
  String shieldsFilterListsStatus(int domains, int cosmetics) {
    return '$domains domains · $cosmetics cosmetic rules';
  }

  @override
  String get shieldsUpdateFiltersAction => 'Update filter lists';

  @override
  String get shieldsUpdateFiltersSuccess => 'Filter lists updated';

  @override
  String get shieldsUpdateFiltersFailed => 'Could not update filter lists';

  @override
  String get filesFilterImage => 'Images';

  @override
  String get filesFilterImageName => 'image';

  @override
  String get downloadsOpenLibraryAction => 'Open library';

  @override
  String get settingsSaveLocationResetTooltip => 'Reset to default folder';

  @override
  String get settingsSaveLocationResetSuccess =>
      'Restored default save location';
}
