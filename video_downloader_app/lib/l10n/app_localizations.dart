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

  /// No description provided for @fileMutationRecoveryPending.
  ///
  /// In vi, this message translates to:
  /// **'Một thay đổi tệp cần được phục hồi. Thử lại chỉ sửa các danh sách đã lưu, không lặp thao tác tệp. Nếu thông báo còn xuất hiện, chưa thể xác nhận kết quả bị gián đoạn; hãy kiểm tra tệp trước khi thao tác lại.'**
  String get fileMutationRecoveryPending;

  /// Tên ứng dụng
  ///
  /// In vi, this message translates to:
  /// **'VidKit - Video Downloader & Tool'**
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

  /// No description provided for @navFiles.
  ///
  /// In vi, this message translates to:
  /// **'Thư viện'**
  String get navFiles;

  /// No description provided for @navSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get navSettings;

  /// No description provided for @settingsHelpAboutSection.
  ///
  /// In vi, this message translates to:
  /// **'Trợ giúp & giới thiệu'**
  String get settingsHelpAboutSection;

  /// No description provided for @settingsLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get settingsLanguage;

  /// No description provided for @settingsChooseLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngôn ngữ'**
  String get settingsChooseLanguage;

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

  /// No description provided for @settingsLanguageEs.
  ///
  /// In vi, this message translates to:
  /// **'Español'**
  String get settingsLanguageEs;

  /// No description provided for @settingsLanguageZh.
  ///
  /// In vi, this message translates to:
  /// **'中文'**
  String get settingsLanguageZh;

  /// No description provided for @settingsLanguageHi.
  ///
  /// In vi, this message translates to:
  /// **'हिन्दी'**
  String get settingsLanguageHi;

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

  /// No description provided for @actionRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get actionRetry;

  /// No description provided for @actionCreate.
  ///
  /// In vi, this message translates to:
  /// **'Tạo'**
  String get actionCreate;

  /// No description provided for @actionSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get actionSave;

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

  /// No description provided for @settingsThemeSystemDescription.
  ///
  /// In vi, this message translates to:
  /// **'Tự động theo giao diện của thiết bị'**
  String get settingsThemeSystemDescription;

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

  /// No description provided for @vaultSetupPin.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mã PIN mới'**
  String get vaultSetupPin;

  /// No description provided for @browserSearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập URL hoặc tìm kiếm...'**
  String get browserSearchHint;

  /// No description provided for @browserSearchSuggestionsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Nhập để tìm kiếm…'**
  String get browserSearchSuggestionsEmpty;

  /// No description provided for @browserSuggestionAction.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm hoặc mở {suggestion}'**
  String browserSuggestionAction(String suggestion);

  /// No description provided for @browserDetectedMediaAction.
  ///
  /// In vi, this message translates to:
  /// **'Tải video đã phát hiện'**
  String get browserDetectedMediaAction;

  /// No description provided for @browserBackAction.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get browserBackAction;

  /// No description provided for @browserAddressBarLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thanh địa chỉ và tìm kiếm'**
  String get browserAddressBarLabel;

  /// No description provided for @browserOpenTabsAction.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Mở {count} tab}}'**
  String browserOpenTabsAction(int count);

  /// No description provided for @browserRunningDownloadsLabel.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Đang tải {count} mục}}'**
  String browserRunningDownloadsLabel(int count);

  /// No description provided for @browserMenuAction.
  ///
  /// In vi, this message translates to:
  /// **'Mở menu trình duyệt'**
  String get browserMenuAction;

  /// No description provided for @browserHistoryAction.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử'**
  String get browserHistoryAction;

  /// No description provided for @browserAddBookmarkAction.
  ///
  /// In vi, this message translates to:
  /// **'Thêm dấu trang'**
  String get browserAddBookmarkAction;

  /// No description provided for @browserBookmarkNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên'**
  String get browserBookmarkNameLabel;

  /// No description provided for @browserBookmarkFolderLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục'**
  String get browserBookmarkFolderLabel;

  /// No description provided for @browserBookmarkRootFolder.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục gốc'**
  String get browserBookmarkRootFolder;

  /// No description provided for @browserBookmarkNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên dấu trang'**
  String get browserBookmarkNameRequired;

  /// No description provided for @browserBookmarkSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu dấu trang'**
  String get browserBookmarkSaved;

  /// No description provided for @browserBookmarkDuplicate.
  ///
  /// In vi, this message translates to:
  /// **'Trang này đã được lưu dấu trang. Không có thay đổi nào.'**
  String get browserBookmarkDuplicate;

  /// No description provided for @browserManageBookmarksAction.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý dấu trang'**
  String get browserManageBookmarksAction;

  /// No description provided for @browserDownloadStorageSettingsAction.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt tải xuống và bộ nhớ'**
  String get browserDownloadStorageSettingsAction;

  /// No description provided for @browserUserGuideAction.
  ///
  /// In vi, this message translates to:
  /// **'Hướng dẫn sử dụng'**
  String get browserUserGuideAction;

  /// No description provided for @browserAddTabAction.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tab mới'**
  String get browserAddTabAction;

  /// No description provided for @browserCloseTabAction.
  ///
  /// In vi, this message translates to:
  /// **'Đóng tab'**
  String get browserCloseTabAction;

  /// No description provided for @browserTabsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tab'**
  String get browserTabsTitle;

  /// No description provided for @browserNoOpenTabs.
  ///
  /// In vi, this message translates to:
  /// **'Không có tab nào đang mở'**
  String get browserNoOpenTabs;

  /// No description provided for @browserQuickLinksTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lối tắt'**
  String get browserQuickLinksTitle;

  /// No description provided for @browserToolsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Công cụ'**
  String get browserToolsTitle;

  /// No description provided for @browserAudioDownloadTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tải âm thanh'**
  String get browserAudioDownloadTitle;

  /// No description provided for @browserAudioDownloadSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Trích xuất MP3'**
  String get browserAudioDownloadSubtitle;

  /// No description provided for @browserCompressVideoTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nén video'**
  String get browserCompressVideoTitle;

  /// No description provided for @browserCompressVideoSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Giảm dung lượng'**
  String get browserCompressVideoSubtitle;

  /// No description provided for @browserComingSoon.
  ///
  /// In vi, this message translates to:
  /// **'Sắp ra mắt'**
  String get browserComingSoon;

  /// No description provided for @browserDownloadOptionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn chất lượng'**
  String get browserDownloadOptionsTitle;

  /// No description provided for @downloadOptionsVideoStarted.
  ///
  /// In vi, this message translates to:
  /// **'Đã bắt đầu tải video trong nền.'**
  String get downloadOptionsVideoStarted;

  /// No description provided for @downloadOptionsAudioStarted.
  ///
  /// In vi, this message translates to:
  /// **'Đã bắt đầu tải âm thanh. Tệp sẽ được chuyển sang MP3.'**
  String get downloadOptionsAudioStarted;

  /// No description provided for @downloadOptionsViewProgress.
  ///
  /// In vi, this message translates to:
  /// **'XEM TIẾN TRÌNH'**
  String get downloadOptionsViewProgress;

  /// No description provided for @downloadOptionsStreamingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Video trực tuyến'**
  String get downloadOptionsStreamingTitle;

  /// No description provided for @downloadOptionsNoFormats.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy định dạng phù hợp'**
  String get downloadOptionsNoFormats;

  /// No description provided for @downloadOptionsAudioStandard.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu chuẩn (128 kbps)'**
  String get downloadOptionsAudioStandard;

  /// No description provided for @downloadOptionsAudioHigh.
  ///
  /// In vi, this message translates to:
  /// **'Chất lượng cao (256 kbps)'**
  String get downloadOptionsAudioHigh;

  /// No description provided for @downloadOptionsAudioStudio.
  ///
  /// In vi, this message translates to:
  /// **'Chất lượng phòng thu (320 kbps)'**
  String get downloadOptionsAudioStudio;

  /// No description provided for @downloadOptionsDetectedStream.
  ///
  /// In vi, this message translates to:
  /// **'Luồng media đã phát hiện'**
  String get downloadOptionsDetectedStream;

  /// No description provided for @downloadOptionsFormat.
  ///
  /// In vi, this message translates to:
  /// **'Định dạng: {format}'**
  String downloadOptionsFormat(String format);

  /// No description provided for @downloadOptionsResolution.
  ///
  /// In vi, this message translates to:
  /// **'Độ phân giải: {resolution}'**
  String downloadOptionsResolution(String resolution);

  /// No description provided for @downloadOptionsEstimatedSize.
  ///
  /// In vi, this message translates to:
  /// **'Dung lượng ước tính: {size} MB'**
  String downloadOptionsEstimatedSize(int size);

  /// No description provided for @downloadOptionsRequiresAccess.
  ///
  /// In vi, this message translates to:
  /// **'Cần Pro hoặc lượt mở khóa cho một video'**
  String get downloadOptionsRequiresAccess;

  /// No description provided for @downloadOptionsIncluded.
  ///
  /// In vi, this message translates to:
  /// **'Đã bao gồm'**
  String get downloadOptionsIncluded;

  /// No description provided for @downloadOptionsVideoTab.
  ///
  /// In vi, this message translates to:
  /// **'Video (MP4)'**
  String get downloadOptionsVideoTab;

  /// No description provided for @downloadOptionsAudioTab.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh (MP3)'**
  String get downloadOptionsAudioTab;

  /// No description provided for @browserChooseDownloadPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Chọn nội dung cần tải'**
  String get browserChooseDownloadPrompt;

  /// No description provided for @browserDetectedVideos.
  ///
  /// In vi, this message translates to:
  /// **'Đã phát hiện {count} video'**
  String browserDetectedVideos(int count);

  /// No description provided for @browserBatchGrabberTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tải hàng loạt'**
  String get browserBatchGrabberTitle;

  /// No description provided for @browserBatchGrabberSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Lấy tất cả nội dung đa phương tiện trên trang này'**
  String get browserBatchGrabberSubtitle;

  /// No description provided for @browserUnknownSource.
  ///
  /// In vi, this message translates to:
  /// **'Nguồn không xác định'**
  String get browserUnknownSource;

  /// No description provided for @browserVideoFrom.
  ///
  /// In vi, this message translates to:
  /// **'Video từ {source}'**
  String browserVideoFrom(String source);

  /// No description provided for @browserChooseQualityAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn chất lượng'**
  String get browserChooseQualityAction;

  /// No description provided for @browserBatchScanning.
  ///
  /// In vi, this message translates to:
  /// **'Đang quét nội dung trên trang…'**
  String get browserBatchScanning;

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
  /// **'Phát hiện liên kết từ bộ nhớ tạm'**
  String get clipboardTitle;

  /// No description provided for @clipboardSub.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra liên kết đã sao chép trên thiết bị khi bạn quay lại VidKit'**
  String get clipboardSub;

  /// No description provided for @settingsBrowserSection.
  ///
  /// In vi, this message translates to:
  /// **'Trình duyệt'**
  String get settingsBrowserSection;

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

  /// No description provided for @browserBookmarks.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu'**
  String get browserBookmarks;

  /// No description provided for @browserBookmarksNestedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục dấu trang'**
  String get browserBookmarksNestedTitle;

  /// No description provided for @browserCreateFolderAction.
  ///
  /// In vi, this message translates to:
  /// **'Tạo thư mục'**
  String get browserCreateFolderAction;

  /// No description provided for @browserFolderNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên thư mục'**
  String get browserFolderNameLabel;

  /// No description provided for @browserFolderNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên thư mục'**
  String get browserFolderNameRequired;

  /// No description provided for @browserFolderCreated.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo thư mục'**
  String get browserFolderCreated;

  /// No description provided for @browserRenameAction.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên'**
  String get browserRenameAction;

  /// No description provided for @browserNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên'**
  String get browserNameRequired;

  /// No description provided for @browserNameUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật tên'**
  String get browserNameUpdated;

  /// No description provided for @browserEditUrlAction.
  ///
  /// In vi, this message translates to:
  /// **'Sửa URL'**
  String get browserEditUrlAction;

  /// No description provided for @browserUrlLabel.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ web'**
  String get browserUrlLabel;

  /// No description provided for @browserUrlRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập URL'**
  String get browserUrlRequired;

  /// No description provided for @browserUrlInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Nhập URL HTTP hoặc HTTPS hợp lệ'**
  String get browserUrlInvalid;

  /// No description provided for @browserUrlUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật liên kết'**
  String get browserUrlUpdated;

  /// No description provided for @browserMoveAction.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển'**
  String get browserMoveAction;

  /// No description provided for @browserMoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển đến'**
  String get browserMoveTitle;

  /// No description provided for @browserCurrentLocation.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí hiện tại'**
  String get browserCurrentLocation;

  /// No description provided for @browserMoved.
  ///
  /// In vi, this message translates to:
  /// **'Đã di chuyển'**
  String get browserMoved;

  /// No description provided for @browserDeleteAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get browserDeleteAction;

  /// No description provided for @browserDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa {name}?'**
  String browserDeleteTitle(String name);

  /// No description provided for @browserDeleteBookmarkConfirmation.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này sẽ xóa vĩnh viễn dấu trang này.'**
  String get browserDeleteBookmarkConfirmation;

  /// No description provided for @browserDeleteFolderConfirmation.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này sẽ xóa vĩnh viễn thư mục này và mọi nội dung bên trong.'**
  String get browserDeleteFolderConfirmation;

  /// No description provided for @browserDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa'**
  String get browserDeleted;

  /// No description provided for @browserBookmarksLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải dấu trang'**
  String get browserBookmarksLoading;

  /// No description provided for @browserBookmarksEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dấu trang'**
  String get browserBookmarksEmpty;

  /// No description provided for @browserBookmarkOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn cho {title}'**
  String browserBookmarkOptions(String title);

  /// No description provided for @browserOpenFolderAction.
  ///
  /// In vi, this message translates to:
  /// **'Mở thư mục {title}'**
  String browserOpenFolderAction(String title);

  /// No description provided for @browserOpenBookmarkAction.
  ///
  /// In vi, this message translates to:
  /// **'Mở dấu trang {title}'**
  String browserOpenBookmarkAction(String title);

  /// No description provided for @browserHistory.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử'**
  String get browserHistory;

  /// No description provided for @browserHistoryClearAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa lịch sử'**
  String get browserHistoryClearAction;

  /// No description provided for @browserHistoryClearShort.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get browserHistoryClearShort;

  /// No description provided for @browserHistoryClearTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa toàn bộ lịch sử?'**
  String get browserHistoryClearTitle;

  /// No description provided for @browserHistoryClearConfirmation.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này sẽ xóa vĩnh viễn toàn bộ lịch sử duyệt web khỏi thiết bị này. Dấu trang và tệp đã tải vẫn được giữ nguyên.'**
  String get browserHistoryClearConfirmation;

  /// No description provided for @settingsBrowserHistorySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa vĩnh viễn các trang đã truy cập trên thiết bị này'**
  String get settingsBrowserHistorySubtitle;

  /// No description provided for @browserHistoryCleared.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa lịch sử'**
  String get browserHistoryCleared;

  /// No description provided for @browserHistoryEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lịch sử duyệt web'**
  String get browserHistoryEmpty;

  /// No description provided for @browserHistoryToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get browserHistoryToday;

  /// No description provided for @browserHistoryYesterday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm qua'**
  String get browserHistoryYesterday;

  /// No description provided for @browserHistoryRemoveAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa khỏi lịch sử'**
  String get browserHistoryRemoveAction;

  /// No description provided for @browserHistoryLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải lịch sử'**
  String get browserHistoryLoading;

  /// No description provided for @vaultDecrypting.
  ///
  /// In vi, this message translates to:
  /// **'Đang giải mã an toàn...'**
  String get vaultDecrypting;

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

  /// No description provided for @vaultDeleteFailedProtected.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xóa tệp và tệp vẫn được bảo vệ. Hãy thử lại.'**
  String get vaultDeleteFailedProtected;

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

  /// No description provided for @onboardingNext.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get onboardingNext;

  /// No description provided for @onboardingStepProgress.
  ///
  /// In vi, this message translates to:
  /// **'Bước {current} trên {total}'**
  String onboardingStepProgress(int current, int total);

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
  /// **'Điều khoản sử dụng'**
  String get onboardingTerms;

  /// No description provided for @onboardingPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách bảo mật'**
  String get onboardingPrivacy;

  /// No description provided for @onboardingAgreePrompt.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng đồng ý với Điều khoản sử dụng để tiếp tục'**
  String get onboardingAgreePrompt;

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

  /// No description provided for @settingsFeedbackTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gửi phản hồi'**
  String get settingsFeedbackTitle;

  /// No description provided for @settingsFeedbackSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Cho chúng tôi biết trải nghiệm của bạn'**
  String get settingsFeedbackSubtitle;

  /// No description provided for @feedbackIntro.
  ///
  /// In vi, this message translates to:
  /// **'Hãy cho chúng tôi biết điều gì đã xảy ra. VidKit sẽ chuẩn bị email để bạn xem lại và gửi.'**
  String get feedbackIntro;

  /// No description provided for @feedbackIssueMediaDetection.
  ///
  /// In vi, this message translates to:
  /// **'Không thấy nút tải video hoặc không bắt được liên kết'**
  String get feedbackIssueMediaDetection;

  /// No description provided for @feedbackIssueBrowsing.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được trang hoặc không thể duyệt web'**
  String get feedbackIssueBrowsing;

  /// No description provided for @feedbackIssueAds.
  ///
  /// In vi, this message translates to:
  /// **'Quá nhiều quảng cáo gây gián đoạn'**
  String get feedbackIssueAds;

  /// No description provided for @feedbackIssueDownloadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống thất bại hoặc dừng giữa chừng'**
  String get feedbackIssueDownloadFailed;

  /// No description provided for @feedbackIssueSlowDownload.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ tải xuống quá chậm'**
  String get feedbackIssueSlowDownload;

  /// No description provided for @feedbackIssuePlayback.
  ///
  /// In vi, this message translates to:
  /// **'Video đã tải không phát được'**
  String get feedbackIssuePlayback;

  /// No description provided for @feedbackIssueVault.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi Kho bảo mật hoặc tệp ẩn'**
  String get feedbackIssueVault;

  /// No description provided for @feedbackIssueOther.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi khác'**
  String get feedbackIssueOther;

  /// No description provided for @feedbackDescriptionLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết (không bắt buộc, ít nhất 6 ký tự)'**
  String get feedbackDescriptionLabel;

  /// No description provided for @feedbackDescriptionHint.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả điều đã xảy ra hoặc chia sẻ ý tưởng…'**
  String get feedbackDescriptionHint;

  /// No description provided for @feedbackContinueEmail.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục trong email'**
  String get feedbackContinueEmail;

  /// No description provided for @feedbackEmailUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở ứng dụng email. Vui lòng thử lại.'**
  String get feedbackEmailUnavailable;

  /// No description provided for @feedbackEmailSubject.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi về VidKit'**
  String get feedbackEmailSubject;

  /// No description provided for @feedbackEmailCategoriesLabel.
  ///
  /// In vi, this message translates to:
  /// **'Loại vấn đề'**
  String get feedbackEmailCategoriesLabel;

  /// No description provided for @feedbackEmailDetailsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết'**
  String get feedbackEmailDetailsLabel;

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

  /// No description provided for @downloadsWaitingWifi.
  ///
  /// In vi, this message translates to:
  /// **'Chờ Wi‑Fi'**
  String get downloadsWaitingWifi;

  /// No description provided for @wifiOnlyDownloadTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ tải bằng Wi‑Fi'**
  String get wifiOnlyDownloadTitle;

  /// No description provided for @wifiOnlyDownloadSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tự chờ và tiếp tục khi có Wi‑Fi'**
  String get wifiOnlyDownloadSubtitle;

  /// No description provided for @downloadsStarting.
  ///
  /// In vi, this message translates to:
  /// **'Đang bắt đầu...'**
  String get downloadsStarting;

  /// No description provided for @downloadsFailedDetail.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi: {error}'**
  String downloadsFailedDetail(String error);

  /// No description provided for @downloadsPausedProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạm dừng ({progress}%)'**
  String downloadsPausedProgress(int progress);

  /// No description provided for @downloadsWaiting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ…'**
  String get downloadsWaiting;

  /// No description provided for @downloadsPlaybackFileMissing.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tệp video đã tải.'**
  String get downloadsPlaybackFileMissing;

  /// No description provided for @downloadsShareFileMissing.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tệp đã tải để chia sẻ.'**
  String get downloadsShareFileMissing;

  /// No description provided for @downloadsClearTaskRecord.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bản ghi tác vụ'**
  String get downloadsClearTaskRecord;

  /// No description provided for @downloadsCancelTask.
  ///
  /// In vi, this message translates to:
  /// **'Hủy tác vụ'**
  String get downloadsCancelTask;

  /// No description provided for @downloadsDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hủy tải xuống?'**
  String get downloadsDiscardTitle;

  /// No description provided for @downloadsDiscardMessage.
  ///
  /// In vi, this message translates to:
  /// **'Tác vụ sẽ bị hủy và mọi dữ liệu tải dở có thể tiếp tục sẽ bị xóa.'**
  String get downloadsDiscardMessage;

  /// No description provided for @downloadsDiscardConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Hủy tải'**
  String get downloadsDiscardConfirm;

  /// No description provided for @downloadsDiscardFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hủy tải xuống. Vui lòng thử lại.'**
  String get downloadsDiscardFailed;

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

  /// No description provided for @legalNoYtAlternativesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Các lựa chọn chính thức'**
  String get legalNoYtAlternativesTitle;

  /// No description provided for @legalNoYtAlternativePremium.
  ///
  /// In vi, this message translates to:
  /// **'Dùng YouTube Premium để xem ngoại tuyến chính thức'**
  String get legalNoYtAlternativePremium;

  /// No description provided for @legalNoYtAlternativeMusic.
  ///
  /// In vi, this message translates to:
  /// **'Dùng YouTube Music để nghe nhạc ngoại tuyến'**
  String get legalNoYtAlternativeMusic;

  /// No description provided for @legalNoYtAlternativeSites.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống từ các trang web khác được hỗ trợ'**
  String get legalNoYtAlternativeSites;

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
  /// **'Tôi xác nhận nội dung đã chọn do tôi tạo hoặc sở hữu, thuộc phạm vi công cộng, hoặc tôi được phép tải xuống. Tôi chịu trách nhiệm tuân thủ bản quyền và điều khoản của trang nguồn.'**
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

  /// No description provided for @legalCopyrightNoticeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo bản quyền'**
  String get legalCopyrightNoticeTitle;

  /// No description provided for @legalTermsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản sử dụng'**
  String get legalTermsTitle;

  /// No description provided for @legalTermsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Quy định sử dụng và bản quyền'**
  String get legalTermsSubtitle;

  /// No description provided for @legalPrivacyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách bảo mật'**
  String get legalPrivacyTitle;

  /// No description provided for @legalPrivacySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Cách dữ liệu được xử lý'**
  String get legalPrivacySubtitle;

  /// No description provided for @legalClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get legalClose;

  /// No description provided for @legalHelpAndLegal.
  ///
  /// In vi, this message translates to:
  /// **'Trợ giúp & pháp lý'**
  String get legalHelpAndLegal;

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

  /// No description provided for @adPrivacyOptionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lựa chọn quyền riêng tư quảng cáo'**
  String get adPrivacyOptionsTitle;

  /// No description provided for @adPrivacyOptionsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại cách Google sử dụng dữ liệu cho quảng cáo'**
  String get adPrivacyOptionsSubtitle;

  /// No description provided for @adPrivacyOptionsUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật lựa chọn quyền riêng tư quảng cáo.'**
  String get adPrivacyOptionsUpdated;

  /// No description provided for @adPrivacyOptionsUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Lựa chọn quyền riêng tư quảng cáo hiện không khả dụng.'**
  String get adPrivacyOptionsUnavailable;

  /// No description provided for @adPrivacyOptionsError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở lựa chọn quyền riêng tư quảng cáo. Vui lòng thử lại.'**
  String get adPrivacyOptionsError;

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

  /// No description provided for @settingsClearCacheTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bộ nhớ đệm trình duyệt'**
  String get settingsClearCacheTitle;

  /// No description provided for @settingsClearCacheSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa dữ liệu trang web và ứng dụng tạm thời'**
  String get settingsClearCacheSubtitle;

  /// No description provided for @clearCacheDialogTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bộ nhớ đệm trình duyệt?'**
  String get clearCacheDialogTitle;

  /// No description provided for @clearCacheDialogDescription.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này xóa dữ liệu trang web và ứng dụng tạm thời. Cookie, lịch sử, dấu trang và tệp đã tải vẫn được giữ nguyên.'**
  String get clearCacheDialogDescription;

  /// No description provided for @clearCacheConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bộ nhớ đệm'**
  String get clearCacheConfirm;

  /// No description provided for @cacheCleanupInProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang xóa bộ nhớ đệm trình duyệt'**
  String get cacheCleanupInProgress;

  /// No description provided for @cacheCleanupSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa bộ nhớ đệm trình duyệt.'**
  String get cacheCleanupSuccess;

  /// No description provided for @subscriptionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa thêm tính năng VidKit'**
  String get subscriptionTitle;

  /// No description provided for @settingsProMemberTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên Pro'**
  String get settingsProMemberTitle;

  /// No description provided for @settingsUpgradeProTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nâng cấp lên Pro'**
  String get settingsUpgradeProTitle;

  /// No description provided for @settingsUpgradeProDescription.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa chất lượng 4K, tải hàng loạt và trải nghiệm không quảng cáo'**
  String get settingsUpgradeProDescription;

  /// No description provided for @settingsAppVersion.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản ứng dụng'**
  String get settingsAppVersion;

  /// No description provided for @settingsLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải…'**
  String get settingsLoading;

  /// No description provided for @settingsDefaultBrowserTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đặt làm trình duyệt mặc định'**
  String get settingsDefaultBrowserTitle;

  /// No description provided for @settingsDefaultBrowserSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở các liên kết video được hỗ trợ trong VidKit'**
  String get settingsDefaultBrowserSubtitle;

  /// No description provided for @settingsSaveLocationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí lưu tệp'**
  String get settingsSaveLocationTitle;

  /// No description provided for @settingsSaveLocationChanged.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi vị trí lưu sang: {path}'**
  String settingsSaveLocationChanged(String path);

  /// No description provided for @settingsOpenSourceLicenses.
  ///
  /// In vi, this message translates to:
  /// **'Giấy phép mã nguồn mở'**
  String get settingsOpenSourceLicenses;

  /// No description provided for @settingsOpenSourceLicensesSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xem thư viện bên thứ ba'**
  String get settingsOpenSourceLicensesSubtitle;

  /// No description provided for @subscriptionSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói phù hợp với bạn.'**
  String get subscriptionSubtitle;

  /// No description provided for @subscriptionBenefitNoAds.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt web và tải xuống không quảng cáo'**
  String get subscriptionBenefitNoAds;

  /// No description provided for @subscriptionBenefit4k.
  ///
  /// In vi, this message translates to:
  /// **'Chất lượng tải xuống 4K'**
  String get subscriptionBenefit4k;

  /// No description provided for @subscriptionBenefitBatchDownloads.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống hàng loạt'**
  String get subscriptionBenefitBatchDownloads;

  /// No description provided for @subscriptionBenefitFastDownloads.
  ///
  /// In vi, this message translates to:
  /// **'Tải đa luồng nhanh hơn'**
  String get subscriptionBenefitFastDownloads;

  /// No description provided for @subscriptionLoadingPackages.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải các gói…'**
  String get subscriptionLoadingPackages;

  /// No description provided for @subscriptionPackagesUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Hiện chưa có gói đăng ký nào.'**
  String get subscriptionPackagesUnavailable;

  /// No description provided for @subscriptionPackagesError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải các gói đăng ký.'**
  String get subscriptionPackagesError;

  /// No description provided for @subscriptionRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get subscriptionRetry;

  /// No description provided for @subscriptionPurchase.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get subscriptionPurchase;

  /// No description provided for @subscriptionPurchaseSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Quyền truy cập Pro của bạn đã hoạt động.'**
  String get subscriptionPurchaseSuccess;

  /// No description provided for @subscriptionPurchaseFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hoàn tất giao dịch mua.'**
  String get subscriptionPurchaseFailed;

  /// No description provided for @subscriptionPurchaseCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy giao dịch mua. Bạn có thể thử lại bất cứ lúc nào.'**
  String get subscriptionPurchaseCancelled;

  /// No description provided for @settingsPreferenceSaving.
  ///
  /// In vi, this message translates to:
  /// **'Đang lưu tùy chọn…'**
  String get settingsPreferenceSaving;

  /// No description provided for @settingsPreferenceLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải tùy chọn đã lưu.'**
  String get settingsPreferenceLoadFailed;

  /// No description provided for @settingsPreferenceSaveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu tùy chọn.'**
  String get settingsPreferenceSaveFailed;

  /// No description provided for @settingsPreferenceRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get settingsPreferenceRetry;

  /// No description provided for @subscriptionRestore.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục giao dịch mua'**
  String get subscriptionRestore;

  /// No description provided for @subscriptionRestoreSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã khôi phục giao dịch mua của bạn.'**
  String get subscriptionRestoreSuccess;

  /// No description provided for @subscriptionRestoreNoPurchases.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy giao dịch mua đang hoạt động.'**
  String get subscriptionRestoreNoPurchases;

  /// No description provided for @subscriptionRestoreFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể khôi phục giao dịch mua của bạn.'**
  String get subscriptionRestoreFailed;

  /// No description provided for @subscriptionTerms.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản sử dụng'**
  String get subscriptionTerms;

  /// No description provided for @subscriptionPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách bảo mật'**
  String get subscriptionPrivacy;

  /// No description provided for @subscriptionManage.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý gói đăng ký'**
  String get subscriptionManage;

  /// No description provided for @subscriptionManageFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở trang quản lý gói đăng ký.'**
  String get subscriptionManageFailed;

  /// No description provided for @subscriptionActiveRecurring.
  ///
  /// In vi, this message translates to:
  /// **'Gói đăng ký định kỳ của bạn đang hoạt động.'**
  String get subscriptionActiveRecurring;

  /// No description provided for @subscriptionActiveLifetime.
  ///
  /// In vi, this message translates to:
  /// **'Gói trọn đời của bạn đang hoạt động.'**
  String get subscriptionActiveLifetime;

  /// No description provided for @subscriptionActivePro.
  ///
  /// In vi, this message translates to:
  /// **'Quyền truy cập Pro của bạn đang hoạt động.'**
  String get subscriptionActivePro;

  /// No description provided for @subscriptionRecurringDisclosure.
  ///
  /// In vi, this message translates to:
  /// **'{price} mỗi {period}. Tự động gia hạn cho đến khi hủy trong tài khoản cửa hàng; quyền truy cập tiếp tục đến hết kỳ đã thanh toán.'**
  String subscriptionRecurringDisclosure(String price, String period);

  /// No description provided for @subscriptionPrepaidDisclosure.
  ///
  /// In vi, this message translates to:
  /// **'{price} cho {period}. Gói trả trước này không tự động gia hạn.'**
  String subscriptionPrepaidDisclosure(String price, String period);

  /// No description provided for @subscriptionLifetimeDisclosure.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán một lần {price}. Không tự động gia hạn; tuân theo quy tắc khôi phục của cửa hàng.'**
  String subscriptionLifetimeDisclosure(String price);

  /// No description provided for @subscriptionStoreDisclosure.
  ///
  /// In vi, this message translates to:
  /// **'Cửa hàng sẽ xác nhận điều khoản thanh toán {price} trước khi mua.'**
  String subscriptionStoreDisclosure(String price);

  /// No description provided for @subscriptionPeriodDays.
  ///
  /// In vi, this message translates to:
  /// **'{count} ngày'**
  String subscriptionPeriodDays(int count);

  /// No description provided for @subscriptionPeriodWeeks.
  ///
  /// In vi, this message translates to:
  /// **'{count} tuần'**
  String subscriptionPeriodWeeks(int count);

  /// No description provided for @subscriptionPeriodMonths.
  ///
  /// In vi, this message translates to:
  /// **'{count} tháng'**
  String subscriptionPeriodMonths(int count);

  /// No description provided for @subscriptionPeriodYears.
  ///
  /// In vi, this message translates to:
  /// **'{count} năm'**
  String subscriptionPeriodYears(int count);

  /// No description provided for @subscriptionDurationLifetime.
  ///
  /// In vi, this message translates to:
  /// **'Trọn đời'**
  String get subscriptionDurationLifetime;

  /// No description provided for @subscriptionDurationUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Gói đăng ký'**
  String get subscriptionDurationUnknown;

  /// No description provided for @subscriptionRewardedWatch.
  ///
  /// In vi, this message translates to:
  /// **'Xem quảng cáo: mở Pro cho 1 video'**
  String get subscriptionRewardedWatch;

  /// No description provided for @subscriptionRewardedWatching.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở quảng cáo…'**
  String get subscriptionRewardedWatching;

  /// No description provided for @subscriptionRewardedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã sẵn sàng 1 lượt Pro cho video tiếp theo.'**
  String get subscriptionRewardedSuccess;

  /// No description provided for @subscriptionRewardedUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Hiện không có quảng cáo thưởng.'**
  String get subscriptionRewardedUnavailable;

  /// No description provided for @subscriptionRewardedDismissed.
  ///
  /// In vi, this message translates to:
  /// **'Xem hết quảng cáo để mở Pro cho 1 video.'**
  String get subscriptionRewardedDismissed;

  /// No description provided for @subscriptionRewardedFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hiển thị quảng cáo thưởng.'**
  String get subscriptionRewardedFailed;

  /// No description provided for @subscriptionRewardedPassReady.
  ///
  /// In vi, this message translates to:
  /// **'Sẵn sàng 1 lượt Pro cho video'**
  String get subscriptionRewardedPassReady;

  /// No description provided for @subscriptionRewardedScope.
  ///
  /// In vi, this message translates to:
  /// **'Vé quảng cáo chỉ áp dụng chất lượng và tốc độ Pro cho một lượt tải. Quảng cáo và tải hàng loạt vẫn bị khóa.'**
  String get subscriptionRewardedScope;

  /// No description provided for @onboardingStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu'**
  String get onboardingStart;

  /// No description provided for @onboardingTermsConnector.
  ///
  /// In vi, this message translates to:
  /// **' và '**
  String get onboardingTermsConnector;

  /// No description provided for @clipboardUnknownLink.
  ///
  /// In vi, this message translates to:
  /// **'liên kết'**
  String get clipboardUnknownLink;

  /// No description provided for @clipboardLinkDetected.
  ///
  /// In vi, this message translates to:
  /// **'Đã phát hiện liên kết trong bộ nhớ tạm: {domain}'**
  String clipboardLinkDetected(String domain);

  /// No description provided for @actionOpen.
  ///
  /// In vi, this message translates to:
  /// **'Mở'**
  String get actionOpen;

  /// No description provided for @downloadCompletedSingle.
  ///
  /// In vi, this message translates to:
  /// **'Đã tải xong: {title}'**
  String downloadCompletedSingle(String title);

  /// No description provided for @downloadCompletedMultiple.
  ///
  /// In vi, this message translates to:
  /// **'Đã tải xong: {title}\nvà {count} video khác'**
  String downloadCompletedMultiple(String title, int count);

  /// No description provided for @actionPlay.
  ///
  /// In vi, this message translates to:
  /// **'Phát'**
  String get actionPlay;

  /// No description provided for @actionShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ'**
  String get actionShare;

  /// No description provided for @shareSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ tệp'**
  String get shareSheetTitle;

  /// No description provided for @shareGenericAction.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ'**
  String get shareGenericAction;

  /// No description provided for @shareWhatsAppAction.
  ///
  /// In vi, this message translates to:
  /// **'WhatsApp'**
  String get shareWhatsAppAction;

  /// No description provided for @shareTelegramAction.
  ///
  /// In vi, this message translates to:
  /// **'Telegram'**
  String get shareTelegramAction;

  /// No description provided for @shareCopyLinkAction.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép liên kết'**
  String get shareCopyLinkAction;

  /// No description provided for @shareCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép đường dẫn tệp.'**
  String get shareCopied;

  /// No description provided for @shareCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã chia sẻ thành công.'**
  String get shareCompleted;

  /// No description provided for @shareFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ thất bại. Hãy thử lại.'**
  String get shareFailed;

  /// No description provided for @actionSecure.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật'**
  String get actionSecure;

  /// No description provided for @vaultMoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển vào Thư mục bảo mật'**
  String get vaultMoveTitle;

  /// No description provided for @vaultMoveDescription.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển vào Thư mục bảo mật sẽ mã hóa tệp này và xóa bản công khai khỏi Tệp.'**
  String get vaultMoveDescription;

  /// No description provided for @vaultMoveCollisionWarning.
  ///
  /// In vi, this message translates to:
  /// **'Đã có một tệp cùng tên trong Thư mục bảo mật. Tệp được bảo vệ hiện có sẽ không bị ghi đè.'**
  String get vaultMoveCollisionWarning;

  /// No description provided for @actionMove.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển'**
  String get actionMove;

  /// No description provided for @vaultPinSetupRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng thiết lập mã PIN cho Thư mục bảo mật trong Cài đặt trước.'**
  String get vaultPinSetupRequired;

  /// No description provided for @vaultProRequired.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng bảo mật Vault yêu cầu VIP/Pro.'**
  String get vaultProRequired;

  /// No description provided for @vaultMoveAuthenticationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực để di chuyển vào Thư mục bảo mật'**
  String get vaultMoveAuthenticationTitle;

  /// No description provided for @vaultMoveSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã di chuyển tệp vào Thư mục bảo mật.'**
  String get vaultMoveSuccess;

  /// No description provided for @filesVaultMoveProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang mã hóa và di chuyển {filename} vào Thư mục bảo mật'**
  String filesVaultMoveProgress(String filename);

  /// No description provided for @guideNext.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp theo'**
  String get guideNext;

  /// No description provided for @guideDone.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành'**
  String get guideDone;

  /// No description provided for @guideBrowseAction.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt tìm video'**
  String get guideBrowseAction;

  /// No description provided for @guideBrowseTitle.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt web và tải xuống'**
  String get guideBrowseTitle;

  /// No description provided for @guideBrowseSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Phát hiện nội dung trên trang rồi chọn tệp cần lưu'**
  String get guideBrowseSubtitle;

  /// No description provided for @guideBrowseStep1Title.
  ///
  /// In vi, this message translates to:
  /// **'Mở trang có video'**
  String get guideBrowseStep1Title;

  /// No description provided for @guideBrowseStep1Description.
  ///
  /// In vi, this message translates to:
  /// **'Dùng trình duyệt tích hợp để mở trang chứa video mà bạn được phép tải xuống.'**
  String get guideBrowseStep1Description;

  /// No description provided for @guideBrowseStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'Để VidKit phát hiện nội dung'**
  String get guideBrowseStep2Title;

  /// No description provided for @guideBrowseStep2Description.
  ///
  /// In vi, this message translates to:
  /// **'Phát video nếu cần. Khi phát hiện nội dung, mở nút nội dung đã phát hiện.'**
  String get guideBrowseStep2Description;

  /// No description provided for @guideBrowseStep3Title.
  ///
  /// In vi, this message translates to:
  /// **'Chọn và tải xuống'**
  String get guideBrowseStep3Title;

  /// No description provided for @guideBrowseStep3Description.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra định dạng và chất lượng có sẵn, sau đó chọn Tải xuống.'**
  String get guideBrowseStep3Description;

  /// No description provided for @guidePasteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dán liên kết đã chia sẻ'**
  String get guidePasteTitle;

  /// No description provided for @guidePasteSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước và tải video từ liên kết đã chia sẻ'**
  String get guidePasteSubtitle;

  /// No description provided for @guidePasteStep1Title.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép liên kết trang'**
  String get guidePasteStep1Title;

  /// No description provided for @guidePasteStep1Description.
  ///
  /// In vi, this message translates to:
  /// **'Dùng Chia sẻ hoặc Sao chép liên kết trong ứng dụng nguồn. Chỉ tải nội dung bạn được phép lưu.'**
  String get guidePasteStep1Description;

  /// No description provided for @guidePasteStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước rồi tải'**
  String get guidePasteStep2Title;

  /// No description provided for @guidePasteStep2Description.
  ///
  /// In vi, this message translates to:
  /// **'Dán liên kết, chờ trang xem trước và phát video nếu cần. Nút Tải xuống chỉ hiện sau khi VidKit tìm thấy media thật.'**
  String get guidePasteStep2Description;

  /// No description provided for @guideVaultTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sử dụng Thư mục bảo mật'**
  String get guideVaultTitle;

  /// No description provided for @guideVaultSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Bảo vệ tệp riêng tư bằng mã PIN và mã hóa'**
  String get guideVaultSubtitle;

  /// No description provided for @guideVaultStep1Title.
  ///
  /// In vi, this message translates to:
  /// **'Thiết lập mã PIN'**
  String get guideVaultStep1Title;

  /// No description provided for @guideVaultStep1Description.
  ///
  /// In vi, this message translates to:
  /// **'Mở Thư mục bảo mật và tạo mã PIN 4 chữ số trước khi chuyển tệp riêng tư.'**
  String get guideVaultStep1Description;

  /// No description provided for @guideVaultStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển tệp vào Thư mục bảo mật'**
  String get guideVaultStep2Title;

  /// No description provided for @guideVaultStep2Description.
  ///
  /// In vi, this message translates to:
  /// **'Trong Tệp, chọn Chuyển vào Thư mục bảo mật. VidKit sẽ mã hóa tệp và xóa bản công khai.'**
  String get guideVaultStep2Description;

  /// No description provided for @guideVaultStep3Title.
  ///
  /// In vi, this message translates to:
  /// **'Truy cập tệp được bảo vệ'**
  String get guideVaultStep3Title;

  /// No description provided for @guideVaultStep3Description.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa bằng mã PIN để xem hoặc phát các tệp đã mã hóa trong VidKit.'**
  String get guideVaultStep3Description;

  /// No description provided for @guideAudioTitle.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh và danh sách phát'**
  String get guideAudioTitle;

  /// No description provided for @guideAudioSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Trích xuất âm thanh, phát nền và sắp xếp danh sách phát'**
  String get guideAudioSubtitle;

  /// No description provided for @guideAudioStep1Title.
  ///
  /// In vi, this message translates to:
  /// **'Trích xuất âm thanh từ video'**
  String get guideAudioStep1Title;

  /// No description provided for @guideAudioStep1Description.
  ///
  /// In vi, this message translates to:
  /// **'Trong Tệp, mở hành động của video đã tải và chọn Trích xuất âm thanh (M4A).'**
  String get guideAudioStep1Description;

  /// No description provided for @guideAudioStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'Phát âm thanh trong nền'**
  String get guideAudioStep2Title;

  /// No description provided for @guideAudioStep2Description.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục nghe khi tắt màn hình hoặc chuyển sang ứng dụng khác.'**
  String get guideAudioStep2Description;

  /// No description provided for @guideAudioStep3Title.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp danh sách phát'**
  String get guideAudioStep3Title;

  /// No description provided for @guideAudioStep3Description.
  ///
  /// In vi, this message translates to:
  /// **'Mở Danh sách phát từ Tệp, tạo danh sách rồi thêm tệp âm thanh hoặc video đã lưu.'**
  String get guideAudioStep3Description;

  /// No description provided for @guideAudioBackgroundPlaybackLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phát trong nền'**
  String get guideAudioBackgroundPlaybackLabel;

  /// No description provided for @browserGuideQueueTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hàng đợi tải xuống'**
  String get browserGuideQueueTitle;

  /// No description provided for @browserGuideQueueDescription.
  ///
  /// In vi, this message translates to:
  /// **'VidKit tải tối đa 3 tệp cùng lúc. Các tệp tiếp theo sẽ chờ và tự bắt đầu khi có lượt.'**
  String get browserGuideQueueDescription;

  /// No description provided for @browserUserGuideSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tìm hiểu các chức năng chính về trình duyệt, quyền riêng tư và tải xuống'**
  String get browserUserGuideSubtitle;

  /// No description provided for @browserGuideAdBlockGlobalTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bật hoặc tắt bảo vệ'**
  String get browserGuideAdBlockGlobalTitle;

  /// No description provided for @browserGuideAdBlockGlobalDescription.
  ///
  /// In vi, this message translates to:
  /// **'Vào Cài đặt > Trình duyệt > Chặn quảng cáo để kiểm soát việc chặn quảng cáo và trình theo dõi trên toàn trình duyệt.'**
  String get browserGuideAdBlockGlobalDescription;

  /// No description provided for @browserGuideAdBlockStatusTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra bảo vệ trên một trang'**
  String get browserGuideAdBlockStatusTitle;

  /// No description provided for @browserGuideAdBlockStatusDescription.
  ///
  /// In vi, this message translates to:
  /// **'Biểu tượng khiên trên thanh địa chỉ cho biết bảo vệ đang hoạt động. Con số bên cạnh cho biết số yêu cầu đã bị chặn trên trang đó.'**
  String get browserGuideAdBlockStatusDescription;

  /// No description provided for @browserGuideVaultStorageTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển tệp riêng tư vào Kho bảo mật'**
  String get browserGuideVaultStorageTitle;

  /// No description provided for @browserGuideVaultStorageDescription.
  ///
  /// In vi, this message translates to:
  /// **'Trong Tệp, mở thao tác của tệp rồi chọn Chuyển vào Kho bảo mật. VidKit sẽ mã hóa tệp và xóa bản công khai.'**
  String get browserGuideVaultStorageDescription;

  /// No description provided for @browserGuideVaultDecoyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thiết lập PIN mồi'**
  String get browserGuideVaultDecoyTitle;

  /// No description provided for @pasteScreenTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dán liên kết'**
  String get pasteScreenTitle;

  /// No description provided for @pasteScreenPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Dán liên kết trang video TikTok, Facebook hoặc nguồn được hỗ trợ'**
  String get pasteScreenPrompt;

  /// No description provided for @pasteUrlHint.
  ///
  /// In vi, this message translates to:
  /// **'https://example.com/video'**
  String get pasteUrlHint;

  /// No description provided for @pasteResolveAction.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước và tìm video'**
  String get pasteResolveAction;

  /// No description provided for @pasteResolving.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở trang xem trước…'**
  String get pasteResolving;

  /// No description provided for @pastePreviewReady.
  ///
  /// In vi, this message translates to:
  /// **'Trang xem trước đã sẵn sàng'**
  String get pastePreviewReady;

  /// No description provided for @pastePlayToDetect.
  ///
  /// In vi, this message translates to:
  /// **'Hãy phát video xem trước để tìm media. Nếu nút Tải xuống vẫn không hiện, trang này chưa được hỗ trợ.'**
  String get pastePlayToDetect;

  /// No description provided for @pasteMediaDetected.
  ///
  /// In vi, this message translates to:
  /// **'Đã phát hiện {count} video từ {source}'**
  String pasteMediaDetected(int count, String source);

  /// No description provided for @pasteDownloadAction.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống'**
  String get pasteDownloadAction;

  /// No description provided for @pastePreviewAction.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước'**
  String get pastePreviewAction;

  /// No description provided for @pasteRetryAction.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get pasteRetryAction;

  /// No description provided for @pasteChangeLinkAction.
  ///
  /// In vi, this message translates to:
  /// **'Đổi liên kết'**
  String get pasteChangeLinkAction;

  /// No description provided for @pasteInvalidLink.
  ///
  /// In vi, this message translates to:
  /// **'Hãy nhập liên kết HTTPS công khai hợp lệ.'**
  String get pasteInvalidLink;

  /// No description provided for @pasteOpenError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở liên kết này. Hãy kiểm tra mạng rồi thử lại.'**
  String get pasteOpenError;

  /// No description provided for @pastePrivateAddressBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở đích đến thuộc mạng riêng.'**
  String get pastePrivateAddressBlocked;

  /// No description provided for @pasteNetworkUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kết nối đến đích đến. Hãy kiểm tra mạng rồi thử lại.'**
  String get pasteNetworkUnavailable;

  /// No description provided for @pasteClipboardAction.
  ///
  /// In vi, this message translates to:
  /// **'Dán từ bộ nhớ tạm'**
  String get pasteClipboardAction;

  /// No description provided for @pasteLocalVideoAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn video trên thiết bị'**
  String get pasteLocalVideoAction;

  /// No description provided for @pasteCancelAction.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get pasteCancelAction;

  /// No description provided for @pasteNoMediaAction.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy video?'**
  String get pasteNoMediaAction;

  /// No description provided for @pasteNoMediaTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy video có thể tải'**
  String get pasteNoMediaTitle;

  /// No description provided for @pasteNoMediaDescription.
  ///
  /// In vi, this message translates to:
  /// **'Hãy phát video trong trang xem trước trước. Nếu đã phát, hãy thử lại hoặc dùng một liên kết video công khai khác.'**
  String get pasteNoMediaDescription;

  /// No description provided for @pasteDownloadStarted.
  ///
  /// In vi, this message translates to:
  /// **'Đã bắt đầu tải xuống'**
  String get pasteDownloadStarted;

  /// No description provided for @pasteDownloadStartedDescription.
  ///
  /// In vi, this message translates to:
  /// **'Video đã được thêm vào Tải xuống và sẽ tiếp tục tải trong nền.'**
  String get pasteDownloadStartedDescription;

  /// No description provided for @filesLibraryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thư viện'**
  String get filesLibraryTitle;

  /// No description provided for @filesVaultShortcut.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật'**
  String get filesVaultShortcut;

  /// No description provided for @filesOpenVault.
  ///
  /// In vi, this message translates to:
  /// **'Mở thư mục bảo mật'**
  String get filesOpenVault;

  /// No description provided for @filesFilterTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Lọc tệp'**
  String get filesFilterTooltip;

  /// No description provided for @filesMoreOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn khác'**
  String get filesMoreOptions;

  /// No description provided for @filesFilterAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get filesFilterAll;

  /// No description provided for @filesFilterVideo.
  ///
  /// In vi, this message translates to:
  /// **'Video'**
  String get filesFilterVideo;

  /// No description provided for @filesFilterAudio.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh (MP3)'**
  String get filesFilterAudio;

  /// No description provided for @filesPlaylists.
  ///
  /// In vi, this message translates to:
  /// **'Danh sách phát'**
  String get filesPlaylists;

  /// No description provided for @playlistCreateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo danh sách phát'**
  String get playlistCreateTitle;

  /// No description provided for @playlistNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên danh sách phát'**
  String get playlistNameLabel;

  /// No description provided for @playlistEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có danh sách phát'**
  String get playlistEmptyTitle;

  /// No description provided for @playlistEmptyDescription.
  ///
  /// In vi, this message translates to:
  /// **'Tạo danh sách để sắp xếp âm thanh và video đã lưu.'**
  String get playlistEmptyDescription;

  /// No description provided for @playlistItemCount.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, =0{Chưa có mục nào} =1{1 mục} other{{count} mục}}'**
  String playlistItemCount(int count);

  /// No description provided for @playlistOptionsTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn cho {name}'**
  String playlistOptionsTooltip(String name);

  /// No description provided for @playlistPlayTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Phát danh sách'**
  String get playlistPlayTooltip;

  /// No description provided for @playlistDetailEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Danh sách phát này đang trống'**
  String get playlistDetailEmptyTitle;

  /// No description provided for @playlistDetailEmptyDescription.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tệp từ Thư viện để bắt đầu nghe.'**
  String get playlistDetailEmptyDescription;

  /// No description provided for @playlistRemoveTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Xóa {name} khỏi danh sách phát'**
  String playlistRemoveTooltip(String name);

  /// No description provided for @playlistUnavailableTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy danh sách phát'**
  String get playlistUnavailableTitle;

  /// No description provided for @playlistMissingFileLabel.
  ///
  /// In vi, this message translates to:
  /// **'{name} không còn trên thiết bị'**
  String playlistMissingFileLabel(String name);

  /// No description provided for @playlistNoPlayableTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không có tệp để phát'**
  String get playlistNoPlayableTitle;

  /// No description provided for @playlistNoPlayableDescription.
  ///
  /// In vi, this message translates to:
  /// **'Hãy xóa các tệp không còn trên thiết bị trước khi phát danh sách này.'**
  String get playlistNoPlayableDescription;

  /// No description provided for @filesActionAddToPlaylist.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào danh sách phát'**
  String get filesActionAddToPlaylist;

  /// No description provided for @playlistSelectTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào danh sách phát'**
  String get playlistSelectTitle;

  /// No description provided for @playlistAddFilesAction.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tệp'**
  String get playlistAddFilesAction;

  /// No description provided for @playlistAddedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm vào {name}'**
  String playlistAddedSuccess(String name);

  /// No description provided for @playlistLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải danh sách phát'**
  String get playlistLoading;

  /// No description provided for @playlistLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải danh sách phát'**
  String get playlistLoadError;

  /// No description provided for @playlistLoadErrorDescription.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải danh sách phát của bạn. Hãy thử lại.'**
  String get playlistLoadErrorDescription;

  /// No description provided for @playlistRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get playlistRetry;

  /// No description provided for @playlistNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần nhập tên danh sách phát.'**
  String get playlistNameRequired;

  /// No description provided for @playlistOperationFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu thay đổi. Hãy thử lại.'**
  String get playlistOperationFailed;

  /// No description provided for @playlistRenameTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên danh sách phát'**
  String get playlistRenameTitle;

  /// No description provided for @playlistDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa danh sách phát?'**
  String get playlistDeleteTitle;

  /// No description provided for @playlistDeleteDescription.
  ///
  /// In vi, this message translates to:
  /// **'Các tệp media vẫn được giữ trên thiết bị.'**
  String get playlistDeleteDescription;

  /// No description provided for @playlistDeleteAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa danh sách phát'**
  String get playlistDeleteAction;

  /// No description provided for @playlistRemoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tệp khỏi danh sách phát?'**
  String get playlistRemoveTitle;

  /// No description provided for @playlistRemoveDescription.
  ///
  /// In vi, this message translates to:
  /// **'Tệp media vẫn được giữ trên thiết bị.'**
  String get playlistRemoveDescription;

  /// No description provided for @playlistRemoveAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get playlistRemoveAction;

  /// No description provided for @filesDeviceMedia.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung trên thiết bị'**
  String get filesDeviceMedia;

  /// No description provided for @deviceMediaLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải video'**
  String get deviceMediaLoading;

  /// No description provided for @deviceMediaPermissionDenied.
  ///
  /// In vi, this message translates to:
  /// **'Không thể truy cập video'**
  String get deviceMediaPermissionDenied;

  /// No description provided for @deviceMediaError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải video trên thiết bị này.'**
  String get deviceMediaError;

  /// No description provided for @deviceMediaOpenSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở Cài đặt'**
  String get deviceMediaOpenSettings;

  /// No description provided for @deviceMediaLoadMore.
  ///
  /// In vi, this message translates to:
  /// **'Tải thêm video'**
  String get deviceMediaLoadMore;

  /// No description provided for @deviceMediaLoadingMore.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải thêm video'**
  String get deviceMediaLoadingMore;

  /// No description provided for @deviceMediaAllLoaded.
  ///
  /// In vi, this message translates to:
  /// **'Đã tải tất cả video hiện có'**
  String get deviceMediaAllLoaded;

  /// No description provided for @deviceMediaEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy video nào trên thiết bị này'**
  String get deviceMediaEmpty;

  /// No description provided for @filesSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get filesSettings;

  /// No description provided for @filesEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tệp nào được tải xuống'**
  String get filesEmpty;

  /// No description provided for @filesLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải danh sách tệp đã tải xuống.'**
  String get filesLoadError;

  /// No description provided for @filesFilterAudioName.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh'**
  String get filesFilterAudioName;

  /// No description provided for @filesFilterVideoName.
  ///
  /// In vi, this message translates to:
  /// **'Video'**
  String get filesFilterVideoName;

  /// No description provided for @filesFilteredEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không có tệp {type} nào khớp với bộ lọc này.'**
  String filesFilteredEmpty(String type);

  /// No description provided for @filesShowAll.
  ///
  /// In vi, this message translates to:
  /// **'Hiển thị tất cả tệp'**
  String get filesShowAll;

  /// No description provided for @filesRefresh.
  ///
  /// In vi, this message translates to:
  /// **'Làm mới tệp'**
  String get filesRefresh;

  /// No description provided for @filesLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải danh sách tệp'**
  String get filesLoading;

  /// No description provided for @filesFileOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn cho {filename}'**
  String filesFileOptions(String filename);

  /// No description provided for @filesActionSheetLabel.
  ///
  /// In vi, this message translates to:
  /// **'Hành động cho tệp {filename}'**
  String filesActionSheetLabel(String filename);

  /// No description provided for @filesActionPlayVideo.
  ///
  /// In vi, this message translates to:
  /// **'Phát video'**
  String get filesActionPlayVideo;

  /// No description provided for @filesActionPlayAudio.
  ///
  /// In vi, this message translates to:
  /// **'Phát âm thanh'**
  String get filesActionPlayAudio;

  /// No description provided for @filesActionExtractAudio.
  ///
  /// In vi, this message translates to:
  /// **'Trích xuất âm thanh (M4A)'**
  String get filesActionExtractAudio;

  /// No description provided for @filesAudioExtracting.
  ///
  /// In vi, this message translates to:
  /// **'Đang trích xuất âm thanh từ {filename}…'**
  String filesAudioExtracting(String filename);

  /// No description provided for @filesAudioSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu âm thanh dưới tên {filename}.'**
  String filesAudioSaved(String filename);

  /// No description provided for @filesAudioFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể trích xuất âm thanh. Hãy thử lại.'**
  String get filesAudioFailed;

  /// No description provided for @filesVaultSetupTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thiết lập PIN thư mục bảo mật'**
  String get filesVaultSetupTitle;

  /// No description provided for @filesVaultAccessTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập PIN thư mục bảo mật'**
  String get filesVaultAccessTitle;

  /// No description provided for @filesVaultSetupDescription.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mã PIN gồm 4 chữ số để bảo vệ video riêng tư.'**
  String get filesVaultSetupDescription;

  /// No description provided for @filesVaultAccessDescription.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã PIN để mở thư mục bảo mật.'**
  String get filesVaultAccessDescription;

  /// No description provided for @filesVaultPrimaryPinHint.
  ///
  /// In vi, this message translates to:
  /// **'PIN chính'**
  String get filesVaultPrimaryPinHint;

  /// No description provided for @filesVaultAccessPinHint.
  ///
  /// In vi, this message translates to:
  /// **'PIN'**
  String get filesVaultAccessPinHint;

  /// No description provided for @filesVaultDecoyDescription.
  ///
  /// In vi, this message translates to:
  /// **'Không bắt buộc: PIN mồi sẽ mở một thư mục trống nếu ai đó ép bạn mở khóa.'**
  String get filesVaultDecoyDescription;

  /// No description provided for @filesVaultDecoyPinHint.
  ///
  /// In vi, this message translates to:
  /// **'PIN mồi (mở thư mục trống)'**
  String get filesVaultDecoyPinHint;

  /// No description provided for @filesVaultCreatePin.
  ///
  /// In vi, this message translates to:
  /// **'Tạo PIN'**
  String get filesVaultCreatePin;

  /// No description provided for @filesVaultSetupFailed.
  ///
  /// In vi, this message translates to:
  /// **'Thiết lập Vault thất bại. Yêu cầu của bạn vẫn có thể thử lại.'**
  String get filesVaultSetupFailed;

  /// No description provided for @filesVaultSetupSavedRetry.
  ///
  /// In vi, this message translates to:
  /// **'PIN đã được lưu nhưng chưa thể mở Vault. Hãy dùng PIN đó để mở khóa và tiếp tục.'**
  String get filesVaultSetupSavedRetry;

  /// No description provided for @filesVaultSecurityUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật Vault tạm thời không khả dụng. Hãy thử lại.'**
  String get filesVaultSecurityUnavailable;

  /// No description provided for @filesVaultBiometricFallback.
  ///
  /// In vi, this message translates to:
  /// **'Sinh trắc học không khả dụng. Hãy nhập PIN để tiếp tục.'**
  String get filesVaultBiometricFallback;

  /// No description provided for @filesVaultBiometricCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy mở khóa bằng sinh trắc học. Hãy nhập PIN để tiếp tục.'**
  String get filesVaultBiometricCancelled;

  /// No description provided for @vaultIndexLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải danh sách tệp Vault. Các tệp bảo vệ của bạn vẫn an toàn.'**
  String get vaultIndexLoadFailed;

  /// No description provided for @filesVaultOpenAction.
  ///
  /// In vi, this message translates to:
  /// **'Mở thư mục'**
  String get filesVaultOpenAction;

  /// No description provided for @filesVaultPinLengthError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập đúng 4 chữ số.'**
  String get filesVaultPinLengthError;

  /// No description provided for @filesVaultDecoyPinLengthError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập 4 chữ số hoặc để trống PIN mồi.'**
  String get filesVaultDecoyPinLengthError;

  /// No description provided for @filesVaultDecoyPinMatchError.
  ///
  /// In vi, this message translates to:
  /// **'PIN mồi phải khác PIN chính.'**
  String get filesVaultDecoyPinMatchError;

  /// No description provided for @filesVaultPinCreated.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo PIN thư mục bảo mật.'**
  String get filesVaultPinCreated;

  /// No description provided for @filesVaultLocked.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục bảo mật đang bị khóa. Hãy thử lại sau {seconds} giây.'**
  String filesVaultLocked(int seconds);

  /// No description provided for @filesVaultWrongPin.
  ///
  /// In vi, this message translates to:
  /// **'PIN không đúng. Bạn còn {attempts} lần thử.'**
  String filesVaultWrongPin(int attempts);

  /// No description provided for @filesVaultWipeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục bảo mật đã bị khóa'**
  String get filesVaultWipeTitle;

  /// No description provided for @filesVaultWipeAttemptsExceeded.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhập sai PIN quá nhiều lần.'**
  String get filesVaultWipeAttemptsExceeded;

  /// No description provided for @filesVaultWipeDescription.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể đợi hết thời gian khóa, hoặc xóa vĩnh viễn mọi tệp và PIN trong thư mục bảo mật để đặt lại. Thao tác này không thể hoàn tác.'**
  String get filesVaultWipeDescription;

  /// No description provided for @filesVaultWipeAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa dữ liệu thư mục'**
  String get filesVaultWipeAction;

  /// No description provided for @filesVaultWipeAuthTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực để xóa dữ liệu thư mục bảo mật'**
  String get filesVaultWipeAuthTitle;

  /// No description provided for @filesVaultWipeSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa dữ liệu và đặt lại thư mục bảo mật.'**
  String get filesVaultWipeSuccess;

  /// No description provided for @filesVaultWipeFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hoàn tất việc đặt lại thư mục bảo mật. Hãy kiểm tra tệp trước khi thử lại.'**
  String get filesVaultWipeFailed;

  /// No description provided for @filesActionMoveToVault.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển vào thư mục bảo mật'**
  String get filesActionMoveToVault;

  /// No description provided for @filesActionRename.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên tệp'**
  String get filesActionRename;

  /// No description provided for @filesActionShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ tệp'**
  String get filesActionShare;

  /// No description provided for @filesActionDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tệp'**
  String get filesActionDelete;

  /// No description provided for @filesRenameTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên tệp'**
  String get filesRenameTitle;

  /// No description provided for @filesRenameHint.
  ///
  /// In vi, this message translates to:
  /// **'Tên tệp mới'**
  String get filesRenameHint;

  /// No description provided for @filesRenameAction.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên'**
  String get filesRenameAction;

  /// No description provided for @filesDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa {filename}?'**
  String filesDeleteTitle(String filename);

  /// No description provided for @filesDeleteConfirmation.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này sẽ xóa vĩnh viễn {filename} khỏi thiết bị.'**
  String filesDeleteConfirmation(String filename);

  /// No description provided for @settingsClearCookiesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa cookie'**
  String get settingsClearCookiesTitle;

  /// No description provided for @settingsClearCookiesSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể cần đăng nhập lại vào các trang web'**
  String get settingsClearCookiesSubtitle;

  /// No description provided for @clearCookiesDialogTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa toàn bộ cookie trình duyệt?'**
  String get clearCookiesDialogTitle;

  /// No description provided for @clearCookiesDialogDescription.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này đăng xuất bạn khỏi các trang web trong VidKit. Lịch sử, dấu trang và tệp đã tải vẫn được giữ nguyên.'**
  String get clearCookiesDialogDescription;

  /// No description provided for @clearCookiesConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa cookie'**
  String get clearCookiesConfirm;

  /// No description provided for @clearCookiesInProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang xóa cookie trình duyệt'**
  String get clearCookiesInProgress;

  /// No description provided for @clearCookiesFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xóa cookie. Vui lòng thử lại.'**
  String get clearCookiesFailed;

  /// No description provided for @clearCookiesSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa cookie trình duyệt.'**
  String get clearCookiesSuccess;

  /// No description provided for @settingsDownloadsStorageSection.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống & bộ nhớ'**
  String get settingsDownloadsStorageSection;

  /// No description provided for @settingsDownloadNotificationsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo tải xuống'**
  String get settingsDownloadNotificationsTitle;

  /// No description provided for @settingsDownloadNotificationsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Hiển thị tiến trình tải và cảnh báo hoàn tất hoặc thất bại'**
  String get settingsDownloadNotificationsSubtitle;

  /// No description provided for @settingsBackgroundDownloadsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Độ tin cậy khi tải nền'**
  String get settingsBackgroundDownloadsTitle;

  /// No description provided for @settingsBackgroundDownloadsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại cài đặt pin Android cho các lượt tải dài'**
  String get settingsBackgroundDownloadsSubtitle;

  /// No description provided for @batteryOptimizationDialogTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giảm gián đoạn tải xuống?'**
  String get batteryOptimizationDialogTitle;

  /// No description provided for @batteryOptimizationDialogDescription.
  ///
  /// In vi, this message translates to:
  /// **'Android có thể tạm dừng lượt tải dài để tiết kiệm pin. Bạn có thể tùy chọn xem lại VidKit trong cài đặt pin hệ thống. Cho phép hoạt động nền không hạn chế có thể dùng nhiều pin hơn.'**
  String get batteryOptimizationDialogDescription;

  /// No description provided for @batteryOptimizationNotNow.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get batteryOptimizationNotNow;

  /// No description provided for @batteryOptimizationOpenSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở cài đặt'**
  String get batteryOptimizationOpenSettings;

  /// No description provided for @batteryOptimizationAlreadyEnabled.
  ///
  /// In vi, this message translates to:
  /// **'VidKit đã được phép hoạt động không bị tối ưu pin.'**
  String get batteryOptimizationAlreadyEnabled;

  /// No description provided for @batteryOptimizationSettingsOpened.
  ///
  /// In vi, this message translates to:
  /// **'Đã mở cài đặt pin. Hãy chọn VidKit nếu bạn muốn cho phép hoạt động nền.'**
  String get batteryOptimizationSettingsOpened;

  /// No description provided for @batteryOptimizationUnsupported.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt tối ưu pin chỉ khả dụng trên Android.'**
  String get batteryOptimizationUnsupported;

  /// No description provided for @batteryOptimizationOpenFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở cài đặt pin. Vui lòng thử lại.'**
  String get batteryOptimizationOpenFailed;

  /// No description provided for @settingsRetryFailedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại các tác vụ lỗi'**
  String get settingsRetryFailedTitle;

  /// No description provided for @settingsRetryFailedSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Đưa các lượt tải lỗi trở lại hàng chờ'**
  String get settingsRetryFailedSubtitle;

  /// No description provided for @settingsRetryFailedInProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải lại các tác vụ lỗi'**
  String get settingsRetryFailedInProgress;

  /// No description provided for @settingsRetryFailedNone.
  ///
  /// In vi, this message translates to:
  /// **'Không có lượt tải lỗi nào để thử lại.'**
  String get settingsRetryFailedNone;

  /// No description provided for @settingsRetryFailedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Số lượt tải lỗi đã đưa lại vào hàng chờ: {count}.'**
  String settingsRetryFailedSuccess(int count);

  /// No description provided for @settingsRetryFailedPartial.
  ///
  /// In vi, this message translates to:
  /// **'Đã đưa lại: {retried}. Không thể thử lại: {failed}.'**
  String settingsRetryFailedPartial(int retried, int failed);

  /// No description provided for @settingsRetryFailedError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể đưa các lượt tải lỗi trở lại hàng chờ. Vui lòng thử lại.'**
  String get settingsRetryFailedError;

  /// No description provided for @settingsClearCompletedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bản ghi tải xuống đã hoàn thành'**
  String get settingsClearCompletedTitle;

  /// No description provided for @settingsClearCompletedSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Các tệp đã tải vẫn được giữ trên thiết bị'**
  String get settingsClearCompletedSubtitle;

  /// No description provided for @settingsClearCompletedDialogTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa các bản ghi đã hoàn thành?'**
  String get settingsClearCompletedDialogTitle;

  /// No description provided for @settingsClearCompletedDialogDescription.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này chỉ xóa bản ghi tải xuống đã hoàn thành khỏi danh sách. Các tệp đã tải vẫn được giữ trên thiết bị.'**
  String get settingsClearCompletedDialogDescription;

  /// No description provided for @settingsClearCompletedConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bản ghi'**
  String get settingsClearCompletedConfirm;

  /// No description provided for @settingsClearCompletedInProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang xóa các bản ghi tải xuống đã hoàn thành'**
  String get settingsClearCompletedInProgress;

  /// No description provided for @settingsClearCompletedNone.
  ///
  /// In vi, this message translates to:
  /// **'Không có bản ghi tải xuống đã hoàn thành để xóa.'**
  String get settingsClearCompletedNone;

  /// No description provided for @settingsClearCompletedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Số bản ghi tải xuống đã xóa: {count}.'**
  String settingsClearCompletedSuccess(int count);

  /// No description provided for @settingsClearCompletedPartial.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa: {cleared}. Không thể xóa: {failed}.'**
  String settingsClearCompletedPartial(int cleared, int failed);

  /// No description provided for @settingsClearCompletedError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xóa các bản ghi tải xuống đã hoàn thành. Vui lòng thử lại.'**
  String get settingsClearCompletedError;

  /// No description provided for @settingsPrivacySecuritySection.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư & bảo mật'**
  String get settingsPrivacySecuritySection;

  /// No description provided for @settingsDiagnosticsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Không bắt buộc. Chia sẻ thông tin ứng dụng và thiết bị, sự kiện sử dụng và chi tiết sự cố với Google Firebase.'**
  String get settingsDiagnosticsSubtitle;

  /// No description provided for @settingsDiagnosticsUpdating.
  ///
  /// In vi, this message translates to:
  /// **'Đang cập nhật lựa chọn chia sẻ dữ liệu chẩn đoán'**
  String get settingsDiagnosticsUpdating;

  /// No description provided for @settingsDiagnosticsUpdateFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể cập nhật lựa chọn chia sẻ dữ liệu chẩn đoán. Vui lòng thử lại.'**
  String get settingsDiagnosticsUpdateFailed;

  /// No description provided for @notificationPermissionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi tiến trình tải xuống'**
  String get notificationPermissionTitle;

  /// No description provided for @notificationPermissionDescription.
  ///
  /// In vi, this message translates to:
  /// **'VidKit có thể hiển thị tiến trình và báo khi tệp hoàn tất hoặc gặp lỗi. Bạn có thể thay đổi lựa chọn này sau trong Cài đặt.'**
  String get notificationPermissionDescription;

  /// No description provided for @notificationPermissionNotNow.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get notificationPermissionNotNow;

  /// No description provided for @notificationPermissionContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get notificationPermissionContinue;

  /// No description provided for @notificationPermissionDenied.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo tải xuống vẫn đang tắt. Bạn có thể bật lại sau trong cài đặt hệ thống.'**
  String get notificationPermissionDenied;

  /// No description provided for @vaultLockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục bảo mật đã khóa'**
  String get vaultLockedTitle;

  /// No description provided for @vaultLockedDescription.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực lại để tiếp tục hoặc rời Thư mục bảo mật.'**
  String get vaultLockedDescription;

  /// No description provided for @vaultCurrentPinLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN hiện tại'**
  String get vaultCurrentPinLabel;

  /// No description provided for @vaultUnlockAction.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa'**
  String get vaultUnlockAction;

  /// No description provided for @vaultUseBiometricsAction.
  ///
  /// In vi, this message translates to:
  /// **'Dùng sinh trắc học'**
  String get vaultUseBiometricsAction;

  /// No description provided for @vaultRestoring.
  ///
  /// In vi, this message translates to:
  /// **'Đang khôi phục…'**
  String get vaultRestoring;

  /// No description provided for @vaultFileOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn cho {filename}'**
  String vaultFileOptions(String filename);

  /// No description provided for @vaultPlaySecureAction.
  ///
  /// In vi, this message translates to:
  /// **'Phát bảo mật'**
  String get vaultPlaySecureAction;

  /// No description provided for @vaultRestoreAction.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục về Thư viện'**
  String get vaultRestoreAction;

  /// No description provided for @vaultRestoreCollisionMessage.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tệp \"{filename}\". Khôi phục thành một bản sao riêng?'**
  String vaultRestoreCollisionMessage(String filename);

  /// No description provided for @vaultFilesProtected.
  ///
  /// In vi, this message translates to:
  /// **'Đã mã hóa · {count} tệp được bảo vệ'**
  String vaultFilesProtected(int count);

  /// No description provided for @vaultSettingsTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt Vault'**
  String get vaultSettingsTooltip;

  /// No description provided for @vaultSettingsAuthenticationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực để mở cài đặt Vault'**
  String get vaultSettingsAuthenticationTitle;

  /// No description provided for @vaultAuthenticationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực quyền truy cập Vault'**
  String get vaultAuthenticationTitle;

  /// No description provided for @vaultAuthenticateAction.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực'**
  String get vaultAuthenticateAction;

  /// No description provided for @vaultSettingsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt bảo mật'**
  String get vaultSettingsTitle;

  /// No description provided for @vaultSettingsLockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt Vault đã khóa'**
  String get vaultSettingsLockedTitle;

  /// No description provided for @vaultLeaveSettingsAction.
  ///
  /// In vi, this message translates to:
  /// **'Rời cài đặt Vault'**
  String get vaultLeaveSettingsAction;

  /// No description provided for @vaultPinManagementSection.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý mã PIN'**
  String get vaultPinManagementSection;

  /// No description provided for @vaultChangePrimaryPinTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mã PIN chính'**
  String get vaultChangePrimaryPinTitle;

  /// No description provided for @vaultChangePrimaryPinSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Dùng để mở khóa các tệp riêng tư'**
  String get vaultChangePrimaryPinSubtitle;

  /// No description provided for @vaultSetDecoyPinTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thiết lập PIN ngụy trang'**
  String get vaultSetDecoyPinTitle;

  /// No description provided for @vaultSetDecoyPinSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở thư mục rỗng khi bạn bị ép mở khóa'**
  String get vaultSetDecoyPinSubtitle;

  /// No description provided for @vaultBiometricsSection.
  ///
  /// In vi, this message translates to:
  /// **'Sinh trắc học'**
  String get vaultBiometricsSection;

  /// No description provided for @vaultBiometricUnlockTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa bằng vân tay hoặc khuôn mặt'**
  String get vaultBiometricUnlockTitle;

  /// No description provided for @vaultAuthenticatePinChangeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực thay đổi mã PIN'**
  String get vaultAuthenticatePinChangeTitle;

  /// No description provided for @vaultNewPrimaryPinHint.
  ///
  /// In vi, this message translates to:
  /// **'PIN mới (4 số)'**
  String get vaultNewPrimaryPinHint;

  /// No description provided for @vaultNewDecoyPinHint.
  ///
  /// In vi, this message translates to:
  /// **'PIN ngụy trang (4 số)'**
  String get vaultNewDecoyPinHint;

  /// No description provided for @vaultPrimaryPinDescription.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN này mở Thư mục bảo mật chứa các tệp riêng tư của bạn.'**
  String get vaultPrimaryPinDescription;

  /// No description provided for @vaultDecoyPinDescription.
  ///
  /// In vi, this message translates to:
  /// **'PIN ngụy trang mở một thư mục rỗng nếu ai đó ép bạn mở khóa. Mã này phải khác PIN chính.'**
  String get vaultDecoyPinDescription;

  /// No description provided for @vaultPinUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật mã PIN.'**
  String get vaultPinUpdated;

  /// No description provided for @vaultCredentialUpdateFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu mã PIN. Mã PIN cũ vẫn đang hoạt động. Hãy thử lại.'**
  String get vaultCredentialUpdateFailed;

  /// No description provided for @vaultBiometricSupportUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị này không hỗ trợ mở khóa bằng sinh trắc học.'**
  String get vaultBiometricSupportUnavailable;

  /// No description provided for @vaultBiometricChecking.
  ///
  /// In vi, this message translates to:
  /// **'Đang kiểm tra khả năng dùng sinh trắc học…'**
  String get vaultBiometricChecking;

  /// No description provided for @vaultBiometricEnableCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy thiết lập sinh trắc học. Tùy chọn vẫn tắt.'**
  String get vaultBiometricEnableCancelled;

  /// No description provided for @vaultBiometricEnableFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể cập nhật mở khóa sinh trắc học. Hãy thử lại.'**
  String get vaultBiometricEnableFailed;

  /// No description provided for @vaultPrimaryDecoyMatchError.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN chính phải khác mã PIN ngụy trang.'**
  String get vaultPrimaryDecoyMatchError;

  /// No description provided for @fakeVaultTitle.
  ///
  /// In vi, this message translates to:
  /// **'Video của tôi'**
  String get fakeVaultTitle;

  /// No description provided for @fakeVaultFlutterIntro.
  ///
  /// In vi, this message translates to:
  /// **'Học Flutter cơ bản'**
  String get fakeVaultFlutterIntro;

  /// No description provided for @fakeVaultCookingBasics.
  ///
  /// In vi, this message translates to:
  /// **'Nấu ăn cơ bản'**
  String get fakeVaultCookingBasics;

  /// No description provided for @fakeVaultMorningExercise.
  ///
  /// In vi, this message translates to:
  /// **'Bài tập thể dục sáng'**
  String get fakeVaultMorningExercise;

  /// No description provided for @playerBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get playerBack;

  /// No description provided for @playerPictureInPicture.
  ///
  /// In vi, this message translates to:
  /// **'Hình trong hình'**
  String get playerPictureInPicture;

  /// No description provided for @playerMoreOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn phát khác'**
  String get playerMoreOptions;

  /// No description provided for @playerPrevious.
  ///
  /// In vi, this message translates to:
  /// **'Video trước'**
  String get playerPrevious;

  /// No description provided for @playerNext.
  ///
  /// In vi, this message translates to:
  /// **'Video tiếp theo'**
  String get playerNext;

  /// No description provided for @playerPlaybackPosition.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí phát'**
  String get playerPlaybackPosition;

  /// No description provided for @playerPlaybackSpeed.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ phát'**
  String get playerPlaybackSpeed;

  /// No description provided for @playerLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải video…'**
  String get playerLoading;

  /// No description provided for @playerErrorTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không thể phát video này'**
  String get playerErrorTitle;

  /// No description provided for @playerErrorDescription.
  ///
  /// In vi, this message translates to:
  /// **'Hãy kiểm tra tệp hoặc kết nối rồi thử lại.'**
  String get playerErrorDescription;

  /// No description provided for @playerRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get playerRetry;

  /// No description provided for @playerTrackPosition.
  ///
  /// In vi, this message translates to:
  /// **'{current}/{total}: {name}'**
  String playerTrackPosition(int current, int total, String name);

  /// No description provided for @playerMissingMediaTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tệp không còn khả dụng'**
  String get playerMissingMediaTitle;

  /// No description provided for @playerMissingMediaDescription.
  ///
  /// In vi, this message translates to:
  /// **'Tệp này không còn khả dụng. Hãy quay lại danh sách để xóa hoặc chọn tệp khác.'**
  String get playerMissingMediaDescription;

  /// No description provided for @playerReturnToPlaylist.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại danh sách'**
  String get playerReturnToPlaylist;

  /// No description provided for @playerPictureInPictureFailed.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng hình trong hình hiện không khả dụng.'**
  String get playerPictureInPictureFailed;

  /// No description provided for @playerBrightness.
  ///
  /// In vi, this message translates to:
  /// **'Độ sáng: {value}%'**
  String playerBrightness(int value);

  /// No description provided for @playerVolume.
  ///
  /// In vi, this message translates to:
  /// **'Âm lượng: {value}%'**
  String playerVolume(int value);

  /// No description provided for @batchMediaSheetLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chọn nhiều phương tiện để tải xuống'**
  String get batchMediaSheetLabel;

  /// No description provided for @batchMediaFound.
  ///
  /// In vi, this message translates to:
  /// **'Đã tìm thấy {count} mục phương tiện'**
  String batchMediaFound(int count);

  /// No description provided for @batchSelectAll.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tất cả'**
  String get batchSelectAll;

  /// No description provided for @batchDeselectAll.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chọn tất cả'**
  String get batchDeselectAll;

  /// No description provided for @batchEmptyState.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy phương tiện nào trên trang này'**
  String get batchEmptyState;

  /// No description provided for @batchDownloadSelected.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống ({count})'**
  String batchDownloadSelected(int count);

  /// No description provided for @batchScanError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể quét trang này.'**
  String get batchScanError;

  /// No description provided for @batchScanRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get batchScanRetry;

  /// No description provided for @batchScanClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get batchScanClose;

  /// No description provided for @batchScanStale.
  ///
  /// In vi, this message translates to:
  /// **'Trang đã thay đổi trong khi quét. Hãy quét lại.'**
  String get batchScanStale;

  /// No description provided for @batchRescan.
  ///
  /// In vi, this message translates to:
  /// **'Quét lại'**
  String get batchRescan;

  /// No description provided for @batchQueueQueued.
  ///
  /// In vi, this message translates to:
  /// **'Đã xếp hàng {count} mục.'**
  String batchQueueQueued(int count);

  /// No description provided for @batchQueueSummary.
  ///
  /// In vi, this message translates to:
  /// **'Đã xếp hàng {accepted}; {failed} mục lỗi.'**
  String batchQueueSummary(int accepted, int failed);

  /// No description provided for @batchQueueRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại mục lỗi'**
  String get batchQueueRetry;

  /// No description provided for @batchViewProgress.
  ///
  /// In vi, this message translates to:
  /// **'Xem tiến trình'**
  String get batchViewProgress;

  /// No description provided for @batchDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get batchDone;

  /// No description provided for @filesSearchAction.
  ///
  /// In vi, this message translates to:
  /// **'Tìm tệp'**
  String get filesSearchAction;

  /// No description provided for @filesSearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm tệp trong thư viện...'**
  String get filesSearchHint;

  /// No description provided for @filesSortTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp tệp'**
  String get filesSortTooltip;

  /// No description provided for @filesSortNewest.
  ///
  /// In vi, this message translates to:
  /// **'Mới nhất'**
  String get filesSortNewest;

  /// No description provided for @filesSortOldest.
  ///
  /// In vi, this message translates to:
  /// **'Cũ nhất'**
  String get filesSortOldest;

  /// No description provided for @filesSortName.
  ///
  /// In vi, this message translates to:
  /// **'Tên (A–Z)'**
  String get filesSortName;

  /// No description provided for @filesSortSize.
  ///
  /// In vi, this message translates to:
  /// **'Dung lượng lớn nhất'**
  String get filesSortSize;

  /// No description provided for @filesSelectAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn nhiều'**
  String get filesSelectAction;

  /// No description provided for @filesSelectAllAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tất cả'**
  String get filesSelectAllAction;

  /// No description provided for @filesSelectedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn {count}'**
  String filesSelectedCount(int count);

  /// No description provided for @filesBulkDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa {count} tệp?'**
  String filesBulkDeleteTitle(int count);

  /// No description provided for @filesBulkDeleteConfirmation.
  ///
  /// In vi, this message translates to:
  /// **'Hành động này sẽ xóa vĩnh viễn {count} tệp đã chọn khỏi thiết bị.'**
  String filesBulkDeleteConfirmation(int count);

  /// No description provided for @filesBulkMoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đưa {count} tệp vào Két bảo mật?'**
  String filesBulkMoveTitle(int count);

  /// No description provided for @filesBulkDeletedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa {count} tệp.'**
  String filesBulkDeletedCount(int count);

  /// No description provided for @filesBulkMovedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã đưa {count} tệp vào Két bảo mật.'**
  String filesBulkMovedCount(int count);

  /// No description provided for @filesActionViewImage.
  ///
  /// In vi, this message translates to:
  /// **'Xem ảnh'**
  String get filesActionViewImage;

  /// No description provided for @downloadsConverting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chuyển đổi sang MP3…'**
  String get downloadsConverting;

  /// No description provided for @downloadsConvertingProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang chuyển đổi sang MP3 ({progress}%)…'**
  String downloadsConvertingProgress(int progress);

  /// No description provided for @downloadsPublishing.
  ///
  /// In vi, this message translates to:
  /// **'Đang lưu vào thiết bị…'**
  String get downloadsPublishing;

  /// No description provided for @downloadsClearCompletedAction.
  ///
  /// In vi, this message translates to:
  /// **'Dọn mục đã xong'**
  String get downloadsClearCompletedAction;

  /// No description provided for @downloadsClearedCompletedMessage.
  ///
  /// In vi, this message translates to:
  /// **'Đã dọn {count} mục đã tải xong.'**
  String downloadsClearedCompletedMessage(int count);

  /// No description provided for @deviceMediaAllAlbums.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả video'**
  String get deviceMediaAllAlbums;

  /// No description provided for @deviceMediaAlbumLabel.
  ///
  /// In vi, this message translates to:
  /// **'Album'**
  String get deviceMediaAlbumLabel;

  /// No description provided for @deviceMediaRefresh.
  ///
  /// In vi, this message translates to:
  /// **'Làm mới'**
  String get deviceMediaRefresh;

  /// No description provided for @browserBookmarksSearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm dấu trang...'**
  String get browserBookmarksSearchHint;

  /// No description provided for @browserBookmarksNoMatches.
  ///
  /// In vi, this message translates to:
  /// **'Không có dấu trang nào khớp tìm kiếm.'**
  String get browserBookmarksNoMatches;

  /// No description provided for @browserStartPageBookmarkBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Hãy mở một trang web trước khi lưu dấu trang.'**
  String get browserStartPageBookmarkBlocked;

  /// No description provided for @settingsRateAppTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá VidKit'**
  String get settingsRateAppTitle;

  /// No description provided for @settingsRateAppSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Gửi đánh giá trên cửa hàng ứng dụng'**
  String get settingsRateAppSubtitle;

  /// No description provided for @downloadsNotificationDownloadingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải xuống video'**
  String get downloadsNotificationDownloadingTitle;

  /// No description provided for @downloadsNotificationProcessing.
  ///
  /// In vi, this message translates to:
  /// **'{title} (Đang xử lý)'**
  String downloadsNotificationProcessing(String title);

  /// No description provided for @downloadsStoragePermissionRequired.
  ///
  /// In vi, this message translates to:
  /// **'Cần quyền lưu trữ để lưu tệp vào thư mục công khai'**
  String get downloadsStoragePermissionRequired;

  /// No description provided for @downloadsNetworkInterrupted.
  ///
  /// In vi, this message translates to:
  /// **'Gián đoạn kết nối mạng'**
  String get downloadsNetworkInterrupted;

  /// No description provided for @downloadsInterruptedTapRetry.
  ///
  /// In vi, this message translates to:
  /// **'Gián đoạn - Bấm thử lại'**
  String get downloadsInterruptedTapRetry;

  /// No description provided for @downloadsNotificationInterruptedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống bị gián đoạn'**
  String get downloadsNotificationInterruptedTitle;

  /// No description provided for @downloadsNotificationInterruptedBody.
  ///
  /// In vi, this message translates to:
  /// **'Tệp \"{title}\" chưa hoàn tất. Bấm để thử lại.'**
  String downloadsNotificationInterruptedBody(String title);

  /// No description provided for @downloadsCompletionError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hoàn tất tải xuống: {error}'**
  String downloadsCompletionError(String error);

  /// No description provided for @downloadsInterruptedError.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống bị gián đoạn: {error}'**
  String downloadsInterruptedError(String error);

  /// No description provided for @downloadsFileNotFoundError.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tệp đã tải xuống'**
  String get downloadsFileNotFoundError;

  /// No description provided for @downloadsPersistConversionError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu trạng thái chuyển đổi: {error}'**
  String downloadsPersistConversionError(String error);

  /// No description provided for @downloadsConversionFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể chuyển đổi tệp tải xuống sang MP3'**
  String get downloadsConversionFailed;

  /// No description provided for @downloadsPersistPublishError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu trạng thái xuất bản: {error}'**
  String downloadsPersistPublishError(String error);

  /// No description provided for @downloadsVerifyFileError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kiểm tra tệp đã xuất bản: {error}'**
  String downloadsVerifyFileError(String error);

  /// No description provided for @downloadsPrepareDestinationError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể chuẩn bị nơi lưu tệp: {error}'**
  String downloadsPrepareDestinationError(String error);

  /// No description provided for @downloadsSaveToDeviceError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu tệp vào bộ nhớ thiết bị: {error}'**
  String downloadsSaveToDeviceError(String error);

  /// No description provided for @downloadsPersistCompleteError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu trạng thái hoàn tất: {error}'**
  String downloadsPersistCompleteError(String error);

  /// No description provided for @downloadsNotificationCompletedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất tải xuống'**
  String get downloadsNotificationCompletedTitle;

  /// No description provided for @downloadsRecoverConversionError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể khôi phục chuyển đổi: {error}'**
  String downloadsRecoverConversionError(String error);

  /// No description provided for @downloadsSaveFailedTapRetry.
  ///
  /// In vi, this message translates to:
  /// **'Lưu tệp thất bại - Bấm thử lại'**
  String get downloadsSaveFailedTapRetry;

  /// No description provided for @downloadsNotificationSaveFailedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu tệp tải xuống'**
  String get downloadsNotificationSaveFailedTitle;

  /// No description provided for @downloadsDiscardError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hủy tải xuống: {error}'**
  String downloadsDiscardError(String error);

  /// No description provided for @guideMockupBrowserTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trình duyệt VidKit'**
  String get guideMockupBrowserTitle;

  /// No description provided for @guideMockupVideoSites.
  ///
  /// In vi, this message translates to:
  /// **'Trang web video'**
  String get guideMockupVideoSites;

  /// No description provided for @shieldsPanelTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khiên bảo vệ VidKit'**
  String get shieldsPanelTitle;

  /// No description provided for @shieldsGlobalSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Bảo vệ toàn trình duyệt'**
  String get shieldsGlobalSubtitle;

  /// No description provided for @shieldsStatusUp.
  ///
  /// In vi, this message translates to:
  /// **'Khiên đang BẬT'**
  String get shieldsStatusUp;

  /// No description provided for @shieldsStatusDown.
  ///
  /// In vi, this message translates to:
  /// **'Khiên đang TẮT'**
  String get shieldsStatusDown;

  /// No description provided for @shieldsBlockedThisPage.
  ///
  /// In vi, this message translates to:
  /// **'Trên trang này'**
  String get shieldsBlockedThisPage;

  /// No description provided for @shieldsBlockedTotal.
  ///
  /// In vi, this message translates to:
  /// **'Tổng đã chặn'**
  String get shieldsBlockedTotal;

  /// No description provided for @shieldsProtectionLevelLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mức độ chặn'**
  String get shieldsProtectionLevelLabel;

  /// No description provided for @shieldsLevelStandard.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu chuẩn'**
  String get shieldsLevelStandard;

  /// No description provided for @shieldsLevelStandardDesc.
  ///
  /// In vi, this message translates to:
  /// **'Chặn quảng cáo, trình theo dõi và popup phổ biến mà không làm vỡ trang.'**
  String get shieldsLevelStandardDesc;

  /// No description provided for @shieldsLevelAggressive.
  ///
  /// In vi, this message translates to:
  /// **'Mạnh mẽ'**
  String get shieldsLevelAggressive;

  /// No description provided for @shieldsLevelAggressiveDesc.
  ///
  /// In vi, this message translates to:
  /// **'Chặn thêm trình phân tích bên thứ ba và gỡ khóa cuộn chống chặn quảng cáo.'**
  String get shieldsLevelAggressiveDesc;

  /// No description provided for @shieldsPopupsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chặn cửa sổ bật lên'**
  String get shieldsPopupsTitle;

  /// No description provided for @shieldsPopupsDesc.
  ///
  /// In vi, this message translates to:
  /// **'Ngăn trang web tự ý mở tab hoặc popup quảng cáo'**
  String get shieldsPopupsDesc;

  /// No description provided for @shieldsTrackingParamsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tham số theo dõi'**
  String get shieldsTrackingParamsTitle;

  /// No description provided for @shieldsTrackingParamsDesc.
  ///
  /// In vi, this message translates to:
  /// **'Loại bỏ utm_*, fbclid, gclid khỏi đường dẫn trước khi tải'**
  String get shieldsTrackingParamsDesc;

  /// No description provided for @shieldsFingerprintTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chống dấu vân tay & GPC'**
  String get shieldsFingerprintTitle;

  /// No description provided for @shieldsFingerprintDesc.
  ///
  /// In vi, this message translates to:
  /// **'Gửi tín hiệu Global Privacy Control và làm nhiễu dấu vân tay trình duyệt'**
  String get shieldsFingerprintDesc;

  /// No description provided for @shieldsFilterListsStatus.
  ///
  /// In vi, this message translates to:
  /// **'{domains} tên miền · {cosmetics} bộ lọc giao diện'**
  String shieldsFilterListsStatus(int domains, int cosmetics);

  /// No description provided for @shieldsUpdateFiltersAction.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật bộ lọc'**
  String get shieldsUpdateFiltersAction;

  /// No description provided for @shieldsUpdateFiltersSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật bộ lọc mới nhất'**
  String get shieldsUpdateFiltersSuccess;

  /// No description provided for @shieldsUpdateFiltersFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể cập nhật bộ lọc'**
  String get shieldsUpdateFiltersFailed;

  /// No description provided for @filesFilterImage.
  ///
  /// In vi, this message translates to:
  /// **'Hình ảnh'**
  String get filesFilterImage;

  /// No description provided for @filesFilterImageName.
  ///
  /// In vi, this message translates to:
  /// **'hình ảnh'**
  String get filesFilterImageName;

  /// No description provided for @downloadsOpenLibraryAction.
  ///
  /// In vi, this message translates to:
  /// **'Mở thư viện'**
  String get downloadsOpenLibraryAction;

  /// No description provided for @settingsSaveLocationResetTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục thư mục mặc định'**
  String get settingsSaveLocationResetTooltip;

  /// No description provided for @settingsSaveLocationResetSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã khôi phục vị trí lưu mặc định'**
  String get settingsSaveLocationResetSuccess;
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
