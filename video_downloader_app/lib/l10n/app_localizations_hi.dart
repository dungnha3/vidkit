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
}
