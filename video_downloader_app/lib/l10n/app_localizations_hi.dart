// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'वीडियो डाउनलोडर';

  @override
  String get navBrowser => 'ब्राउज़र';

  @override
  String get navDownloads => 'डाउनलोड';

  @override
  String get navVault => 'वॉल्ट';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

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
  String get actionDelete => 'हटाएं';

  @override
  String get actionCopyLink => 'लिंक कॉपी करें';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsThemeDark => 'डार्क';

  @override
  String get settingsThemeLight => 'लाइट';

  @override
  String get settingsThemeSystem => 'सिस्टम';

  @override
  String get vaultPinPrompt => 'पिन दर्ज करें';

  @override
  String get vaultSetupPin => 'नया पिन सेट करें';

  @override
  String get vaultConfirmPin => 'पिन की पुष्टि करें';

  @override
  String get vaultWrongPin => 'गलत पिन';

  @override
  String get browserSearchHint => 'URL दर्ज करें या खोजें...';

  @override
  String get browserAdblockTitle => 'विज्ञापन अवरोधक';

  @override
  String get browserAdblockDesc => 'वेबसाइटों पर विज्ञापनों को ब्लॉक करें';

  @override
  String get clipboardTitle => 'क्लिपबोर्ड';

  @override
  String get clipboardSub => 'कॉपी किया गया लिंक डाउनलोड करें';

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
  String get vaultLocked => 'लॉक है';

  @override
  String get vaultUnlockPrompt => 'अनलॉक करने के लिए पिन दर्ज करें';

  @override
  String get browserHome => 'होम';

  @override
  String get browserBookmarks => 'बुकमार्क';

  @override
  String get browserHistory => 'इतिहास';

  @override
  String get vaultDecrypting => 'सुरक्षित रूप से डिक्रिप्ट किया जा रहा है...';

  @override
  String vaultDecryptError(String error) {
    return 'सुरक्षित फ़ाइल प्लेबैक त्रुटि: $error';
  }

  @override
  String get actionDeletePermanently => 'स्थायी रूप से हटाएं';

  @override
  String get vaultDeleteConfirmMsg =>
      'क्या आप वाकई इस फ़ाइल को वॉल्ट से हटाना चाहते हैं?';

  @override
  String vaultRestoreError(String error) {
    return 'पुनर्स्थापना त्रुटि: $error';
  }

  @override
  String get vaultEmpty => 'वॉल्ट खाली है';

  @override
  String get vaultEmptySub => 'सुरक्षित वीडियो यहां दिखाई देंगे';

  @override
  String get actionRestore => 'पुनर्स्थापित करें';

  @override
  String get onboardingNext => 'Tiếp tục';

  @override
  String get onboardingSkip => 'Bỏ qua';

  @override
  String get onboardingTermsAgree => 'Tôi đồng ý với ';

  @override
  String get onboardingTerms => 'Điều khoản dịch vụ';

  @override
  String get onboardingPrivacy => 'Chính sách bảo mật';

  @override
  String get onboardingAgreePrompt =>
      'Vui lòng đồng ý với Điều khoản Dịch vụ để tiếp tục';

  @override
  String get onboardingStartTrial => 'Dùng thử Pro 3 ngày miễn phí';

  @override
  String get onboardingContinueFree => 'Tiếp tục với bản Free';

  @override
  String get onboardingTrialActive =>
      '🎉 Đã kích hoạt 3 ngày dùng thử Pro! Tận hưởng trọn vẹn mọi tính năng cao cấp.';

  @override
  String get onboardingFreeVsProTitle => 'Chọn gói dịch vụ của bạn';

  @override
  String get onboardingFeatureNoAds => 'Không quảng cáo';

  @override
  String get onboardingFeature4K => 'Tải video 4K/HD';

  @override
  String get onboardingFeatureVault => 'Thư mục bảo mật';

  @override
  String get onboardingFeatureTabs => 'Số Tab không giới hạn';

  @override
  String get onboardingFeatureFree => 'Bản Free';

  @override
  String get onboardingFeaturePro => 'Bản Pro';

  @override
  String get onboardingFeatureAdUnlock => 'Xem QC mở 24h';

  @override
  String get onboardingFeatureUnlimited => 'Không giới hạn';

  @override
  String get onboardingFeatureLimit3 => 'Tối đa 3 tab';

  @override
  String get onboardingFeatureStandard => 'Chất lượng thường';

  @override
  String get slide1Title => 'Duyệt web thông minh';

  @override
  String get slide1Desc =>
      'Tìm kiếm và lướt các trang web yêu thích với trình duyệt tích hợp an toàn.';

  @override
  String get slide2Title => 'Tự động bắt link video';

  @override
  String get slide2Desc =>
      'Chỉ cần phát video, ứng dụng sẽ tự động dò tìm liên kết tải xuống lập tức.';

  @override
  String get slide3Title => 'Tải chất lượng cao & Bảo mật';

  @override
  String get slide3Desc =>
      'Tự chọn chất lượng tải xuống và lưu trữ mã hóa riêng tư trong Thư mục bảo mật.';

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
  String get feedbackSuccess =>
      'आपकी प्रतिक्रिया के लिए धन्यवाद! हम जल्द से जल्द समीक्षा और सुधार करेंगे।';

  @override
  String get downloadsProTip =>
      'सुझाव: डाउनलोड गति को 8 गुना तक बढ़ाने के लिए प्रो में अपग्रेड करें!';

  @override
  String get downloadsEmptyDesc =>
      'ब्राउज़र से आपके द्वारा डाउनलोड किए गए वीडियो यहां दिखाई देंगे और प्रबंधित किए जाएंगे।';

  @override
  String get downloadsActive => 'डाउनलोड हो रहा है';

  @override
  String get downloadsDoneTitle => 'पूरा हुआ';

  @override
  String get downloadsWaitingMax =>
      'प्रतीक्षा कर रहा है... (अधिकतम 3 समवर्ती डाउनलोड)';

  @override
  String get downloadsStarting => 'शुरू हो रहा है...';

  @override
  String get downloadsSpeedPrefix => 'गति: ';

  @override
  String get legalNoYtTitle => 'YouTube समर्थित नहीं है';

  @override
  String get legalNoYtDesc =>
      'Google सेवा की शर्तों के कारण, YouTube से डाउनलोड समर्थित नहीं है।';

  @override
  String get legalGotIt => 'मुझे समझ आ गया';

  @override
  String get legalCopyrightTitle => 'कॉपीराइट पुष्टि';

  @override
  String get legalCopyrightDesc => 'and';

  @override
  String get legalDecline => 'अस्वीकार करें';

  @override
  String get legalAgree => 'सहमत';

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
