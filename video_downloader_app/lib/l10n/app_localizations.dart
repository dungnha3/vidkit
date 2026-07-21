import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('hi'),
    Locale('vi'),
    Locale('zh'),
  ];

  /// Tên ứng dụng
  ///
  /// In vi, this message translates to:
  /// **'Video Downloader'**
  String get appTitle;

  /// No description provided for @navBrowser.
  ///
  /// In vi, this message translates to:
  /// **'Trình duyệt'**
  String get navBrowser;

  /// No description provided for @navDownloads.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống'**
  String get navDownloads;

  /// No description provided for @navVault.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật'**
  String get navVault;

  /// No description provided for @navSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get navSettings;

  /// No description provided for @settingsLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageVi.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get settingsLanguageVi;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In vi, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @downloadsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có video nào'**
  String get downloadsEmpty;

  /// No description provided for @downloadsPaused.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạm dừng'**
  String get downloadsPaused;

  /// No description provided for @downloadsCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành'**
  String get downloadsCompleted;

  /// No description provided for @downloadsFailed.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi tải xuống'**
  String get downloadsFailed;

  /// No description provided for @actionResume.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get actionResume;

  /// No description provided for @actionPause.
  ///
  /// In vi, this message translates to:
  /// **'Tạm dừng'**
  String get actionPause;

  /// No description provided for @actionCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get actionDelete;

  /// No description provided for @actionCopyLink.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép liên kết'**
  String get actionCopyLink;

  /// No description provided for @settingsTheme.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện'**
  String get settingsTheme;

  /// No description provided for @settingsThemeDark.
  ///
  /// In vi, this message translates to:
  /// **'Tối'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In vi, this message translates to:
  /// **'Sáng'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống'**
  String get settingsThemeSystem;

  /// No description provided for @vaultPinPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã PIN'**
  String get vaultPinPrompt;

  /// No description provided for @vaultSetupPin.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mã PIN mới'**
  String get vaultSetupPin;

  /// No description provided for @vaultConfirmPin.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mã PIN'**
  String get vaultConfirmPin;

  /// No description provided for @vaultWrongPin.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN không đúng'**
  String get vaultWrongPin;

  /// No description provided for @browserSearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập URL hoặc tìm kiếm...'**
  String get browserSearchHint;

  /// No description provided for @browserAdblockTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chặn quảng cáo'**
  String get browserAdblockTitle;

  /// No description provided for @browserAdblockDesc.
  ///
  /// In vi, this message translates to:
  /// **'Chặn quảng cáo và theo dõi trên các trang web'**
  String get browserAdblockDesc;

  /// No description provided for @clipboardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bộ nhớ tạm'**
  String get clipboardTitle;

  /// No description provided for @clipboardSub.
  ///
  /// In vi, this message translates to:
  /// **'Tải liên kết vừa sao chép'**
  String get clipboardSub;

  /// No description provided for @pauseAll.
  ///
  /// In vi, this message translates to:
  /// **'Tạm dừng tất cả'**
  String get pauseAll;

  /// No description provided for @resumeAll.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục tất cả'**
  String get resumeAll;

  /// No description provided for @queuedTasks.
  ///
  /// In vi, this message translates to:
  /// **'{count} tác vụ đang chờ'**
  String queuedTasks(int count);

  /// No description provided for @vaultTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật'**
  String get vaultTitle;

  /// No description provided for @vaultLocked.
  ///
  /// In vi, this message translates to:
  /// **'Đã khóa'**
  String get vaultLocked;

  /// No description provided for @vaultUnlockPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã PIN để mở khóa'**
  String get vaultUnlockPrompt;

  /// No description provided for @browserHome.
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get browserHome;

  /// No description provided for @browserBookmarks.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu'**
  String get browserBookmarks;

  /// No description provided for @browserHistory.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử'**
  String get browserHistory;

  /// No description provided for @vaultDecrypting.
  ///
  /// In vi, this message translates to:
  /// **'Đang giải mã an toàn...'**
  String get vaultDecrypting;

  /// No description provided for @vaultDecryptError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi phát tệp bảo mật: {error}'**
  String vaultDecryptError(String error);

  /// No description provided for @actionDeletePermanently.
  ///
  /// In vi, this message translates to:
  /// **'Xóa Vĩnh Viễn'**
  String get actionDeletePermanently;

  /// No description provided for @vaultDeleteConfirmMsg.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có chắc chắn muốn xóa vĩnh viễn tệp này khỏi thư mục bảo mật không?'**
  String get vaultDeleteConfirmMsg;

  /// No description provided for @vaultRestoreError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi khôi phục: {error}'**
  String vaultRestoreError(String error);

  /// No description provided for @vaultEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục bảo mật trống'**
  String get vaultEmpty;

  /// No description provided for @vaultEmptySub.
  ///
  /// In vi, this message translates to:
  /// **'Các video được bảo mật sẽ hiển thị ở đây'**
  String get vaultEmptySub;

  /// No description provided for @actionRestore.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục'**
  String get actionRestore;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'hi', 'vi', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'hi':
      return AppLocalizationsHi();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
