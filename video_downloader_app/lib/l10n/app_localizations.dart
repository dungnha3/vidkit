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
  /// **'Trang chủ'**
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

  /// No description provided for @onboardingNext.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get onboardingNext;

  /// No description provided for @onboardingSkip.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get onboardingSkip;

  /// No description provided for @onboardingTermsAgree.
  ///
  /// In vi, this message translates to:
  /// **'Tôi đồng ý với '**
  String get onboardingTermsAgree;

  /// No description provided for @onboardingTerms.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản dịch vụ'**
  String get onboardingTerms;

  /// No description provided for @onboardingPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách bảo mật'**
  String get onboardingPrivacy;

  /// No description provided for @onboardingAgreePrompt.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng đồng ý với Điều khoản Dịch vụ để tiếp tục'**
  String get onboardingAgreePrompt;

  /// No description provided for @onboardingStartTrial.
  ///
  /// In vi, this message translates to:
  /// **'Dùng thử Pro 3 ngày miễn phí'**
  String get onboardingStartTrial;

  /// No description provided for @onboardingContinueFree.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với bản Free'**
  String get onboardingContinueFree;

  /// No description provided for @onboardingTrialActive.
  ///
  /// In vi, this message translates to:
  /// **'🎉 Đã kích hoạt 3 ngày dùng thử Pro! Tận hưởng trọn vẹn mọi tính năng cao cấp.'**
  String get onboardingTrialActive;

  /// No description provided for @onboardingFreeVsProTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói dịch vụ của bạn'**
  String get onboardingFreeVsProTitle;

  /// No description provided for @onboardingFeatureNoAds.
  ///
  /// In vi, this message translates to:
  /// **'Không quảng cáo'**
  String get onboardingFeatureNoAds;

  /// No description provided for @onboardingFeature4K.
  ///
  /// In vi, this message translates to:
  /// **'Tải video 4K/HD'**
  String get onboardingFeature4K;

  /// No description provided for @onboardingFeatureVault.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục bảo mật'**
  String get onboardingFeatureVault;

  /// No description provided for @onboardingFeatureTabs.
  ///
  /// In vi, this message translates to:
  /// **'Số Tab không giới hạn'**
  String get onboardingFeatureTabs;

  /// No description provided for @onboardingFeatureFree.
  ///
  /// In vi, this message translates to:
  /// **'Bản Free'**
  String get onboardingFeatureFree;

  /// No description provided for @onboardingFeaturePro.
  ///
  /// In vi, this message translates to:
  /// **'Bản Pro'**
  String get onboardingFeaturePro;

  /// No description provided for @onboardingFeatureAdUnlock.
  ///
  /// In vi, this message translates to:
  /// **'Xem QC mở 24h'**
  String get onboardingFeatureAdUnlock;

  /// No description provided for @onboardingFeatureUnlimited.
  ///
  /// In vi, this message translates to:
  /// **'Không giới hạn'**
  String get onboardingFeatureUnlimited;

  /// No description provided for @onboardingFeatureLimit3.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 3 tab'**
  String get onboardingFeatureLimit3;

  /// No description provided for @onboardingFeatureStandard.
  ///
  /// In vi, this message translates to:
  /// **'Chất lượng thường'**
  String get onboardingFeatureStandard;

  /// No description provided for @slide1Title.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt web thông minh'**
  String get slide1Title;

  /// No description provided for @slide1Desc.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm và lướt các trang web yêu thích với trình duyệt tích hợp an toàn.'**
  String get slide1Desc;

  /// No description provided for @slide2Title.
  ///
  /// In vi, this message translates to:
  /// **'Tự động bắt link video'**
  String get slide2Title;

  /// No description provided for @slide2Desc.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ cần phát video, ứng dụng sẽ tự động dò tìm liên kết tải xuống lập tức.'**
  String get slide2Desc;

  /// No description provided for @slide3Title.
  ///
  /// In vi, this message translates to:
  /// **'Tải chất lượng cao & Bảo mật'**
  String get slide3Title;

  /// No description provided for @slide3Desc.
  ///
  /// In vi, this message translates to:
  /// **'Tự chọn chất lượng tải xuống và lưu trữ mã hóa riêng tư trong Thư mục bảo mật.'**
  String get slide3Desc;

  /// No description provided for @splashSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'DUYỆT · LƯU · SẮP XẾP'**
  String get splashSubtitle;

  /// No description provided for @tabSuspendedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tab đã tạm dừng để tiết kiệm bộ nhớ'**
  String get tabSuspendedTitle;

  /// No description provided for @tabSuspendedDesc.
  ///
  /// In vi, this message translates to:
  /// **'Chạm để tự động tải lại trang'**
  String get tabSuspendedDesc;

  /// No description provided for @tabReloadAction.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại trang'**
  String get tabReloadAction;

  /// No description provided for @feedbackTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi'**
  String get feedbackTitle;

  /// No description provided for @feedbackSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Cảm ơn phản hồi của bạn! Chúng tôi sẽ xem xét và cải tiến sớm nhất.'**
  String get feedbackSuccess;

  /// No description provided for @downloadsProTip.
  ///
  /// In vi, this message translates to:
  /// **'Mẹo: Nâng cấp Pro để tăng tốc tải video nhanh gấp 8 lần!'**
  String get downloadsProTip;

  /// No description provided for @downloadsEmptyDesc.
  ///
  /// In vi, this message translates to:
  /// **'Các video bạn tải từ trình duyệt sẽ xuất hiện và được quản lý tại đây.'**
  String get downloadsEmptyDesc;

  /// No description provided for @downloadsActive.
  ///
  /// In vi, this message translates to:
  /// **'ĐANG TẢI'**
  String get downloadsActive;

  /// No description provided for @downloadsDoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'HOÀN TẤT'**
  String get downloadsDoneTitle;

  /// No description provided for @downloadsWaitingMax.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ... (Tải tối đa 3 video cùng lúc)'**
  String get downloadsWaitingMax;

  /// No description provided for @downloadsStarting.
  ///
  /// In vi, this message translates to:
  /// **'Đang bắt đầu...'**
  String get downloadsStarting;

  /// No description provided for @downloadsSpeedPrefix.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ: '**
  String get downloadsSpeedPrefix;

  /// No description provided for @legalNoYtTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không hỗ trợ tải từ YouTube'**
  String get legalNoYtTitle;

  /// No description provided for @legalNoYtDesc.
  ///
  /// In vi, this message translates to:
  /// **'Do điều khoản dịch vụ của Google và chính sách của Play Store, ứng dụng không hỗ trợ tải video từ YouTube.'**
  String get legalNoYtDesc;

  /// No description provided for @legalGotIt.
  ///
  /// In vi, this message translates to:
  /// **'Tôi đã hiểu'**
  String get legalGotIt;

  /// No description provided for @legalCopyrightTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận Bản quyền'**
  String get legalCopyrightTitle;

  /// No description provided for @legalCopyrightDesc.
  ///
  /// In vi, this message translates to:
  /// **'Tôi cam kết chỉ tải các nội dung mà tôi có quyền sử dụng hoặc được phép tải xuống.'**
  String get legalCopyrightDesc;

  /// No description provided for @legalDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get legalDecline;

  /// No description provided for @legalAgree.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get legalAgree;

  /// No description provided for @diagnosticsConsentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ dữ liệu chẩn đoán'**
  String get diagnosticsConsentTitle;

  /// No description provided for @diagnosticsConsentSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn; có thể thay đổi trong Cài đặt.'**
  String get diagnosticsConsentSubtitle;

  /// No description provided for @operationFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hoàn tất thao tác. Vui lòng thử lại.'**
  String get operationFailed;

  /// No description provided for @contentLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải nội dung.'**
  String get contentLoadFailed;

  /// No description provided for @vaultPlaybackFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở tệp bảo mật.'**
  String get vaultPlaybackFailed;

  /// No description provided for @vaultRestoreFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể khôi phục tệp.'**
  String get vaultRestoreFailed;

  /// No description provided for @fileMoveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể di chuyển tệp.'**
  String get fileMoveFailed;

  /// No description provided for @fileRenameFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể đổi tên tệp.'**
  String get fileRenameFailed;

  /// No description provided for @fileDeleteFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xóa tệp.'**
  String get fileDeleteFailed;

  /// No description provided for @cacheCleanupFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể dọn dẹp bộ nhớ đệm.'**
  String get cacheCleanupFailed;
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
