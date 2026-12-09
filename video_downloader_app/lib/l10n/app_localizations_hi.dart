// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get fileMutationRecoveryPending =>
      'फ़ाइल में बदलाव की पुनर्प्राप्ति आवश्यक है। फिर से प्रयास करने पर केवल सहेजी गई सूचियाँ सुधरेंगी, फ़ाइल की कार्रवाई दोहराई नहीं जाएगी। यदि संदेश बना रहे, तो बाधित कार्रवाई के परिणाम की पुष्टि नहीं हो सकी; दोबारा कार्रवाई करने से पहले अपनी फ़ाइलें जाँचें।';

  @override
  String get appTitle => 'VidKit - Video Downloader & Tool';

  @override
  String get navBrowser => 'ब्राउज़र';

  @override
  String get navDownloads => 'डाउनलोड';

  @override
  String get navFiles => 'लाइब्रेरी';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get settingsHelpAboutSection => 'सहायता और जानकारी';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsChooseLanguage => 'भाषा चुनें';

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
  String get downloadsEmpty => 'कोई वीडियो डाउनलोड नहीं हुआ';

  @override
  String get downloadsPaused => 'रोका गया';

  @override
  String get downloadsCompleted => 'पूरा हुआ';

  @override
  String get downloadsFailed => 'विफल';

  @override
  String get actionResume => 'फिर से शुरू करें';

  @override
  String get actionPause => 'रोकें';

  @override
  String get actionCancel => 'रद्द करें';

  @override
  String get actionRetry => 'फिर कोशिश करें';

  @override
  String get actionCreate => 'बनाएं';

  @override
  String get actionSave => 'सहेजें';

  @override
  String get actionDelete => 'हटाएं';

  @override
  String get actionCopyLink => 'लिंक कॉपी करें';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsThemeSystemDescription =>
      'डिवाइस की दिखावट अपने आप अपनाएं';

  @override
  String get settingsThemeDark => 'डार्क';

  @override
  String get settingsThemeLight => 'लाइट';

  @override
  String get settingsThemeSystem => 'सिस्टम';

  @override
  String get vaultSetupPin => 'नया पिन सेट करें';

  @override
  String get browserSearchHint => 'URL दर्ज करें या खोजें...';

  @override
  String get browserSearchSuggestionsEmpty => 'खोजने के लिए टाइप करें…';

  @override
  String browserSuggestionAction(String suggestion) {
    return '$suggestion खोजें या खोलें';
  }

  @override
  String get browserDetectedMediaAction => 'पहचाना गया वीडियो डाउनलोड करें';

  @override
  String get browserBackAction => 'वापस';

  @override
  String get browserAddressBarLabel => 'पता और खोज';

  @override
  String browserOpenTabsAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count टैब खोलें',
    );
    return '$_temp0';
  }

  @override
  String browserRunningDownloadsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count डाउनलोड प्रगति पर हैं',
      one: '1 डाउनलोड प्रगति पर है',
    );
    return '$_temp0';
  }

  @override
  String get browserMenuAction => 'ब्राउज़र मेन्यू खोलें';

  @override
  String get browserHistoryAction => 'इतिहास';

  @override
  String get browserAddBookmarkAction => 'बुकमार्क जोड़ें';

  @override
  String get browserBookmarkNameLabel => 'नाम';

  @override
  String get browserBookmarkFolderLabel => 'फ़ोल्डर';

  @override
  String get browserBookmarkRootFolder => 'रूट फ़ोल्डर';

  @override
  String get browserBookmarkNameRequired => 'बुकमार्क का नाम दर्ज करें';

  @override
  String get browserBookmarkSaved => 'बुकमार्क सहेजा गया';

  @override
  String get browserBookmarkDuplicate =>
      'यह पृष्ठ पहले से बुकमार्क है। कोई बदलाव नहीं किया गया।';

  @override
  String get browserManageBookmarksAction => 'बुकमार्क प्रबंधित करें';

  @override
  String get browserDownloadStorageSettingsAction =>
      'डाउनलोड और स्टोरेज सेटिंग';

  @override
  String get browserUserGuideAction => 'उपयोगकर्ता गाइड';

  @override
  String get browserAddTabAction => 'नया टैब जोड़ें';

  @override
  String get browserCloseTabAction => 'टैब बंद करें';

  @override
  String get browserTabsTitle => 'टैब';

  @override
  String get browserNoOpenTabs => 'कोई खुला टैब नहीं';

  @override
  String get browserQuickLinksTitle => 'त्वरित लिंक';

  @override
  String get browserToolsTitle => 'टूल';

  @override
  String get browserAudioDownloadTitle => 'ऑडियो डाउनलोड करें';

  @override
  String get browserAudioDownloadSubtitle => 'MP3 निकालें';

  @override
  String get browserCompressVideoTitle => 'वीडियो कंप्रेस करें';

  @override
  String get browserCompressVideoSubtitle => 'फ़ाइल का आकार घटाएं';

  @override
  String get browserComingSoon => 'जल्द आ रहा है';

  @override
  String get browserDownloadOptionsTitle => 'गुणवत्ता चुनें';

  @override
  String get downloadOptionsVideoStarted =>
      'वीडियो डाउनलोड बैकग्राउंड में शुरू हो गया है।';

  @override
  String get downloadOptionsAudioStarted =>
      'ऑडियो डाउनलोड शुरू हो गया है। इसे MP3 में बदला जाएगा।';

  @override
  String get downloadOptionsViewProgress => 'प्रगति देखें';

  @override
  String get downloadOptionsStreamingTitle => 'स्ट्रीमिंग वीडियो';

  @override
  String get downloadOptionsNoFormats => 'कोई संगत फ़ॉर्मैट नहीं मिला';

  @override
  String get downloadOptionsAudioStandard => 'मानक (128 kbps)';

  @override
  String get downloadOptionsAudioHigh => 'उच्च गुणवत्ता (256 kbps)';

  @override
  String get downloadOptionsAudioStudio => 'स्टूडियो गुणवत्ता (320 kbps)';

  @override
  String get downloadOptionsDetectedStream => 'मिली हुई स्ट्रीम';

  @override
  String downloadOptionsFormat(String format) {
    return 'फ़ॉर्मैट: $format';
  }

  @override
  String downloadOptionsResolution(String resolution) {
    return 'रिज़ॉल्यूशन: $resolution';
  }

  @override
  String downloadOptionsEstimatedSize(int size) {
    return 'अनुमानित आकार: $size MB';
  }

  @override
  String get downloadOptionsRequiresAccess => 'Pro या एक-वीडियो पास आवश्यक है';

  @override
  String get downloadOptionsIncluded => 'शामिल';

  @override
  String get downloadOptionsVideoTab => 'वीडियो (MP4)';

  @override
  String get downloadOptionsAudioTab => 'ऑडियो (MP3)';

  @override
  String get browserChooseDownloadPrompt => 'चुनें कि क्या डाउनलोड करना है';

  @override
  String browserDetectedVideos(int count) {
    return '$count वीडियो मिले';
  }

  @override
  String get browserBatchGrabberTitle => 'बैच डाउनलोड';

  @override
  String get browserBatchGrabberSubtitle => 'इस पेज के सभी मीडिया डाउनलोड करें';

  @override
  String get browserUnknownSource => 'अज्ञात स्रोत';

  @override
  String browserVideoFrom(String source) {
    return '$source का वीडियो';
  }

  @override
  String get browserChooseQualityAction => 'क्वालिटी चुनें';

  @override
  String get browserBatchScanning => 'इस पेज पर मीडिया खोजा जा रहा है…';

  @override
  String get browserAdblockTitle => 'विज्ञापन अवरोधक';

  @override
  String get browserAdblockDesc => 'वेबसाइटों पर विज्ञापनों को ब्लॉक करें';

  @override
  String get clipboardTitle => 'क्लिपबोर्ड लिंक पहचान';

  @override
  String get clipboardSub =>
      'VidKit पर लौटने पर कॉपी किए गए लिंक को डिवाइस पर जांचें';

  @override
  String get settingsBrowserSection => 'ब्राउज़र';

  @override
  String get pauseAll => 'सभी को रोकें';

  @override
  String get resumeAll => 'सभी फिर से शुरू करें';

  @override
  String queuedTasks(int count) {
    return '$count कार्य कतार में हैं';
  }

  @override
  String get vaultTitle => 'वॉल्ट';

  @override
  String get browserBookmarks => 'बुकमार्क';

  @override
  String get browserBookmarksNestedTitle => 'बुकमार्क फ़ोल्डर';

  @override
  String get browserCreateFolderAction => 'फ़ोल्डर बनाएं';

  @override
  String get browserFolderNameLabel => 'फ़ोल्डर का नाम';

  @override
  String get browserFolderNameRequired => 'फ़ोल्डर का नाम दर्ज करें';

  @override
  String get browserFolderCreated => 'फ़ोल्डर बनाया गया';

  @override
  String get browserRenameAction => 'नाम बदलें';

  @override
  String get browserNameRequired => 'नाम दर्ज करें';

  @override
  String get browserNameUpdated => 'नाम अपडेट किया गया';

  @override
  String get browserEditUrlAction => 'URL संपादित करें';

  @override
  String get browserUrlLabel => 'वेब पता';

  @override
  String get browserUrlRequired => 'URL दर्ज करें';

  @override
  String get browserUrlInvalid => 'मान्य HTTP या HTTPS URL दर्ज करें';

  @override
  String get browserUrlUpdated => 'लिंक अपडेट किया गया';

  @override
  String get browserMoveAction => 'स्थानांतरित करें';

  @override
  String get browserMoveTitle => 'यहाँ ले जाएं';

  @override
  String get browserCurrentLocation => 'वर्तमान स्थान';

  @override
  String get browserMoved => 'स्थानांतरित किया गया';

  @override
  String get browserDeleteAction => 'हटाएँ';

  @override
  String browserDeleteTitle(String name) {
    return '$name हटाएँ?';
  }

  @override
  String get browserDeleteBookmarkConfirmation =>
      'यह बुकमार्क स्थायी रूप से हटा दिया जाएगा।';

  @override
  String get browserDeleteFolderConfirmation =>
      'यह फ़ोल्डर और इसके अंदर की सभी चीज़ें स्थायी रूप से हटा दी जाएंगी।';

  @override
  String get browserDeleted => 'हटा दिया गया';

  @override
  String get browserBookmarksLoading => 'बुकमार्क लोड हो रहे हैं';

  @override
  String get browserBookmarksEmpty => 'अभी कोई बुकमार्क नहीं';

  @override
  String browserBookmarkOptions(String title) {
    return '$title के विकल्प';
  }

  @override
  String browserOpenFolderAction(String title) {
    return '$title फ़ोल्डर खोलें';
  }

  @override
  String browserOpenBookmarkAction(String title) {
    return '$title बुकमार्क खोलें';
  }

  @override
  String get browserHistory => 'इतिहास';

  @override
  String get browserHistoryClearAction => 'इतिहास साफ़ करें';

  @override
  String get browserHistoryClearShort => 'साफ़ करें';

  @override
  String get browserHistoryClearTitle => 'पूरा इतिहास साफ़ करें?';

  @override
  String get browserHistoryClearConfirmation =>
      'यह इस डिवाइस से पूरा ब्राउज़िंग इतिहास स्थायी रूप से हटा देगा। बुकमार्क और डाउनलोड की गई फ़ाइलें सुरक्षित रहेंगी।';

  @override
  String get settingsBrowserHistorySubtitle =>
      'इस डिवाइस से देखे गए पेज स्थायी रूप से हटाएं';

  @override
  String get browserHistoryCleared => 'इतिहास साफ़ किया गया';

  @override
  String get browserHistoryEmpty => 'अभी कोई ब्राउज़िंग इतिहास नहीं है';

  @override
  String get browserHistoryToday => 'आज';

  @override
  String get browserHistoryYesterday => 'कल';

  @override
  String get browserHistoryRemoveAction => 'इतिहास से हटाएँ';

  @override
  String get browserHistoryLoading => 'इतिहास लोड हो रहा है';

  @override
  String get vaultDecrypting => 'सुरक्षित रूप से डिक्रिप्ट किया जा रहा है...';

  @override
  String get actionDeletePermanently => 'स्थायी रूप से हटाएं';

  @override
  String get vaultDeleteConfirmMsg =>
      'क्या आप वाकई इस फ़ाइल को वॉल्ट से हटाना चाहते हैं?';

  @override
  String get vaultDeleteFailedProtected =>
      'फ़ाइल हटाई नहीं जा सकी और सुरक्षित बनी हुई है। फिर कोशिश करें।';

  @override
  String get vaultEmpty => 'वॉल्ट खाली है';

  @override
  String get vaultEmptySub => 'सुरक्षित वीडियो यहां दिखाई देंगे';

  @override
  String get onboardingNext => 'आगे';

  @override
  String onboardingStepProgress(int current, int total) {
    return 'चरण $current / $total';
  }

  @override
  String get onboardingSkip => 'छोड़ें';

  @override
  String get onboardingTermsAgree => 'मैं इनसे सहमत हूँ: ';

  @override
  String get onboardingTerms => 'उपयोग की शर्तें';

  @override
  String get onboardingPrivacy => 'गोपनीयता नीति';

  @override
  String get onboardingAgreePrompt =>
      'आगे बढ़ने के लिए उपयोग की शर्तों से सहमत हों';

  @override
  String get slide1Title => 'स्मार्ट वेब ब्राउज़िंग';

  @override
  String get slide1Desc =>
      'सुरक्षित बिल्ट-इन ब्राउज़र से अपनी पसंदीदा वेबसाइट खोजें और देखें।';

  @override
  String get slide2Title => 'वीडियो स्ट्रीम की स्वतः पहचान';

  @override
  String get slide2Desc =>
      'बस वीडियो चलाएँ और ऐप तुरंत डाउनलोड लिंक पहचान लेगा।';

  @override
  String get slide3Title => 'उच्च गुणवत्ता और सुरक्षा';

  @override
  String get slide3Desc =>
      'डाउनलोड रिज़ॉल्यूशन चुनें और वीडियो को सुरक्षित वॉल्ट में एन्क्रिप्ट करके रखें।';

  @override
  String get splashSubtitle => 'ब्राउज़ करें · सहेजें · व्यवस्थित करें';

  @override
  String get tabSuspendedTitle => 'मेमोरी बचाने के लिए टैब रोका गया';

  @override
  String get tabSuspendedDesc =>
      'पृष्ठ को स्वचालित रूप से पुनः लोड करने के लिए टैप करें';

  @override
  String get tabReloadAction => 'पृष्ठ पुनः लोड करें';

  @override
  String get feedbackTitle => 'प्रतिक्रिया';

  @override
  String get settingsFeedbackTitle => 'प्रतिक्रिया भेजें';

  @override
  String get settingsFeedbackSubtitle => 'हमें अपना अनुभव बताएं';

  @override
  String get feedbackIntro =>
      'हमें बताएं कि क्या हुआ। VidKit आपके देखने और भेजने के लिए एक ईमेल तैयार करेगा।';

  @override
  String get feedbackIssueMediaDetection =>
      'वीडियो डाउनलोड बटन या लिंक नहीं मिला';

  @override
  String get feedbackIssueBrowsing => 'पेज लोड नहीं हुआ या ब्राउज़िंग विफल रही';

  @override
  String get feedbackIssueAds => 'बहुत अधिक बाधा डालने वाले विज्ञापन';

  @override
  String get feedbackIssueDownloadFailed =>
      'डाउनलोड विफल हुआ या बीच में रुक गया';

  @override
  String get feedbackIssueSlowDownload => 'डाउनलोड बहुत धीमा है';

  @override
  String get feedbackIssuePlayback => 'डाउनलोड किया गया वीडियो नहीं चलता';

  @override
  String get feedbackIssueVault => 'वॉल्ट या छिपी फ़ाइल की समस्या';

  @override
  String get feedbackIssueOther => 'अन्य प्रतिक्रिया';

  @override
  String get feedbackDescriptionLabel => 'विवरण (वैकल्पिक, कम से कम 6 अक्षर)';

  @override
  String get feedbackDescriptionHint =>
      'जो हुआ उसका वर्णन करें या कोई सुझाव साझा करें…';

  @override
  String get feedbackContinueEmail => 'ईमेल में जारी रखें';

  @override
  String get feedbackEmailUnavailable =>
      'ईमेल ऐप नहीं खुल सका। कृपया फिर से प्रयास करें।';

  @override
  String get feedbackEmailSubject => 'VidKit प्रतिक्रिया';

  @override
  String get feedbackEmailCategoriesLabel => 'समस्या के प्रकार';

  @override
  String get feedbackEmailDetailsLabel => 'विवरण';

  @override
  String get downloadsEmptyDesc =>
      'ब्राउज़र से आपके द्वारा डाउनलोड किए गए वीडियो यहां दिखाई देंगे और प्रबंधित किए जाएंगे।';

  @override
  String get downloadsActive => 'डाउनलोड हो रहा है';

  @override
  String get downloadsDoneTitle => 'पूरा हुआ';

  @override
  String get downloadsWaitingWifi => 'Wi-Fi की प्रतीक्षा';

  @override
  String get wifiOnlyDownloadTitle => 'केवल Wi-Fi पर डाउनलोड करें';

  @override
  String get wifiOnlyDownloadSubtitle =>
      'Wi-Fi उपलब्ध होने पर अपने आप प्रतीक्षा करें और जारी रखें';

  @override
  String get downloadsStarting => 'शुरू हो रहा है...';

  @override
  String downloadsFailedDetail(String error) {
    return 'त्रुटि: $error';
  }

  @override
  String downloadsPausedProgress(int progress) {
    return 'रोका गया ($progress%)';
  }

  @override
  String get downloadsWaiting => 'प्रतीक्षा…';

  @override
  String get downloadsPlaybackFileMissing =>
      'डाउनलोड की गई वीडियो फ़ाइल नहीं मिली।';

  @override
  String get downloadsShareFileMissing =>
      'शेयर करने के लिए डाउनलोड की गई फ़ाइल नहीं मिली।';

  @override
  String get downloadsClearTaskRecord => 'कार्य रिकॉर्ड हटाएँ';

  @override
  String get downloadsCancelTask => 'कार्य रद्द करें';

  @override
  String get downloadsDiscardTitle => 'डाउनलोड हटाएं?';

  @override
  String get downloadsDiscardMessage =>
      'इससे डाउनलोड रद्द होगा और फिर से शुरू किए जा सकने वाले आंशिक डेटा हट जाएंगे।';

  @override
  String get downloadsDiscardConfirm => 'हटाएं';

  @override
  String get downloadsDiscardFailed =>
      'डाउनलोड हटाया नहीं जा सका। कृपया फिर प्रयास करें।';

  @override
  String get legalNoYtTitle => 'YouTube समर्थित नहीं है';

  @override
  String get legalNoYtDesc =>
      'Google सेवा की शर्तों के कारण, YouTube से डाउनलोड समर्थित नहीं है।';

  @override
  String get legalNoYtAlternativesTitle => 'आधिकारिक विकल्प';

  @override
  String get legalNoYtAlternativePremium =>
      'आधिकारिक ऑफ़लाइन देखने के लिए YouTube Premium का उपयोग करें';

  @override
  String get legalNoYtAlternativeMusic =>
      'ऑफ़लाइन संगीत के लिए YouTube Music का उपयोग करें';

  @override
  String get legalNoYtAlternativeSites =>
      'अन्य समर्थित वेबसाइटों से डाउनलोड करें';

  @override
  String get legalGotIt => 'मुझे समझ आ गया';

  @override
  String get legalCopyrightTitle => 'कॉपीराइट पुष्टि';

  @override
  String get legalCopyrightDesc =>
      'मैं पुष्टि करता/करती हूँ कि चुनी गई सामग्री मैंने बनाई है या मेरी है, वह सार्वजनिक डोमेन में है, या मुझे उसे डाउनलोड करने की अनुमति है। कॉपीराइट और स्रोत साइट की शर्तों का पालन करना मेरी जिम्मेदारी है।';

  @override
  String get legalDecline => 'अस्वीकार करें';

  @override
  String get legalAgree => 'सहमत';

  @override
  String get legalCopyrightNoticeTitle => 'कॉपीराइट सूचना';

  @override
  String get legalTermsTitle => 'उपयोग की शर्तें';

  @override
  String get legalTermsSubtitle => 'उपयोग के नियम और कॉपीराइट';

  @override
  String get legalPrivacyTitle => 'गोपनीयता नीति';

  @override
  String get legalPrivacySubtitle => 'डेटा कैसे संभाला जाता है';

  @override
  String get legalClose => 'बंद करें';

  @override
  String get legalHelpAndLegal => 'सहायता और कानूनी जानकारी';

  @override
  String get diagnosticsConsentTitle => 'डायग्नोस्टिक डेटा साझा करें';

  @override
  String get diagnosticsConsentSubtitle =>
      'यह वैकल्पिक है; आप इसे सेटिंग्स में बदल सकते हैं।';

  @override
  String get adPrivacyOptionsTitle => 'विज्ञापन गोपनीयता विकल्प';

  @override
  String get adPrivacyOptionsSubtitle =>
      'समीक्षा करें कि Google विज्ञापनों के लिए डेटा का उपयोग कैसे करता है';

  @override
  String get adPrivacyOptionsUpdated =>
      'आपके विज्ञापन गोपनीयता विकल्प अपडेट कर दिए गए।';

  @override
  String get adPrivacyOptionsUnavailable =>
      'विज्ञापन गोपनीयता विकल्प अभी उपलब्ध नहीं हैं।';

  @override
  String get adPrivacyOptionsError =>
      'विज्ञापन गोपनीयता विकल्प नहीं खोले जा सके। कृपया फिर से प्रयास करें।';

  @override
  String get operationFailed =>
      'कार्रवाई पूरी नहीं हो सकी। कृपया फिर से प्रयास करें।';

  @override
  String get contentLoadFailed => 'सामग्री लोड नहीं हो सकी।';

  @override
  String get vaultPlaybackFailed => 'सुरक्षित फ़ाइल खोली नहीं जा सकी।';

  @override
  String get vaultRestoreFailed => 'फ़ाइल पुनर्स्थापित नहीं की जा सकी।';

  @override
  String get fileMoveFailed => 'फ़ाइल स्थानांतरित नहीं की जा सकी।';

  @override
  String get fileRenameFailed => 'फ़ाइल का नाम नहीं बदला जा सका।';

  @override
  String get fileDeleteFailed => 'फ़ाइल हटाई नहीं जा सकी।';

  @override
  String get cacheCleanupFailed => 'कैश साफ़ नहीं किया जा सका।';

  @override
  String get settingsClearCacheTitle => 'ब्राउज़र कैश साफ़ करें';

  @override
  String get settingsClearCacheSubtitle =>
      'वेबसाइट और ऐप का अस्थायी डेटा हटाएं';

  @override
  String get clearCacheDialogTitle => 'ब्राउज़र कैश साफ़ करें?';

  @override
  String get clearCacheDialogDescription =>
      'यह वेबसाइट और ऐप का अस्थायी डेटा हटाता है। कुकी, इतिहास, बुकमार्क और डाउनलोड की गई फ़ाइलें सुरक्षित रहती हैं।';

  @override
  String get clearCacheConfirm => 'कैश साफ़ करें';

  @override
  String get cacheCleanupInProgress => 'ब्राउज़र कैश साफ़ हो रहा है';

  @override
  String get cacheCleanupSuccess => 'ब्राउज़र कैश साफ़ हो गया।';

  @override
  String get subscriptionTitle => 'VidKit की और सुविधाएँ अनलॉक करें';

  @override
  String get settingsProMemberTitle => 'Pro सदस्य';

  @override
  String get settingsUpgradeProTitle => 'Pro में अपग्रेड करें';

  @override
  String get settingsUpgradeProDescription =>
      '4K गुणवत्ता, बैच डाउनलोड और विज्ञापन-मुक्त उपयोग अनलॉक करें';

  @override
  String get settingsAppVersion => 'ऐप संस्करण';

  @override
  String get settingsLoading => 'लोड हो रहा है…';

  @override
  String get settingsDefaultBrowserTitle => 'डिफ़ॉल्ट ब्राउज़र बनाएं';

  @override
  String get settingsDefaultBrowserSubtitle =>
      'समर्थित वीडियो लिंक VidKit में खोलें';

  @override
  String get settingsSaveLocationTitle => 'फ़ाइल सहेजने का स्थान';

  @override
  String settingsSaveLocationChanged(String path) {
    return 'सहेजने का स्थान बदलकर किया गया: $path';
  }

  @override
  String get settingsOpenSourceLicenses => 'ओपन-सोर्स लाइसेंस';

  @override
  String get settingsOpenSourceLicensesSubtitle => 'तृतीय-पक्ष लाइब्रेरी देखें';

  @override
  String get subscriptionSubtitle => 'अपनी जरूरत के अनुसार प्लान चुनें।';

  @override
  String get subscriptionBenefitNoAds => 'विज्ञापन रहित ब्राउज़िंग और डाउनलोड';

  @override
  String get subscriptionBenefit4k => '4K डाउनलोड गुणवत्ता';

  @override
  String get subscriptionBenefitBatchDownloads => 'बैच डाउनलोड';

  @override
  String get subscriptionBenefitFastDownloads => 'तेज़ मल्टी-थ्रेड डाउनलोड';

  @override
  String get subscriptionLoadingPackages => 'प्लान लोड हो रहे हैं…';

  @override
  String get subscriptionPackagesUnavailable =>
      'अभी कोई सदस्यता प्लान उपलब्ध नहीं है।';

  @override
  String get subscriptionPackagesError => 'सदस्यता प्लान लोड नहीं किए जा सके।';

  @override
  String get subscriptionRetry => 'फिर से प्रयास करें';

  @override
  String get subscriptionPurchase => 'जारी रखें';

  @override
  String get subscriptionPurchaseSuccess => 'आपका Pro एक्सेस सक्रिय है।';

  @override
  String get subscriptionPurchaseFailed => 'खरीद पूरी नहीं हो सकी।';

  @override
  String get subscriptionPurchaseCancelled =>
      'खरीदारी रद्द कर दी गई। आप कभी भी फिर से प्रयास कर सकते हैं।';

  @override
  String get settingsPreferenceSaving => 'वरीयता सहेजी जा रही है…';

  @override
  String get settingsPreferenceLoadFailed => 'सहेजी गई वरीयता लोड नहीं हो सकी।';

  @override
  String get settingsPreferenceSaveFailed => 'वरीयता सहेजी नहीं जा सकी।';

  @override
  String get settingsPreferenceRetry => 'फिर से प्रयास करें';

  @override
  String get subscriptionRestore => 'खरीदारी पुनर्स्थापित करें';

  @override
  String get subscriptionRestoreSuccess => 'आपकी खरीदारी पुनर्स्थापित हो गई।';

  @override
  String get subscriptionRestoreNoPurchases => 'कोई सक्रिय खरीदारी नहीं मिली।';

  @override
  String get subscriptionRestoreFailed =>
      'आपकी खरीदारी पुनर्स्थापित नहीं की जा सकी।';

  @override
  String get subscriptionTerms => 'उपयोग की शर्तें';

  @override
  String get subscriptionPrivacy => 'गोपनीयता नीति';

  @override
  String get subscriptionManage => 'सदस्यता प्रबंधित करें';

  @override
  String get subscriptionManageFailed => 'सदस्यता प्रबंधन नहीं खुल सका।';

  @override
  String get subscriptionActiveRecurring => 'आपकी आवर्ती सदस्यता सक्रिय है।';

  @override
  String get subscriptionActiveLifetime => 'आपकी लाइफटाइम खरीद सक्रिय है।';

  @override
  String get subscriptionActivePro => 'आपका Pro एक्सेस सक्रिय है।';

  @override
  String subscriptionRecurringDisclosure(String price, String period) {
    return '$period के लिए $price। स्टोर खाते में रद्द किए जाने तक स्वतः नवीनीकरण होता है; भुगतान अवधि तक एक्सेस जारी रहता है।';
  }

  @override
  String subscriptionPrepaidDisclosure(String price, String period) {
    return '$period के लिए $price। यह प्रीपेड प्लान स्वतः नवीनीकृत नहीं होता।';
  }

  @override
  String subscriptionLifetimeDisclosure(String price) {
    return 'एक बार $price। कोई स्वतः नवीनीकरण नहीं; स्टोर पुनर्स्थापना नियम लागू हैं।';
  }

  @override
  String subscriptionStoreDisclosure(String price) {
    return 'खरीद से पहले स्टोर $price की बिलिंग शर्तों की पुष्टि करेगा।';
  }

  @override
  String subscriptionPeriodDays(int count) {
    return '$count दिन';
  }

  @override
  String subscriptionPeriodWeeks(int count) {
    return '$count सप्ताह';
  }

  @override
  String subscriptionPeriodMonths(int count) {
    return '$count महीने';
  }

  @override
  String subscriptionPeriodYears(int count) {
    return '$count वर्ष';
  }

  @override
  String get subscriptionDurationLifetime => 'आजीवन';

  @override
  String get subscriptionDurationUnknown => 'सदस्यता';

  @override
  String get subscriptionRewardedWatch =>
      'विज्ञापन देखें: एक वीडियो के लिए Pro';

  @override
  String get subscriptionRewardedWatching => 'विज्ञापन खुल रहा है…';

  @override
  String get subscriptionRewardedSuccess => 'एक Pro वीडियो पास तैयार है।';

  @override
  String get subscriptionRewardedUnavailable =>
      'अभी कोई रिवॉर्ड विज्ञापन उपलब्ध नहीं है।';

  @override
  String get subscriptionRewardedDismissed =>
      'एक वीडियो के लिए Pro खोलने हेतु पूरा विज्ञापन देखें।';

  @override
  String get subscriptionRewardedFailed =>
      'रिवॉर्ड विज्ञापन नहीं दिखाया जा सका।';

  @override
  String get subscriptionRewardedPassReady => '1 Pro वीडियो पास तैयार';

  @override
  String get subscriptionRewardedScope =>
      'विज्ञापन पास केवल एक डाउनलोड के लिए Pro गुणवत्ता और गति देता है। विज्ञापन और बैच डाउनलोड लॉक रहते हैं।';

  @override
  String get onboardingStart => 'शुरू करें';

  @override
  String get onboardingTermsConnector => ' और ';

  @override
  String get clipboardUnknownLink => 'लिंक';

  @override
  String clipboardLinkDetected(String domain) {
    return 'क्लिपबोर्ड में लिंक मिला: $domain';
  }

  @override
  String get actionOpen => 'खोलें';

  @override
  String downloadCompletedSingle(String title) {
    return 'डाउनलोड पूरा हुआ: $title';
  }

  @override
  String downloadCompletedMultiple(String title, int count) {
    return 'डाउनलोड पूरा हुआ: $title\nऔर $count अन्य वीडियो';
  }

  @override
  String get actionPlay => 'चलाएँ';

  @override
  String get actionShare => 'साझा करें';

  @override
  String get shareSheetTitle => 'फ़ाइल साझा करें';

  @override
  String get shareGenericAction => 'साझा करें';

  @override
  String get shareWhatsAppAction => 'WhatsApp';

  @override
  String get shareTelegramAction => 'Telegram';

  @override
  String get shareCopyLinkAction => 'लिंक कॉपी करें';

  @override
  String get shareCopied => 'फ़ाइल पथ कॉपी किया गया।';

  @override
  String get shareCompleted => 'सफलतापूर्वक साझा किया गया।';

  @override
  String get shareFailed => 'साझा करना विफल हुआ। फिर कोशिश करें।';

  @override
  String get actionSecure => 'सुरक्षित करें';

  @override
  String get vaultMoveTitle => 'वॉल्ट में ले जाएँ';

  @override
  String get vaultMoveDescription =>
      'वॉल्ट में ले जाने पर यह फ़ाइल एन्क्रिप्ट हो जाएगी और फ़ाइलों से इसकी सार्वजनिक कॉपी हट जाएगी।';

  @override
  String get vaultMoveCollisionWarning =>
      'वॉल्ट में इस नाम की फ़ाइल पहले से मौजूद है। मौजूदा सुरक्षित फ़ाइल को अधिलेखित नहीं किया जाएगा।';

  @override
  String get actionMove => 'ले जाएँ';

  @override
  String get vaultPinSetupRequired => 'पहले सेटिंग्स में वॉल्ट PIN सेट करें।';

  @override
  String get vaultProRequired => 'वॉल्ट सुरक्षा के लिए VIP/Pro चाहिए।';

  @override
  String get vaultMoveAuthenticationTitle =>
      'वॉल्ट में ले जाने के लिए पुष्टि करें';

  @override
  String get vaultMoveSuccess => 'फ़ाइल सफलतापूर्वक वॉल्ट में ले जाई गई।';

  @override
  String filesVaultMoveProgress(String filename) {
    return '$filename को एन्क्रिप्ट करके वॉल्ट में ले जाया जा रहा है';
  }

  @override
  String get guideNext => 'आगे';

  @override
  String get guideDone => 'पूर्ण';

  @override
  String get guideBrowseAction => 'वीडियो खोजें';

  @override
  String get guideBrowseTitle => 'ब्राउज़ करें और डाउनलोड करें';

  @override
  String get guideBrowseSubtitle =>
      'पेज पर मीडिया पहचानें और सहेजने के लिए चुनें';

  @override
  String get guideBrowseStep1Title => 'वीडियो पेज खोलें';

  @override
  String get guideBrowseStep1Description =>
      'उस वीडियो का पेज बिल्ट-इन ब्राउज़र में खोलें जिसे डाउनलोड करने की आपको अनुमति है।';

  @override
  String get guideBrowseStep2Title => 'VidKit को मीडिया पहचानने दें';

  @override
  String get guideBrowseStep2Description =>
      'ज़रूरत हो तो वीडियो चलाएँ। मीडिया मिलने पर पहचाने गए मीडिया की कार्रवाई खोलें।';

  @override
  String get guideBrowseStep3Title => 'चुनें और डाउनलोड करें';

  @override
  String get guideBrowseStep3Description =>
      'उपलब्ध फ़ॉर्मैट और गुणवत्ता देखें, फिर डाउनलोड चुनें।';

  @override
  String get guidePasteTitle => 'साझा लिंक पेस्ट करें';

  @override
  String get guidePasteSubtitle =>
      'साझा वीडियो लिंक का पूर्वावलोकन करके डाउनलोड करें';

  @override
  String get guidePasteStep1Title => 'पेज लिंक कॉपी करें';

  @override
  String get guidePasteStep1Description =>
      'स्रोत ऐप में साझा करें या लिंक कॉपी करें। केवल वही सामग्री डाउनलोड करें जिसकी अनुमति है।';

  @override
  String get guidePasteStep2Title => 'पूर्वावलोकन करें, फिर डाउनलोड करें';

  @override
  String get guidePasteStep2Description =>
      'लिंक पेस्ट करें, पूर्वावलोकन की प्रतीक्षा करें और ज़रूरत हो तो वीडियो चलाएँ। VidKit को वास्तविक मीडिया मिलने पर ही डाउनलोड दिखेगा।';

  @override
  String get guideVaultTitle => 'सुरक्षित वॉल्ट का उपयोग करें';

  @override
  String get guideVaultSubtitle =>
      'पिन और एन्क्रिप्शन से निजी फ़ाइलें सुरक्षित रखें';

  @override
  String get guideVaultStep1Title => 'वॉल्ट पिन सेट करें';

  @override
  String get guideVaultStep1Description =>
      'निजी फ़ाइलें ले जाने से पहले वॉल्ट खोलें और 4 अंकों का पिन बनाएँ।';

  @override
  String get guideVaultStep2Title => 'फ़ाइलें वॉल्ट में ले जाएँ';

  @override
  String get guideVaultStep2Description =>
      'फ़ाइलें में वॉल्ट में ले जाएँ चुनें। VidKit फ़ाइल को एन्क्रिप्ट करता है और उसकी सार्वजनिक प्रति हटाता है।';

  @override
  String get guideVaultStep3Title => 'सुरक्षित फ़ाइलें खोलें';

  @override
  String get guideVaultStep3Description =>
      'VidKit में एन्क्रिप्ट की गई फ़ाइलें देखने या चलाने के लिए पिन से वॉल्ट अनलॉक करें।';

  @override
  String get guideAudioTitle => 'ऑडियो और प्लेलिस्ट';

  @override
  String get guideAudioSubtitle =>
      'ऑडियो निकालें, बैकग्राउंड में चलाएँ और प्लेलिस्ट व्यवस्थित करें';

  @override
  String get guideAudioStep1Title => 'वीडियो से ऑडियो निकालें';

  @override
  String get guideAudioStep1Description =>
      'फ़ाइलें में डाउनलोड किए गए वीडियो की क्रियाएँ खोलें और ऑडियो निकालें (M4A) चुनें।';

  @override
  String get guideAudioStep2Title => 'बैकग्राउंड में ऑडियो चलाएँ';

  @override
  String get guideAudioStep2Description =>
      'स्क्रीन बंद होने या दूसरी ऐप पर जाने पर भी सुनते रहें।';

  @override
  String get guideAudioStep3Title => 'प्लेलिस्ट व्यवस्थित करें';

  @override
  String get guideAudioStep3Description =>
      'फ़ाइलें से प्लेलिस्ट खोलें, सूची बनाएँ और सहेजी गई ऑडियो या वीडियो फ़ाइलें जोड़ें।';

  @override
  String get guideAudioBackgroundPlaybackLabel => 'बैकग्राउंड प्लेबैक';

  @override
  String get browserGuideQueueTitle => 'डाउनलोड कतार';

  @override
  String get browserGuideQueueDescription =>
      'VidKit एक बार में अधिकतम 3 फ़ाइलें डाउनलोड करता है। बाकी फ़ाइलें प्रतीक्षा करती हैं और जगह मिलते ही अपने आप शुरू होती हैं।';

  @override
  String get browserUserGuideSubtitle =>
      'ब्राउज़र, गोपनीयता और डाउनलोड की जरूरी बातें जानें';

  @override
  String get browserGuideAdBlockGlobalTitle => 'सुरक्षा चालू या बंद करें';

  @override
  String get browserGuideAdBlockGlobalDescription =>
      'पूरे ब्राउज़र में विज्ञापन और ट्रैकर ब्लॉकिंग नियंत्रित करने के लिए सेटिंग्स > ब्राउज़र > विज्ञापन अवरोधक खोलें।';

  @override
  String get browserGuideAdBlockStatusTitle => 'किसी पेज पर सुरक्षा जांचें';

  @override
  String get browserGuideAdBlockStatusDescription =>
      'पता बार में शील्ड का अर्थ है कि सुरक्षा सक्रिय है। उसके पास की संख्या उस पेज पर ब्लॉक किए गए अनुरोधों की संख्या दिखाती है।';

  @override
  String get browserGuideVaultStorageTitle => 'निजी फ़ाइलें वॉल्ट में ले जाएं';

  @override
  String get browserGuideVaultStorageDescription =>
      'फ़ाइलें में किसी फ़ाइल की कार्रवाइयां खोलें और वॉल्ट में ले जाएं चुनें। VidKit उसे एन्क्रिप्ट करता है और सार्वजनिक कॉपी हटा देता है।';

  @override
  String get browserGuideVaultDecoyTitle => 'डिकॉय पिन सेट करें';

  @override
  String get pasteScreenTitle => 'लिंक पेस्ट करें';

  @override
  String get pasteScreenPrompt =>
      'TikTok, Facebook या समर्थित वीडियो पेज का लिंक पेस्ट करें';

  @override
  String get pasteUrlHint => 'https://example.com/video';

  @override
  String get pasteResolveAction => 'पूर्वावलोकन और वीडियो खोजें';

  @override
  String get pasteResolving => 'पूर्वावलोकन खोला जा रहा है…';

  @override
  String get pastePreviewReady => 'पूर्वावलोकन तैयार है';

  @override
  String get pastePlayToDetect =>
      'मीडिया पहचानने के लिए पूर्वावलोकन चलाएँ। अगर डाउनलोड फिर भी न दिखे, तो यह पेज समर्थित नहीं है।';

  @override
  String pasteMediaDetected(int count, String source) {
    return '$source से $count वीडियो मिले';
  }

  @override
  String get pasteDownloadAction => 'डाउनलोड';

  @override
  String get pastePreviewAction => 'पूर्वावलोकन';

  @override
  String get pasteRetryAction => 'फिर कोशिश करें';

  @override
  String get pasteChangeLinkAction => 'लिंक बदलें';

  @override
  String get pasteInvalidLink => 'मान्य सार्वजनिक HTTPS लिंक दर्ज करें।';

  @override
  String get pasteOpenError =>
      'यह लिंक नहीं खुल सका। कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get pastePrivateAddressBlocked =>
      'निजी नेटवर्क के गंतव्य को नहीं खोला जा सकता।';

  @override
  String get pasteNetworkUnavailable =>
      'गंतव्य तक नहीं पहुंच सके। कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get pasteClipboardAction => 'क्लिपबोर्ड से पेस्ट करें';

  @override
  String get pasteLocalVideoAction => 'इस डिवाइस से वीडियो चुनें';

  @override
  String get pasteCancelAction => 'रद्द करें';

  @override
  String get pasteNoMediaAction => 'वीडियो नहीं मिला?';

  @override
  String get pasteNoMediaTitle => 'डाउनलोड करने योग्य वीडियो नहीं मिला';

  @override
  String get pasteNoMediaDescription =>
      'पहले पूर्वावलोकन में वीडियो चलाएँ। अगर चला चुके हैं, तो फिर कोशिश करें या कोई दूसरा सार्वजनिक लिंक इस्तेमाल करें।';

  @override
  String get pasteDownloadStarted => 'डाउनलोड शुरू हुआ';

  @override
  String get pasteDownloadStartedDescription =>
      'वीडियो डाउनलोड में जोड़ दिया गया है और पृष्ठभूमि में जारी रहेगा।';

  @override
  String get filesLibraryTitle => 'लाइब्रेरी';

  @override
  String get filesVaultShortcut => 'वॉल्ट';

  @override
  String get filesOpenVault => 'सुरक्षित वॉल्ट खोलें';

  @override
  String get filesFilterTooltip => 'फ़ाइलें फ़िल्टर करें';

  @override
  String get filesMoreOptions => 'अधिक विकल्प';

  @override
  String get filesFilterAll => 'सभी';

  @override
  String get filesFilterVideo => 'वीडियो';

  @override
  String get filesFilterAudio => 'ऑडियो (MP3)';

  @override
  String get filesPlaylists => 'प्लेलिस्ट';

  @override
  String get playlistCreateTitle => 'प्लेलिस्ट बनाएं';

  @override
  String get playlistNameLabel => 'प्लेलिस्ट का नाम';

  @override
  String get playlistEmptyTitle => 'अभी कोई प्लेलिस्ट नहीं';

  @override
  String get playlistEmptyDescription =>
      'सेव किए गए ऑडियो और वीडियो व्यवस्थित करने के लिए एक प्लेलिस्ट बनाएं।';

  @override
  String playlistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
      zero: 'कोई आइटम नहीं',
    );
    return '$_temp0';
  }

  @override
  String playlistOptionsTooltip(String name) {
    return '$name के विकल्प';
  }

  @override
  String get playlistPlayTooltip => 'प्लेलिस्ट चलाएं';

  @override
  String get playlistDetailEmptyTitle => 'यह प्लेलिस्ट खाली है';

  @override
  String get playlistDetailEmptyDescription =>
      'सुनना शुरू करने के लिए लाइब्रेरी से फ़ाइलें जोड़ें।';

  @override
  String playlistRemoveTooltip(String name) {
    return 'प्लेलिस्ट से $name हटाएं';
  }

  @override
  String get playlistUnavailableTitle => 'प्लेलिस्ट उपलब्ध नहीं है';

  @override
  String playlistMissingFileLabel(String name) {
    return '$name अब डिवाइस पर नहीं है';
  }

  @override
  String get playlistNoPlayableTitle => 'चलाने योग्य फ़ाइलें नहीं हैं';

  @override
  String get playlistNoPlayableDescription =>
      'इस प्लेलिस्ट को चलाने से पहले डिवाइस पर मौजूद न रहने वाली फ़ाइलें हटाएँ।';

  @override
  String get filesActionAddToPlaylist => 'प्लेलिस्ट में जोड़ें';

  @override
  String get playlistSelectTitle => 'प्लेलिस्ट में जोड़ें';

  @override
  String get playlistAddFilesAction => 'फ़ाइलें जोड़ें';

  @override
  String playlistAddedSuccess(String name) {
    return '$name में जोड़ा गया';
  }

  @override
  String get playlistLoading => 'प्लेलिस्ट लोड हो रही हैं';

  @override
  String get playlistLoadError => 'प्लेलिस्ट लोड नहीं हो सकीं';

  @override
  String get playlistLoadErrorDescription =>
      'आपकी प्लेलिस्ट लोड नहीं हो सकीं। फिर कोशिश करें।';

  @override
  String get playlistRetry => 'फिर कोशिश करें';

  @override
  String get playlistNameRequired => 'प्लेलिस्ट का नाम आवश्यक है।';

  @override
  String get playlistOperationFailed =>
      'यह बदलाव सहेजा नहीं जा सका। फिर कोशिश करें।';

  @override
  String get playlistRenameTitle => 'प्लेलिस्ट का नाम बदलें';

  @override
  String get playlistDeleteTitle => 'प्लेलिस्ट हटाएं?';

  @override
  String get playlistDeleteDescription =>
      'मीडिया फ़ाइलें इस डिवाइस पर बनी रहेंगी।';

  @override
  String get playlistDeleteAction => 'प्लेलिस्ट हटाएं';

  @override
  String get playlistRemoveTitle => 'प्लेलिस्ट से फ़ाइल हटाएं?';

  @override
  String get playlistRemoveDescription => 'मीडिया फ़ाइल डिवाइस पर बनी रहेगी।';

  @override
  String get playlistRemoveAction => 'हटाएं';

  @override
  String get filesDeviceMedia => 'इस डिवाइस का मीडिया';

  @override
  String get deviceMediaLoading => 'वीडियो लोड हो रहे हैं';

  @override
  String get deviceMediaPermissionDenied => 'वीडियो का एक्सेस उपलब्ध नहीं है';

  @override
  String get deviceMediaError => 'इस डिवाइस से वीडियो लोड नहीं हो सके।';

  @override
  String get deviceMediaOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get deviceMediaLoadMore => 'और वीडियो लोड करें';

  @override
  String get deviceMediaLoadingMore => 'और वीडियो लोड हो रहे हैं';

  @override
  String get deviceMediaAllLoaded => 'सभी उपलब्ध वीडियो लोड हो गए हैं';

  @override
  String get deviceMediaEmpty => 'इस डिवाइस पर कोई वीडियो नहीं मिला';

  @override
  String get filesSettings => 'सेटिंग्स';

  @override
  String get filesEmpty => 'अभी कोई डाउनलोड की गई फ़ाइल नहीं है';

  @override
  String get filesLoadError => 'आपकी डाउनलोड की गई फ़ाइलें लोड नहीं हो सकीं।';

  @override
  String get filesFilterAudioName => 'ऑडियो';

  @override
  String get filesFilterVideoName => 'वीडियो';

  @override
  String filesFilteredEmpty(String type) {
    return 'इस फ़िल्टर से कोई $type फ़ाइल मेल नहीं खाती।';
  }

  @override
  String get filesShowAll => 'सभी फ़ाइलें दिखाएँ';

  @override
  String get filesRefresh => 'फ़ाइलें रीफ़्रेश करें';

  @override
  String get filesLoading => 'डाउनलोड की गई फ़ाइलें लोड हो रही हैं';

  @override
  String filesFileOptions(String filename) {
    return '$filename के विकल्प';
  }

  @override
  String filesActionSheetLabel(String filename) {
    return '$filename के लिए फ़ाइल कार्रवाइयाँ';
  }

  @override
  String get filesActionPlayVideo => 'वीडियो चलाएँ';

  @override
  String get filesActionPlayAudio => 'ऑडियो चलाएँ';

  @override
  String get filesActionExtractAudio => 'ऑडियो निकालें (M4A)';

  @override
  String filesAudioExtracting(String filename) {
    return '$filename से ऑडियो निकाला जा रहा है…';
  }

  @override
  String filesAudioSaved(String filename) {
    return 'ऑडियो $filename के रूप में सहेजा गया।';
  }

  @override
  String get filesAudioFailed => 'ऑडियो नहीं निकाला जा सका। फिर कोशिश करें।';

  @override
  String get filesVaultSetupTitle => 'सुरक्षित वॉल्ट पिन सेट करें';

  @override
  String get filesVaultAccessTitle => 'सुरक्षित वॉल्ट पिन दर्ज करें';

  @override
  String get filesVaultSetupDescription =>
      'अपने निजी वीडियो सुरक्षित रखने के लिए 4 अंकों का पिन बनाएँ।';

  @override
  String get filesVaultAccessDescription =>
      'सुरक्षित वॉल्ट खोलने के लिए अपना पिन दर्ज करें।';

  @override
  String get filesVaultPrimaryPinHint => 'मुख्य पिन';

  @override
  String get filesVaultAccessPinHint => 'पिन';

  @override
  String get filesVaultDecoyDescription =>
      'वैकल्पिक: यदि कोई आपसे वॉल्ट खुलवाए, तो डिकॉय पिन खाली वॉल्ट खोलता है।';

  @override
  String get filesVaultDecoyPinHint => 'डिकॉय पिन (खाली वॉल्ट खोलता है)';

  @override
  String get filesVaultCreatePin => 'पिन बनाएँ';

  @override
  String get filesVaultSetupFailed =>
      'Vault सेटअप विफल हुआ। आप फिर से कोशिश कर सकते हैं।';

  @override
  String get filesVaultSetupSavedRetry =>
      'आपका पिन सेव हो गया, लेकिन Vault अभी नहीं खुल सका। जारी रखने के लिए इसी पिन से अनलॉक करें।';

  @override
  String get filesVaultSecurityUnavailable =>
      'Vault सुरक्षा अभी उपलब्ध नहीं है। कृपया फिर कोशिश करें।';

  @override
  String get filesVaultBiometricFallback =>
      'बायोमेट्रिक अनलॉक उपलब्ध नहीं है। जारी रखने के लिए पिन दर्ज करें।';

  @override
  String get filesVaultBiometricCancelled =>
      'बायोमेट्रिक अनलॉक रद्द किया गया। जारी रखने के लिए पिन दर्ज करें।';

  @override
  String get vaultIndexLoadFailed =>
      'Vault फ़ाइलें लोड नहीं हो सकीं। आपकी सुरक्षित फ़ाइलें अभी भी सुरक्षित हैं।';

  @override
  String get filesVaultOpenAction => 'वॉल्ट खोलें';

  @override
  String get filesVaultPinLengthError => 'ठीक 4 अंक दर्ज करें।';

  @override
  String get filesVaultDecoyPinLengthError =>
      '4 अंक दर्ज करें या डिकॉय पिन खाली छोड़ें।';

  @override
  String get filesVaultDecoyPinMatchError =>
      'डिकॉय पिन मुख्य पिन से अलग होना चाहिए।';

  @override
  String get filesVaultPinCreated => 'सुरक्षित वॉल्ट पिन बना दिया गया है।';

  @override
  String filesVaultLocked(int seconds) {
    return 'सुरक्षित वॉल्ट लॉक है। $seconds सेकंड बाद फिर कोशिश करें।';
  }

  @override
  String filesVaultWrongPin(int attempts) {
    return 'गलत पिन। $attempts प्रयास बाकी हैं।';
  }

  @override
  String get filesVaultWipeTitle => 'सुरक्षित वॉल्ट लॉक है';

  @override
  String get filesVaultWipeAttemptsExceeded => 'कई बार गलत पिन दर्ज किया गया।';

  @override
  String get filesVaultWipeDescription =>
      'आप लॉक समाप्त होने तक प्रतीक्षा कर सकते हैं, या वॉल्ट रीसेट करने के लिए सुरक्षित वॉल्ट की हर फ़ाइल और पिन स्थायी रूप से मिटा सकते हैं। इसे वापस नहीं किया जा सकता।';

  @override
  String get filesVaultWipeAction => 'वॉल्ट डेटा मिटाएँ';

  @override
  String get filesVaultWipeAuthTitle =>
      'सुरक्षित वॉल्ट डेटा मिटाने के लिए प्रमाणित करें';

  @override
  String get filesVaultWipeSuccess =>
      'सुरक्षित वॉल्ट डेटा मिटाकर रीसेट कर दिया गया।';

  @override
  String get filesVaultWipeFailed =>
      'सुरक्षित वॉल्ट रीसेट पूरा नहीं हुआ। फिर कोशिश करने से पहले अपना वॉल्ट जाँचें।';

  @override
  String get filesActionMoveToVault => 'सुरक्षित वॉल्ट में ले जाएँ';

  @override
  String get filesActionRename => 'फ़ाइल का नाम बदलें';

  @override
  String get filesActionShare => 'फ़ाइल साझा करें';

  @override
  String get filesActionDelete => 'फ़ाइल हटाएँ';

  @override
  String get filesRenameTitle => 'फ़ाइल का नाम बदलें';

  @override
  String get filesRenameHint => 'नया फ़ाइल नाम';

  @override
  String get filesRenameAction => 'नाम बदलें';

  @override
  String filesDeleteTitle(String filename) {
    return '$filename हटाएँ?';
  }

  @override
  String filesDeleteConfirmation(String filename) {
    return 'इससे $filename इस डिवाइस से हमेशा के लिए हट जाएगी।';
  }

  @override
  String get settingsClearCookiesTitle => 'कुकी साफ़ करें';

  @override
  String get settingsClearCookiesSubtitle =>
      'आपको वेबसाइटों में फिर से साइन इन करना पड़ सकता है';

  @override
  String get clearCookiesDialogTitle => 'सभी ब्राउज़र कुकी साफ़ करें?';

  @override
  String get clearCookiesDialogDescription =>
      'इससे VidKit में वेबसाइटों से आपका साइन आउट हो जाएगा। इतिहास, बुकमार्क और डाउनलोड की गई फ़ाइलें सुरक्षित रहेंगी।';

  @override
  String get clearCookiesConfirm => 'कुकी साफ़ करें';

  @override
  String get clearCookiesInProgress => 'ब्राउज़र कुकी साफ़ हो रही हैं';

  @override
  String get clearCookiesFailed =>
      'कुकी साफ़ नहीं की जा सकीं। कृपया फिर से प्रयास करें।';

  @override
  String get clearCookiesSuccess => 'ब्राउज़र कुकी साफ़ हो गईं।';

  @override
  String get settingsDownloadsStorageSection => 'डाउनलोड और स्टोरेज';

  @override
  String get settingsDownloadNotificationsTitle => 'डाउनलोड सूचनाएँ';

  @override
  String get settingsDownloadNotificationsSubtitle =>
      'डाउनलोड की प्रगति और पूरा होने या विफल होने की सूचना दिखाएँ';

  @override
  String get settingsBackgroundDownloadsTitle =>
      'बैकग्राउंड डाउनलोड की विश्वसनीयता';

  @override
  String get settingsBackgroundDownloadsSubtitle =>
      'लंबे डाउनलोड के लिए Android बैटरी सेटिंग देखें';

  @override
  String get batteryOptimizationDialogTitle => 'डाउनलोड में रुकावटें कम करें?';

  @override
  String get batteryOptimizationDialogDescription =>
      'बैटरी बचाने के लिए Android लंबे डाउनलोड रोक सकता है। आप चाहें तो सिस्टम बैटरी सेटिंग में VidKit की समीक्षा कर सकते हैं। बिना रोक-टोक बैकग्राउंड गतिविधि की अनुमति देने से अधिक बैटरी खर्च हो सकती है।';

  @override
  String get batteryOptimizationNotNow => 'अभी नहीं';

  @override
  String get batteryOptimizationOpenSettings => 'सेटिंग खोलें';

  @override
  String get batteryOptimizationAlreadyEnabled =>
      'VidKit को बैटरी ऑप्टिमाइज़ेशन के बिना चलने की अनुमति पहले से है।';

  @override
  String get batteryOptimizationSettingsOpened =>
      'बैटरी सेटिंग खुल गई। बैकग्राउंड गतिविधि की अनुमति देने के लिए VidKit चुनें।';

  @override
  String get batteryOptimizationUnsupported =>
      'बैटरी ऑप्टिमाइज़ेशन सेटिंग केवल Android पर उपलब्ध है।';

  @override
  String get batteryOptimizationOpenFailed =>
      'बैटरी सेटिंग नहीं खुल सकी। कृपया फिर से प्रयास करें।';

  @override
  String get settingsRetryFailedTitle => 'विफल डाउनलोड फिर आज़माएँ';

  @override
  String get settingsRetryFailedSubtitle =>
      'विफल डाउनलोड को फिर से कतार में रखें';

  @override
  String get settingsRetryFailedInProgress =>
      'विफल डाउनलोड फिर आज़माए जा रहे हैं';

  @override
  String get settingsRetryFailedNone =>
      'फिर आज़माने के लिए कोई विफल डाउनलोड नहीं है।';

  @override
  String settingsRetryFailedSuccess(int count) {
    return 'फिर कतार में रखे गए विफल डाउनलोड: $count।';
  }

  @override
  String settingsRetryFailedPartial(int retried, int failed) {
    return 'फिर कतार में रखे गए: $retried। फिर नहीं आज़माए जा सके: $failed।';
  }

  @override
  String get settingsRetryFailedError =>
      'विफल डाउनलोड को फिर कतार में नहीं रखा जा सका। कृपया फिर कोशिश करें।';

  @override
  String get settingsClearCompletedTitle => 'पूर्ण डाउनलोड रिकॉर्ड साफ़ करें';

  @override
  String get settingsClearCompletedSubtitle =>
      'डाउनलोड की गई फ़ाइलें इस डिवाइस पर बनी रहेंगी';

  @override
  String get settingsClearCompletedDialogTitle => 'पूर्ण रिकॉर्ड साफ़ करें?';

  @override
  String get settingsClearCompletedDialogDescription =>
      'यह सूची से केवल पूर्ण डाउनलोड रिकॉर्ड हटाता है। डाउनलोड की गई फ़ाइलें इस डिवाइस पर बनी रहेंगी।';

  @override
  String get settingsClearCompletedConfirm => 'रिकॉर्ड साफ़ करें';

  @override
  String get settingsClearCompletedInProgress =>
      'पूर्ण डाउनलोड रिकॉर्ड साफ़ किए जा रहे हैं';

  @override
  String get settingsClearCompletedNone =>
      'साफ़ करने के लिए कोई पूर्ण डाउनलोड रिकॉर्ड नहीं है।';

  @override
  String settingsClearCompletedSuccess(int count) {
    return 'साफ़ किए गए पूर्ण डाउनलोड रिकॉर्ड: $count।';
  }

  @override
  String settingsClearCompletedPartial(int cleared, int failed) {
    return 'साफ़ किए गए: $cleared। साफ़ नहीं किए जा सके: $failed।';
  }

  @override
  String get settingsClearCompletedError =>
      'पूर्ण डाउनलोड रिकॉर्ड साफ़ नहीं किए जा सके। कृपया फिर कोशिश करें।';

  @override
  String get settingsPrivacySecuritySection => 'गोपनीयता और सुरक्षा';

  @override
  String get settingsDiagnosticsSubtitle =>
      'वैकल्पिक। ऐप और डिवाइस की जानकारी, उपयोग इवेंट और क्रैश विवरण Google Firebase के साथ साझा करता है।';

  @override
  String get settingsDiagnosticsUpdating =>
      'डायग्नोस्टिक साझाकरण की पसंद अपडेट की जा रही है';

  @override
  String get settingsDiagnosticsUpdateFailed =>
      'डायग्नोस्टिक साझाकरण अपडेट नहीं हो सका। कृपया फिर कोशिश करें।';

  @override
  String get notificationPermissionTitle => 'डाउनलोड की जानकारी पाते रहें';

  @override
  String get notificationPermissionDescription =>
      'VidKit डाउनलोड की प्रगति दिखा सकता है और फ़ाइल पूरी होने या विफल होने पर बता सकता है। आप इसे बाद में सेटिंग्स में बदल सकते हैं।';

  @override
  String get notificationPermissionNotNow => 'अभी नहीं';

  @override
  String get notificationPermissionContinue => 'जारी रखें';

  @override
  String get notificationPermissionDenied =>
      'डाउनलोड सूचनाएँ बंद रहेंगी। आप उन्हें बाद में सिस्टम सेटिंग्स में चालू कर सकते हैं।';

  @override
  String get vaultLockedTitle => 'सुरक्षित वॉल्ट लॉक है';

  @override
  String get vaultLockedDescription =>
      'जारी रखने के लिए फिर से प्रमाणित करें या सुरक्षित वॉल्ट से बाहर जाएं।';

  @override
  String get vaultCurrentPinLabel => 'वर्तमान PIN';

  @override
  String get vaultUnlockAction => 'अनलॉक करें';

  @override
  String get vaultUseBiometricsAction => 'बायोमेट्रिक्स का उपयोग करें';

  @override
  String get vaultRestoring => 'बहाल किया जा रहा है…';

  @override
  String vaultFileOptions(String filename) {
    return '$filename के विकल्प';
  }

  @override
  String get vaultPlaySecureAction => 'सुरक्षित रूप से चलाएं';

  @override
  String get vaultRestoreAction => 'लाइब्रेरी में बहाल करें';

  @override
  String vaultRestoreCollisionMessage(String filename) {
    return '\"$filename\" नाम की फ़ाइल पहले से मौजूद है। इसे अलग कॉपी के रूप में बहाल करें?';
  }

  @override
  String vaultFilesProtected(int count) {
    return 'एन्क्रिप्टेड · $count फ़ाइलें सुरक्षित';
  }

  @override
  String get vaultSettingsTooltip => 'वॉल्ट सेटिंग';

  @override
  String get vaultSettingsAuthenticationTitle =>
      'वॉल्ट सेटिंग खोलने के लिए प्रमाणित करें';

  @override
  String get vaultAuthenticationTitle => 'वॉल्ट पहुंच प्रमाणित करें';

  @override
  String get vaultAuthenticateAction => 'प्रमाणित करें';

  @override
  String get vaultSettingsTitle => 'सुरक्षा सेटिंग';

  @override
  String get vaultSettingsLockedTitle => 'वॉल्ट सेटिंग लॉक हैं';

  @override
  String get vaultLeaveSettingsAction => 'वॉल्ट सेटिंग से बाहर जाएं';

  @override
  String get vaultPinManagementSection => 'PIN प्रबंधन';

  @override
  String get vaultChangePrimaryPinTitle => 'मुख्य PIN बदलें';

  @override
  String get vaultChangePrimaryPinSubtitle =>
      'निजी फाइलें अनलॉक करने के लिए उपयोग होता है';

  @override
  String get vaultSetDecoyPinTitle => 'छल PIN सेट करें';

  @override
  String get vaultSetDecoyPinSubtitle =>
      'मजबूर किए जाने पर खाली वॉल्ट खोलता है';

  @override
  String get vaultBiometricsSection => 'बायोमेट्रिक्स';

  @override
  String get vaultBiometricUnlockTitle => 'फिंगरप्रिंट या चेहरे से अनलॉक करें';

  @override
  String get vaultAuthenticatePinChangeTitle => 'PIN बदलाव प्रमाणित करें';

  @override
  String get vaultNewPrimaryPinHint => 'नया PIN (4 अंक)';

  @override
  String get vaultNewDecoyPinHint => 'छल PIN (4 अंक)';

  @override
  String get vaultPrimaryPinDescription =>
      'यह PIN आपकी निजी फाइलों वाला सुरक्षित वॉल्ट खोलता है।';

  @override
  String get vaultDecoyPinDescription =>
      'यदि कोई आपको अनलॉक करने के लिए मजबूर करे तो छल PIN खाली वॉल्ट खोलता है। यह मुख्य PIN से अलग होना चाहिए।';

  @override
  String get vaultPinUpdated => 'PIN अपडेट किया गया।';

  @override
  String get vaultCredentialUpdateFailed =>
      'PIN सहेजा नहीं जा सका। आपका पिछला PIN अभी भी सक्रिय है। फिर कोशिश करें।';

  @override
  String get vaultBiometricSupportUnavailable =>
      'इस डिवाइस पर बायोमेट्रिक अनलॉक उपलब्ध नहीं है।';

  @override
  String get vaultBiometricChecking => 'बायोमेट्रिक उपलब्धता जाँची जा रही है…';

  @override
  String get vaultBiometricEnableCancelled =>
      'बायोमेट्रिक सेटअप रद्द किया गया। सेटिंग बंद ही रहेगी।';

  @override
  String get vaultBiometricEnableFailed =>
      'बायोमेट्रिक अनलॉक अपडेट नहीं किया जा सका। फिर कोशिश करें।';

  @override
  String get vaultPrimaryDecoyMatchError =>
      'मुख्य पिन छल पिन से अलग होना चाहिए।';

  @override
  String get fakeVaultTitle => 'मेरे वीडियो';

  @override
  String get fakeVaultFlutterIntro => 'Flutter की मूल बातें';

  @override
  String get fakeVaultCookingBasics => 'खाना पकाने की मूल बातें';

  @override
  String get fakeVaultMorningExercise => 'सुबह का व्यायाम';

  @override
  String get playerBack => 'वापस';

  @override
  String get playerPictureInPicture => 'पिक्चर इन पिक्चर';

  @override
  String get playerMoreOptions => 'और प्लेबैक विकल्प';

  @override
  String get playerPrevious => 'पिछला वीडियो';

  @override
  String get playerNext => 'अगला वीडियो';

  @override
  String get playerPlaybackPosition => 'प्लेबैक स्थिति';

  @override
  String get playerPlaybackSpeed => 'प्लेबैक गति';

  @override
  String get playerLoading => 'वीडियो लोड हो रहा है…';

  @override
  String get playerErrorTitle => 'यह वीडियो चलाया नहीं जा सका';

  @override
  String get playerErrorDescription =>
      'फ़ाइल या कनेक्शन जाँचें, फिर दोबारा कोशिश करें।';

  @override
  String get playerRetry => 'दोबारा कोशिश करें';

  @override
  String playerTrackPosition(int current, int total, String name) {
    return '$current में से $total: $name';
  }

  @override
  String get playerMissingMediaTitle => 'मीडिया अब उपलब्ध नहीं है';

  @override
  String get playerMissingMediaDescription =>
      'यह फ़ाइल अब उपलब्ध नहीं है। इसे हटाने या दूसरी फ़ाइल चुनने के लिए प्लेलिस्ट पर लौटें।';

  @override
  String get playerReturnToPlaylist => 'प्लेलिस्ट पर लौटें';

  @override
  String get playerPictureInPictureFailed =>
      'पिक्चर-इन-पिक्चर अभी उपलब्ध नहीं है।';

  @override
  String playerBrightness(int value) {
    return 'चमक: $value%';
  }

  @override
  String playerVolume(int value) {
    return 'आवाज़: $value%';
  }

  @override
  String get batchMediaSheetLabel => 'डाउनलोड करने के लिए कई मीडिया आइटम चुनें';

  @override
  String batchMediaFound(int count) {
    return '$count मीडिया आइटम मिले';
  }

  @override
  String get batchSelectAll => 'सभी चुनें';

  @override
  String get batchDeselectAll => 'सभी का चयन हटाएँ';

  @override
  String get batchEmptyState => 'इस पेज पर कोई मीडिया नहीं मिला';

  @override
  String batchDownloadSelected(int count) {
    return 'डाउनलोड करें ($count)';
  }

  @override
  String get batchScanError => 'इस पेज को स्कैन नहीं किया जा सका।';

  @override
  String get batchScanRetry => 'फिर कोशिश करें';

  @override
  String get batchScanClose => 'बंद करें';

  @override
  String get batchScanStale => 'स्कैन के दौरान पेज बदल गया। फिर स्कैन करें।';

  @override
  String get batchRescan => 'फिर स्कैन करें';

  @override
  String batchQueueQueued(int count) {
    return '$count आइटम कतार में जोड़े गए।';
  }

  @override
  String batchQueueSummary(int accepted, int failed) {
    return 'कतार में $accepted; विफल $failed।';
  }

  @override
  String get batchQueueRetry => 'विफल फिर आज़माएँ';

  @override
  String get batchViewProgress => 'प्रगति देखें';

  @override
  String get batchDone => 'हो गया';

  @override
  String get filesSearchAction => 'फ़ाइलें खोजें';

  @override
  String get filesSearchHint => 'लाइब्रेरी फ़ाइलें खोजें...';

  @override
  String get filesSortTooltip => 'फ़ाइलें क्रमबद्ध करें';

  @override
  String get filesSortNewest => 'सबसे नया पहले';

  @override
  String get filesSortOldest => 'सबसे पुराना पहले';

  @override
  String get filesSortName => 'नाम (A–Z)';

  @override
  String get filesSortSize => 'सबसे बड़ा आकार';

  @override
  String get filesSelectAction => 'चुनें';

  @override
  String get filesSelectAllAction => 'सभी चुनें';

  @override
  String filesSelectedCount(int count) {
    return '$count चयनित';
  }

  @override
  String filesBulkDeleteTitle(int count) {
    return '$count फ़ाइलें हटाएं?';
  }

  @override
  String filesBulkDeleteConfirmation(int count) {
    return 'यह चुनी गई $count फ़ाइलों को इस डिवाइस से स्थायी रूप से हटा देगा।';
  }

  @override
  String filesBulkMoveTitle(int count) {
    return '$count फ़ाइलों को वॉल्ट में ले जाएं?';
  }

  @override
  String filesBulkDeletedCount(int count) {
    return '$count फ़ाइल(ें) हटाई गईं।';
  }

  @override
  String filesBulkMovedCount(int count) {
    return '$count फ़ाइल(ें) वॉल्ट में ले जाई गईं।';
  }

  @override
  String get filesActionViewImage => 'छवि देखें';

  @override
  String get downloadsConverting => 'MP3 में बदला जा रहा है…';

  @override
  String downloadsConvertingProgress(int progress) {
    return 'MP3 में बदला जा रहा है ($progress%)…';
  }

  @override
  String get downloadsPublishing => 'डिवाइस में सहेजा जा रहा है…';

  @override
  String get downloadsClearCompletedAction => 'पूर्ण हटाएं';

  @override
  String downloadsClearedCompletedMessage(int count) {
    return '$count पूर्ण रिकॉर्ड हटाए गए।';
  }

  @override
  String get deviceMediaAllAlbums => 'सभी वीडियो';

  @override
  String get deviceMediaAlbumLabel => 'एल्बम';

  @override
  String get deviceMediaRefresh => 'रीफ़्रेश करें';

  @override
  String get browserBookmarksSearchHint => 'बुकमार्क खोजें...';

  @override
  String get browserBookmarksNoMatches =>
      'आपकी खोज से कोई बुकमार्क मेल नहीं खाता।';

  @override
  String get browserStartPageBookmarkBlocked =>
      'बुकमार्क सहेजने से पहले एक वेबपेज खोलें।';

  @override
  String get settingsRateAppTitle => 'VidKit को रेट करें';

  @override
  String get settingsRateAppSubtitle => 'ऐप स्टोर पर अपनी समीक्षा साझा करें';

  @override
  String get downloadsNotificationDownloadingTitle =>
      'वीडियो डाउनलोड हो रहा है';

  @override
  String downloadsNotificationProcessing(String title) {
    return '$title (प्रोसेस हो रहा है)';
  }

  @override
  String get downloadsStoragePermissionRequired =>
      'सार्वजनिक फ़ोल्डरों में सहेजने के लिए संग्रहण अनुमति आवश्यक है';

  @override
  String get downloadsNetworkInterrupted => 'नेटवर्क कनेक्शन बाधित हुआ';

  @override
  String get downloadsInterruptedTapRetry =>
      'बाधित — पुनः प्रयास के लिए टैप करें';

  @override
  String get downloadsNotificationInterruptedTitle => 'डाउनलोड बाधित';

  @override
  String downloadsNotificationInterruptedBody(String title) {
    return '\"$title\" अधूरा है। पुनः प्रयास के लिए टैप करें।';
  }

  @override
  String downloadsCompletionError(String error) {
    return 'डाउनलोड पूरा नहीं हो सका: $error';
  }

  @override
  String downloadsInterruptedError(String error) {
    return 'डाउनलोड बाधित: $error';
  }

  @override
  String get downloadsFileNotFoundError => 'डाउनलोड की गई फ़ाइल नहीं मिली';

  @override
  String downloadsPersistConversionError(String error) {
    return 'रूपांतरण स्थिति सहेजी नहीं जा सकी: $error';
  }

  @override
  String get downloadsConversionFailed =>
      'डाउनलोड की गई फ़ाइल को MP3 में नहीं बदला जा सका';

  @override
  String downloadsPersistPublishError(String error) {
    return 'फ़ाइल स्थिति सहेजी नहीं जा सकी: $error';
  }

  @override
  String downloadsVerifyFileError(String error) {
    return 'सहेजी गई फ़ाइल सत्यापित नहीं हो सकी: $error';
  }

  @override
  String downloadsPrepareDestinationError(String error) {
    return 'सहेजने का स्थान तैयार नहीं किया जा सका: $error';
  }

  @override
  String downloadsSaveToDeviceError(String error) {
    return 'डिवाइस संग्रहण में फ़ाइल सहेजी नहीं जा सकी: $error';
  }

  @override
  String downloadsPersistCompleteError(String error) {
    return 'पूर्ण स्थिति सहेजी नहीं जा सकी: $error';
  }

  @override
  String get downloadsNotificationCompletedTitle => 'डाउनलोड पूर्ण हुआ';

  @override
  String downloadsRecoverConversionError(String error) {
    return 'रूपांतरण फिर से शुरू नहीं हो सका: $error';
  }

  @override
  String get downloadsSaveFailedTapRetry =>
      'सहेजना विफल — पुनः प्रयास के लिए टैप करें';

  @override
  String get downloadsNotificationSaveFailedTitle =>
      'डाउनलोड सहेजा नहीं जा सका';

  @override
  String downloadsDiscardError(String error) {
    return 'डाउनलोड रद्द नहीं किया जा सका: $error';
  }

  @override
  String get guideMockupBrowserTitle => 'VidKit ब्राउज़र';

  @override
  String get guideMockupVideoSites => 'वीडियो साइटें';

  @override
  String get shieldsPanelTitle => 'VidKit शील्ड्स';

  @override
  String get shieldsGlobalSubtitle => 'वैश्विक ब्राउज़र सुरक्षा';

  @override
  String get shieldsStatusUp => 'शील्ड्स चालू हैं';

  @override
  String get shieldsStatusDown => 'शील्ड्स बंद हैं';

  @override
  String get shieldsBlockedThisPage => 'इस पृष्ठ पर';

  @override
  String get shieldsBlockedTotal => 'कुल अवरोधित';

  @override
  String get shieldsProtectionLevelLabel => 'अवरोधन स्तर';

  @override
  String get shieldsLevelStandard => 'मानक';

  @override
  String get shieldsLevelStandardDesc =>
      'अधिकांश साइटों को तोड़े बिना विज्ञापन, ट्रैकर्स और पॉपअप रोकता है।';

  @override
  String get shieldsLevelAggressive => 'आक्रामक';

  @override
  String get shieldsLevelAggressiveDesc =>
      'थर्ड-पार्टी एनालिटिक्स ब्लॉकिंग और स्क्रॉल-लॉक रिकवरी जोड़ता है।';

  @override
  String get shieldsPopupsTitle => 'पॉपअप रोकें';

  @override
  String get shieldsPopupsDesc =>
      'इस साइट पर अनचाही पॉपअप विंडो खोलने से रोकें';

  @override
  String get shieldsTrackingParamsTitle => 'ट्रैकिंग पैरामीटर हटाएं';

  @override
  String get shieldsTrackingParamsDesc =>
      'लिंक से utm_*, fbclid और gclid ट्रैकर हटाएं';

  @override
  String get shieldsFingerprintTitle => 'फ़िंगरप्रिंट सुरक्षा और GPC';

  @override
  String get shieldsFingerprintDesc =>
      'Global Privacy Control भेजें और कैनवास/हार्डवेयर सिग्नल छिपाएं';

  @override
  String shieldsFilterListsStatus(int domains, int cosmetics) {
    return '$domains डोमेन · $cosmetics कॉस्मेटिक नियम';
  }

  @override
  String get shieldsUpdateFiltersAction => 'फ़िल्टर सूचियां अपडेट करें';

  @override
  String get shieldsUpdateFiltersSuccess => 'फ़िल्टर सूचियां अपडेट हो गईं';

  @override
  String get shieldsUpdateFiltersFailed => 'फ़िल्टर सूचियां अपडेट नहीं हो सकीं';

  @override
  String get filesFilterImage => 'छवियां';

  @override
  String get filesFilterImageName => 'छवि';

  @override
  String get downloadsOpenLibraryAction => 'लाइब्रेरी खोलें';

  @override
  String get settingsSaveLocationResetTooltip =>
      'डिफ़ॉल्ट फ़ोल्डर पर रीसेट करें';

  @override
  String get settingsSaveLocationResetSuccess =>
      'डिफ़ॉल्ट सहेजने का स्थान पुनर्स्थापित किया गया';
}
