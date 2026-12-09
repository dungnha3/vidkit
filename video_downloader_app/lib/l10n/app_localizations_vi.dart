// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get fileMutationRecoveryPending =>
      'Một thay đổi tệp cần được phục hồi. Thử lại chỉ sửa các danh sách đã lưu, không lặp thao tác tệp. Nếu thông báo còn xuất hiện, chưa thể xác nhận kết quả bị gián đoạn; hãy kiểm tra tệp trước khi thao tác lại.';

  @override
  String get appTitle => 'VidKit - Video Downloader & Tool';

  @override
  String get navBrowser => 'Trang chủ';

  @override
  String get navDownloads => 'Tải xuống';

  @override
  String get navFiles => 'Thư viện';

  @override
  String get navSettings => 'Cài đặt';

  @override
  String get settingsHelpAboutSection => 'Trợ giúp & giới thiệu';

  @override
  String get settingsLanguage => 'Ngôn ngữ';

  @override
  String get settingsChooseLanguage => 'Chọn ngôn ngữ';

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
  String get downloadsEmpty => 'Chưa có video nào';

  @override
  String get downloadsPaused => 'Đã tạm dừng';

  @override
  String get downloadsCompleted => 'Hoàn thành';

  @override
  String get downloadsFailed => 'Lỗi tải xuống';

  @override
  String get actionResume => 'Tiếp tục';

  @override
  String get actionPause => 'Tạm dừng';

  @override
  String get actionCancel => 'Hủy';

  @override
  String get actionRetry => 'Thử lại';

  @override
  String get actionCreate => 'Tạo';

  @override
  String get actionSave => 'Lưu';

  @override
  String get actionDelete => 'Xóa';

  @override
  String get actionCopyLink => 'Sao chép liên kết';

  @override
  String get settingsTheme => 'Giao diện';

  @override
  String get settingsThemeSystemDescription =>
      'Tự động theo giao diện của thiết bị';

  @override
  String get settingsThemeDark => 'Tối';

  @override
  String get settingsThemeLight => 'Sáng';

  @override
  String get settingsThemeSystem => 'Hệ thống';

  @override
  String get vaultSetupPin => 'Tạo mã PIN mới';

  @override
  String get browserSearchHint => 'Nhập URL hoặc tìm kiếm...';

  @override
  String get browserSearchSuggestionsEmpty => 'Nhập để tìm kiếm…';

  @override
  String browserSuggestionAction(String suggestion) {
    return 'Tìm kiếm hoặc mở $suggestion';
  }

  @override
  String get browserDetectedMediaAction => 'Tải video đã phát hiện';

  @override
  String get browserBackAction => 'Quay lại';

  @override
  String get browserAddressBarLabel => 'Thanh địa chỉ và tìm kiếm';

  @override
  String browserOpenTabsAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mở $count tab',
    );
    return '$_temp0';
  }

  @override
  String browserRunningDownloadsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đang tải $count mục',
    );
    return '$_temp0';
  }

  @override
  String get browserMenuAction => 'Mở menu trình duyệt';

  @override
  String get browserHistoryAction => 'Lịch sử';

  @override
  String get browserAddBookmarkAction => 'Thêm dấu trang';

  @override
  String get browserBookmarkNameLabel => 'Tên';

  @override
  String get browserBookmarkFolderLabel => 'Thư mục';

  @override
  String get browserBookmarkRootFolder => 'Thư mục gốc';

  @override
  String get browserBookmarkNameRequired => 'Nhập tên dấu trang';

  @override
  String get browserBookmarkSaved => 'Đã lưu dấu trang';

  @override
  String get browserBookmarkDuplicate =>
      'Trang này đã được lưu dấu trang. Không có thay đổi nào.';

  @override
  String get browserManageBookmarksAction => 'Quản lý dấu trang';

  @override
  String get browserDownloadStorageSettingsAction =>
      'Cài đặt tải xuống và bộ nhớ';

  @override
  String get browserUserGuideAction => 'Hướng dẫn sử dụng';

  @override
  String get browserAddTabAction => 'Thêm tab mới';

  @override
  String get browserCloseTabAction => 'Đóng tab';

  @override
  String get browserTabsTitle => 'Tab';

  @override
  String get browserNoOpenTabs => 'Không có tab nào đang mở';

  @override
  String get browserQuickLinksTitle => 'Lối tắt';

  @override
  String get browserToolsTitle => 'Công cụ';

  @override
  String get browserAudioDownloadTitle => 'Tải âm thanh';

  @override
  String get browserAudioDownloadSubtitle => 'Trích xuất MP3';

  @override
  String get browserCompressVideoTitle => 'Nén video';

  @override
  String get browserCompressVideoSubtitle => 'Giảm dung lượng';

  @override
  String get browserComingSoon => 'Sắp ra mắt';

  @override
  String get browserDownloadOptionsTitle => 'Chọn chất lượng';

  @override
  String get downloadOptionsVideoStarted => 'Đã bắt đầu tải video trong nền.';

  @override
  String get downloadOptionsAudioStarted =>
      'Đã bắt đầu tải âm thanh. Tệp sẽ được chuyển sang MP3.';

  @override
  String get downloadOptionsViewProgress => 'XEM TIẾN TRÌNH';

  @override
  String get downloadOptionsStreamingTitle => 'Video trực tuyến';

  @override
  String get downloadOptionsNoFormats => 'Không tìm thấy định dạng phù hợp';

  @override
  String get downloadOptionsAudioStandard => 'Tiêu chuẩn (128 kbps)';

  @override
  String get downloadOptionsAudioHigh => 'Chất lượng cao (256 kbps)';

  @override
  String get downloadOptionsAudioStudio => 'Chất lượng phòng thu (320 kbps)';

  @override
  String get downloadOptionsDetectedStream => 'Luồng media đã phát hiện';

  @override
  String downloadOptionsFormat(String format) {
    return 'Định dạng: $format';
  }

  @override
  String downloadOptionsResolution(String resolution) {
    return 'Độ phân giải: $resolution';
  }

  @override
  String downloadOptionsEstimatedSize(int size) {
    return 'Dung lượng ước tính: $size MB';
  }

  @override
  String get downloadOptionsRequiresAccess =>
      'Cần Pro hoặc lượt mở khóa cho một video';

  @override
  String get downloadOptionsIncluded => 'Đã bao gồm';

  @override
  String get downloadOptionsVideoTab => 'Video (MP4)';

  @override
  String get downloadOptionsAudioTab => 'Âm thanh (MP3)';

  @override
  String get browserChooseDownloadPrompt => 'Chọn nội dung cần tải';

  @override
  String browserDetectedVideos(int count) {
    return 'Đã phát hiện $count video';
  }

  @override
  String get browserBatchGrabberTitle => 'Tải hàng loạt';

  @override
  String get browserBatchGrabberSubtitle =>
      'Lấy tất cả nội dung đa phương tiện trên trang này';

  @override
  String get browserUnknownSource => 'Nguồn không xác định';

  @override
  String browserVideoFrom(String source) {
    return 'Video từ $source';
  }

  @override
  String get browserChooseQualityAction => 'Chọn chất lượng';

  @override
  String get browserBatchScanning => 'Đang quét nội dung trên trang…';

  @override
  String get browserAdblockTitle => 'Chặn quảng cáo';

  @override
  String get browserAdblockDesc =>
      'Chặn quảng cáo và theo dõi trên các trang web';

  @override
  String get clipboardTitle => 'Phát hiện liên kết từ bộ nhớ tạm';

  @override
  String get clipboardSub =>
      'Kiểm tra liên kết đã sao chép trên thiết bị khi bạn quay lại VidKit';

  @override
  String get settingsBrowserSection => 'Trình duyệt';

  @override
  String get pauseAll => 'Tạm dừng tất cả';

  @override
  String get resumeAll => 'Tiếp tục tất cả';

  @override
  String queuedTasks(int count) {
    return '$count tác vụ đang chờ';
  }

  @override
  String get vaultTitle => 'Bảo mật';

  @override
  String get browserBookmarks => 'Đánh dấu';

  @override
  String get browserBookmarksNestedTitle => 'Thư mục dấu trang';

  @override
  String get browserCreateFolderAction => 'Tạo thư mục';

  @override
  String get browserFolderNameLabel => 'Tên thư mục';

  @override
  String get browserFolderNameRequired => 'Nhập tên thư mục';

  @override
  String get browserFolderCreated => 'Đã tạo thư mục';

  @override
  String get browserRenameAction => 'Đổi tên';

  @override
  String get browserNameRequired => 'Nhập tên';

  @override
  String get browserNameUpdated => 'Đã cập nhật tên';

  @override
  String get browserEditUrlAction => 'Sửa URL';

  @override
  String get browserUrlLabel => 'Địa chỉ web';

  @override
  String get browserUrlRequired => 'Nhập URL';

  @override
  String get browserUrlInvalid => 'Nhập URL HTTP hoặc HTTPS hợp lệ';

  @override
  String get browserUrlUpdated => 'Đã cập nhật liên kết';

  @override
  String get browserMoveAction => 'Di chuyển';

  @override
  String get browserMoveTitle => 'Di chuyển đến';

  @override
  String get browserCurrentLocation => 'Vị trí hiện tại';

  @override
  String get browserMoved => 'Đã di chuyển';

  @override
  String get browserDeleteAction => 'Xóa';

  @override
  String browserDeleteTitle(String name) {
    return 'Xóa $name?';
  }

  @override
  String get browserDeleteBookmarkConfirmation =>
      'Thao tác này sẽ xóa vĩnh viễn dấu trang này.';

  @override
  String get browserDeleteFolderConfirmation =>
      'Thao tác này sẽ xóa vĩnh viễn thư mục này và mọi nội dung bên trong.';

  @override
  String get browserDeleted => 'Đã xóa';

  @override
  String get browserBookmarksLoading => 'Đang tải dấu trang';

  @override
  String get browserBookmarksEmpty => 'Chưa có dấu trang';

  @override
  String browserBookmarkOptions(String title) {
    return 'Tùy chọn cho $title';
  }

  @override
  String browserOpenFolderAction(String title) {
    return 'Mở thư mục $title';
  }

  @override
  String browserOpenBookmarkAction(String title) {
    return 'Mở dấu trang $title';
  }

  @override
  String get browserHistory => 'Lịch sử';

  @override
  String get browserHistoryClearAction => 'Xóa lịch sử';

  @override
  String get browserHistoryClearShort => 'Xóa';

  @override
  String get browserHistoryClearTitle => 'Xóa toàn bộ lịch sử?';

  @override
  String get browserHistoryClearConfirmation =>
      'Thao tác này sẽ xóa vĩnh viễn toàn bộ lịch sử duyệt web khỏi thiết bị này. Dấu trang và tệp đã tải vẫn được giữ nguyên.';

  @override
  String get settingsBrowserHistorySubtitle =>
      'Xóa vĩnh viễn các trang đã truy cập trên thiết bị này';

  @override
  String get browserHistoryCleared => 'Đã xóa lịch sử';

  @override
  String get browserHistoryEmpty => 'Chưa có lịch sử duyệt web';

  @override
  String get browserHistoryToday => 'Hôm nay';

  @override
  String get browserHistoryYesterday => 'Hôm qua';

  @override
  String get browserHistoryRemoveAction => 'Xóa khỏi lịch sử';

  @override
  String get browserHistoryLoading => 'Đang tải lịch sử';

  @override
  String get vaultDecrypting => 'Đang giải mã an toàn...';

  @override
  String get actionDeletePermanently => 'Xóa Vĩnh Viễn';

  @override
  String get vaultDeleteConfirmMsg =>
      'Bạn có chắc chắn muốn xóa vĩnh viễn tệp này khỏi thư mục bảo mật không?';

  @override
  String get vaultDeleteFailedProtected =>
      'Không thể xóa tệp và tệp vẫn được bảo vệ. Hãy thử lại.';

  @override
  String get vaultEmpty => 'Thư mục bảo mật trống';

  @override
  String get vaultEmptySub => 'Các video được bảo mật sẽ hiển thị ở đây';

  @override
  String get onboardingNext => 'Tiếp tục';

  @override
  String onboardingStepProgress(int current, int total) {
    return 'Bước $current trên $total';
  }

  @override
  String get onboardingSkip => 'Bỏ qua';

  @override
  String get onboardingTermsAgree => 'Tôi đồng ý với ';

  @override
  String get onboardingTerms => 'Điều khoản sử dụng';

  @override
  String get onboardingPrivacy => 'Chính sách bảo mật';

  @override
  String get onboardingAgreePrompt =>
      'Vui lòng đồng ý với Điều khoản sử dụng để tiếp tục';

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
  String get splashSubtitle => 'DUYỆT · LƯU · SẮP XẾP';

  @override
  String get tabSuspendedTitle => 'Tab đã tạm dừng để tiết kiệm bộ nhớ';

  @override
  String get tabSuspendedDesc => 'Chạm để tự động tải lại trang';

  @override
  String get tabReloadAction => 'Tải lại trang';

  @override
  String get feedbackTitle => 'Phản hồi';

  @override
  String get settingsFeedbackTitle => 'Gửi phản hồi';

  @override
  String get settingsFeedbackSubtitle =>
      'Cho chúng tôi biết trải nghiệm của bạn';

  @override
  String get feedbackIntro =>
      'Hãy cho chúng tôi biết điều gì đã xảy ra. VidKit sẽ chuẩn bị email để bạn xem lại và gửi.';

  @override
  String get feedbackIssueMediaDetection =>
      'Không thấy nút tải video hoặc không bắt được liên kết';

  @override
  String get feedbackIssueBrowsing =>
      'Không tải được trang hoặc không thể duyệt web';

  @override
  String get feedbackIssueAds => 'Quá nhiều quảng cáo gây gián đoạn';

  @override
  String get feedbackIssueDownloadFailed =>
      'Tải xuống thất bại hoặc dừng giữa chừng';

  @override
  String get feedbackIssueSlowDownload => 'Tốc độ tải xuống quá chậm';

  @override
  String get feedbackIssuePlayback => 'Video đã tải không phát được';

  @override
  String get feedbackIssueVault => 'Lỗi Kho bảo mật hoặc tệp ẩn';

  @override
  String get feedbackIssueOther => 'Phản hồi khác';

  @override
  String get feedbackDescriptionLabel =>
      'Chi tiết (không bắt buộc, ít nhất 6 ký tự)';

  @override
  String get feedbackDescriptionHint =>
      'Mô tả điều đã xảy ra hoặc chia sẻ ý tưởng…';

  @override
  String get feedbackContinueEmail => 'Tiếp tục trong email';

  @override
  String get feedbackEmailUnavailable =>
      'Không thể mở ứng dụng email. Vui lòng thử lại.';

  @override
  String get feedbackEmailSubject => 'Phản hồi về VidKit';

  @override
  String get feedbackEmailCategoriesLabel => 'Loại vấn đề';

  @override
  String get feedbackEmailDetailsLabel => 'Chi tiết';

  @override
  String get downloadsEmptyDesc =>
      'Các video bạn tải từ trình duyệt sẽ xuất hiện và được quản lý tại đây.';

  @override
  String get downloadsActive => 'ĐANG TẢI';

  @override
  String get downloadsDoneTitle => 'HOÀN TẤT';

  @override
  String get downloadsWaitingWifi => 'Chờ Wi‑Fi';

  @override
  String get wifiOnlyDownloadTitle => 'Chỉ tải bằng Wi‑Fi';

  @override
  String get wifiOnlyDownloadSubtitle => 'Tự chờ và tiếp tục khi có Wi‑Fi';

  @override
  String get downloadsStarting => 'Đang bắt đầu...';

  @override
  String downloadsFailedDetail(String error) {
    return 'Lỗi: $error';
  }

  @override
  String downloadsPausedProgress(int progress) {
    return 'Đã tạm dừng ($progress%)';
  }

  @override
  String get downloadsWaiting => 'Đang chờ…';

  @override
  String get downloadsPlaybackFileMissing => 'Không tìm thấy tệp video đã tải.';

  @override
  String get downloadsShareFileMissing =>
      'Không tìm thấy tệp đã tải để chia sẻ.';

  @override
  String get downloadsClearTaskRecord => 'Xóa bản ghi tác vụ';

  @override
  String get downloadsCancelTask => 'Hủy tác vụ';

  @override
  String get downloadsDiscardTitle => 'Hủy tải xuống?';

  @override
  String get downloadsDiscardMessage =>
      'Tác vụ sẽ bị hủy và mọi dữ liệu tải dở có thể tiếp tục sẽ bị xóa.';

  @override
  String get downloadsDiscardConfirm => 'Hủy tải';

  @override
  String get downloadsDiscardFailed =>
      'Không thể hủy tải xuống. Vui lòng thử lại.';

  @override
  String get legalNoYtTitle => 'Không hỗ trợ tải từ YouTube';

  @override
  String get legalNoYtDesc =>
      'Do điều khoản dịch vụ của Google và chính sách của Play Store, ứng dụng không hỗ trợ tải video từ YouTube.';

  @override
  String get legalNoYtAlternativesTitle => 'Các lựa chọn chính thức';

  @override
  String get legalNoYtAlternativePremium =>
      'Dùng YouTube Premium để xem ngoại tuyến chính thức';

  @override
  String get legalNoYtAlternativeMusic =>
      'Dùng YouTube Music để nghe nhạc ngoại tuyến';

  @override
  String get legalNoYtAlternativeSites =>
      'Tải xuống từ các trang web khác được hỗ trợ';

  @override
  String get legalGotIt => 'Tôi đã hiểu';

  @override
  String get legalCopyrightTitle => 'Xác nhận Bản quyền';

  @override
  String get legalCopyrightDesc =>
      'Tôi xác nhận nội dung đã chọn do tôi tạo hoặc sở hữu, thuộc phạm vi công cộng, hoặc tôi được phép tải xuống. Tôi chịu trách nhiệm tuân thủ bản quyền và điều khoản của trang nguồn.';

  @override
  String get legalDecline => 'Từ chối';

  @override
  String get legalAgree => 'Đồng ý';

  @override
  String get legalCopyrightNoticeTitle => 'Thông báo bản quyền';

  @override
  String get legalTermsTitle => 'Điều khoản sử dụng';

  @override
  String get legalTermsSubtitle => 'Quy định sử dụng và bản quyền';

  @override
  String get legalPrivacyTitle => 'Chính sách bảo mật';

  @override
  String get legalPrivacySubtitle => 'Cách dữ liệu được xử lý';

  @override
  String get legalClose => 'Đóng';

  @override
  String get legalHelpAndLegal => 'Trợ giúp & pháp lý';

  @override
  String get diagnosticsConsentTitle => 'Chia sẻ dữ liệu chẩn đoán';

  @override
  String get diagnosticsConsentSubtitle =>
      'Tùy chọn; có thể thay đổi trong Cài đặt.';

  @override
  String get adPrivacyOptionsTitle => 'Lựa chọn quyền riêng tư quảng cáo';

  @override
  String get adPrivacyOptionsSubtitle =>
      'Xem lại cách Google sử dụng dữ liệu cho quảng cáo';

  @override
  String get adPrivacyOptionsUpdated =>
      'Đã cập nhật lựa chọn quyền riêng tư quảng cáo.';

  @override
  String get adPrivacyOptionsUnavailable =>
      'Lựa chọn quyền riêng tư quảng cáo hiện không khả dụng.';

  @override
  String get adPrivacyOptionsError =>
      'Không thể mở lựa chọn quyền riêng tư quảng cáo. Vui lòng thử lại.';

  @override
  String get operationFailed =>
      'Không thể hoàn tất thao tác. Vui lòng thử lại.';

  @override
  String get contentLoadFailed => 'Không thể tải nội dung.';

  @override
  String get vaultPlaybackFailed => 'Không thể mở tệp bảo mật.';

  @override
  String get vaultRestoreFailed => 'Không thể khôi phục tệp.';

  @override
  String get fileMoveFailed => 'Không thể di chuyển tệp.';

  @override
  String get fileRenameFailed => 'Không thể đổi tên tệp.';

  @override
  String get fileDeleteFailed => 'Không thể xóa tệp.';

  @override
  String get cacheCleanupFailed => 'Không thể dọn dẹp bộ nhớ đệm.';

  @override
  String get settingsClearCacheTitle => 'Xóa bộ nhớ đệm trình duyệt';

  @override
  String get settingsClearCacheSubtitle =>
      'Xóa dữ liệu trang web và ứng dụng tạm thời';

  @override
  String get clearCacheDialogTitle => 'Xóa bộ nhớ đệm trình duyệt?';

  @override
  String get clearCacheDialogDescription =>
      'Thao tác này xóa dữ liệu trang web và ứng dụng tạm thời. Cookie, lịch sử, dấu trang và tệp đã tải vẫn được giữ nguyên.';

  @override
  String get clearCacheConfirm => 'Xóa bộ nhớ đệm';

  @override
  String get cacheCleanupInProgress => 'Đang xóa bộ nhớ đệm trình duyệt';

  @override
  String get cacheCleanupSuccess => 'Đã xóa bộ nhớ đệm trình duyệt.';

  @override
  String get subscriptionTitle => 'Mở khóa thêm tính năng VidKit';

  @override
  String get settingsProMemberTitle => 'Thành viên Pro';

  @override
  String get settingsUpgradeProTitle => 'Nâng cấp lên Pro';

  @override
  String get settingsUpgradeProDescription =>
      'Mở khóa chất lượng 4K, tải hàng loạt và trải nghiệm không quảng cáo';

  @override
  String get settingsAppVersion => 'Phiên bản ứng dụng';

  @override
  String get settingsLoading => 'Đang tải…';

  @override
  String get settingsDefaultBrowserTitle => 'Đặt làm trình duyệt mặc định';

  @override
  String get settingsDefaultBrowserSubtitle =>
      'Mở các liên kết video được hỗ trợ trong VidKit';

  @override
  String get settingsSaveLocationTitle => 'Vị trí lưu tệp';

  @override
  String settingsSaveLocationChanged(String path) {
    return 'Đã đổi vị trí lưu sang: $path';
  }

  @override
  String get settingsOpenSourceLicenses => 'Giấy phép mã nguồn mở';

  @override
  String get settingsOpenSourceLicensesSubtitle => 'Xem thư viện bên thứ ba';

  @override
  String get subscriptionSubtitle => 'Chọn gói phù hợp với bạn.';

  @override
  String get subscriptionBenefitNoAds =>
      'Duyệt web và tải xuống không quảng cáo';

  @override
  String get subscriptionBenefit4k => 'Chất lượng tải xuống 4K';

  @override
  String get subscriptionBenefitBatchDownloads => 'Tải xuống hàng loạt';

  @override
  String get subscriptionBenefitFastDownloads => 'Tải đa luồng nhanh hơn';

  @override
  String get subscriptionLoadingPackages => 'Đang tải các gói…';

  @override
  String get subscriptionPackagesUnavailable => 'Hiện chưa có gói đăng ký nào.';

  @override
  String get subscriptionPackagesError => 'Không thể tải các gói đăng ký.';

  @override
  String get subscriptionRetry => 'Thử lại';

  @override
  String get subscriptionPurchase => 'Tiếp tục';

  @override
  String get subscriptionPurchaseSuccess =>
      'Quyền truy cập Pro của bạn đã hoạt động.';

  @override
  String get subscriptionPurchaseFailed => 'Không thể hoàn tất giao dịch mua.';

  @override
  String get subscriptionPurchaseCancelled =>
      'Đã hủy giao dịch mua. Bạn có thể thử lại bất cứ lúc nào.';

  @override
  String get settingsPreferenceSaving => 'Đang lưu tùy chọn…';

  @override
  String get settingsPreferenceLoadFailed => 'Không thể tải tùy chọn đã lưu.';

  @override
  String get settingsPreferenceSaveFailed => 'Không thể lưu tùy chọn.';

  @override
  String get settingsPreferenceRetry => 'Thử lại';

  @override
  String get subscriptionRestore => 'Khôi phục giao dịch mua';

  @override
  String get subscriptionRestoreSuccess =>
      'Đã khôi phục giao dịch mua của bạn.';

  @override
  String get subscriptionRestoreNoPurchases =>
      'Không tìm thấy giao dịch mua đang hoạt động.';

  @override
  String get subscriptionRestoreFailed =>
      'Không thể khôi phục giao dịch mua của bạn.';

  @override
  String get subscriptionTerms => 'Điều khoản sử dụng';

  @override
  String get subscriptionPrivacy => 'Chính sách bảo mật';

  @override
  String get subscriptionManage => 'Quản lý gói đăng ký';

  @override
  String get subscriptionManageFailed =>
      'Không thể mở trang quản lý gói đăng ký.';

  @override
  String get subscriptionActiveRecurring =>
      'Gói đăng ký định kỳ của bạn đang hoạt động.';

  @override
  String get subscriptionActiveLifetime =>
      'Gói trọn đời của bạn đang hoạt động.';

  @override
  String get subscriptionActivePro =>
      'Quyền truy cập Pro của bạn đang hoạt động.';

  @override
  String subscriptionRecurringDisclosure(String price, String period) {
    return '$price mỗi $period. Tự động gia hạn cho đến khi hủy trong tài khoản cửa hàng; quyền truy cập tiếp tục đến hết kỳ đã thanh toán.';
  }

  @override
  String subscriptionPrepaidDisclosure(String price, String period) {
    return '$price cho $period. Gói trả trước này không tự động gia hạn.';
  }

  @override
  String subscriptionLifetimeDisclosure(String price) {
    return 'Thanh toán một lần $price. Không tự động gia hạn; tuân theo quy tắc khôi phục của cửa hàng.';
  }

  @override
  String subscriptionStoreDisclosure(String price) {
    return 'Cửa hàng sẽ xác nhận điều khoản thanh toán $price trước khi mua.';
  }

  @override
  String subscriptionPeriodDays(int count) {
    return '$count ngày';
  }

  @override
  String subscriptionPeriodWeeks(int count) {
    return '$count tuần';
  }

  @override
  String subscriptionPeriodMonths(int count) {
    return '$count tháng';
  }

  @override
  String subscriptionPeriodYears(int count) {
    return '$count năm';
  }

  @override
  String get subscriptionDurationLifetime => 'Trọn đời';

  @override
  String get subscriptionDurationUnknown => 'Gói đăng ký';

  @override
  String get subscriptionRewardedWatch => 'Xem quảng cáo: mở Pro cho 1 video';

  @override
  String get subscriptionRewardedWatching => 'Đang mở quảng cáo…';

  @override
  String get subscriptionRewardedSuccess =>
      'Đã sẵn sàng 1 lượt Pro cho video tiếp theo.';

  @override
  String get subscriptionRewardedUnavailable =>
      'Hiện không có quảng cáo thưởng.';

  @override
  String get subscriptionRewardedDismissed =>
      'Xem hết quảng cáo để mở Pro cho 1 video.';

  @override
  String get subscriptionRewardedFailed =>
      'Không thể hiển thị quảng cáo thưởng.';

  @override
  String get subscriptionRewardedPassReady => 'Sẵn sàng 1 lượt Pro cho video';

  @override
  String get subscriptionRewardedScope =>
      'Vé quảng cáo chỉ áp dụng chất lượng và tốc độ Pro cho một lượt tải. Quảng cáo và tải hàng loạt vẫn bị khóa.';

  @override
  String get onboardingStart => 'Bắt đầu';

  @override
  String get onboardingTermsConnector => ' và ';

  @override
  String get clipboardUnknownLink => 'liên kết';

  @override
  String clipboardLinkDetected(String domain) {
    return 'Đã phát hiện liên kết trong bộ nhớ tạm: $domain';
  }

  @override
  String get actionOpen => 'Mở';

  @override
  String downloadCompletedSingle(String title) {
    return 'Đã tải xong: $title';
  }

  @override
  String downloadCompletedMultiple(String title, int count) {
    return 'Đã tải xong: $title\nvà $count video khác';
  }

  @override
  String get actionPlay => 'Phát';

  @override
  String get actionShare => 'Chia sẻ';

  @override
  String get shareSheetTitle => 'Chia sẻ tệp';

  @override
  String get shareGenericAction => 'Chia sẻ';

  @override
  String get shareWhatsAppAction => 'WhatsApp';

  @override
  String get shareTelegramAction => 'Telegram';

  @override
  String get shareCopyLinkAction => 'Sao chép liên kết';

  @override
  String get shareCopied => 'Đã sao chép đường dẫn tệp.';

  @override
  String get shareCompleted => 'Đã chia sẻ thành công.';

  @override
  String get shareFailed => 'Chia sẻ thất bại. Hãy thử lại.';

  @override
  String get actionSecure => 'Bảo mật';

  @override
  String get vaultMoveTitle => 'Di chuyển vào Thư mục bảo mật';

  @override
  String get vaultMoveDescription =>
      'Di chuyển vào Thư mục bảo mật sẽ mã hóa tệp này và xóa bản công khai khỏi Tệp.';

  @override
  String get vaultMoveCollisionWarning =>
      'Đã có một tệp cùng tên trong Thư mục bảo mật. Tệp được bảo vệ hiện có sẽ không bị ghi đè.';

  @override
  String get actionMove => 'Di chuyển';

  @override
  String get vaultPinSetupRequired =>
      'Vui lòng thiết lập mã PIN cho Thư mục bảo mật trong Cài đặt trước.';

  @override
  String get vaultProRequired => 'Tính năng bảo mật Vault yêu cầu VIP/Pro.';

  @override
  String get vaultMoveAuthenticationTitle =>
      'Xác thực để di chuyển vào Thư mục bảo mật';

  @override
  String get vaultMoveSuccess => 'Đã di chuyển tệp vào Thư mục bảo mật.';

  @override
  String filesVaultMoveProgress(String filename) {
    return 'Đang mã hóa và di chuyển $filename vào Thư mục bảo mật';
  }

  @override
  String get guideNext => 'Tiếp theo';

  @override
  String get guideDone => 'Hoàn thành';

  @override
  String get guideBrowseAction => 'Duyệt tìm video';

  @override
  String get guideBrowseTitle => 'Duyệt web và tải xuống';

  @override
  String get guideBrowseSubtitle =>
      'Phát hiện nội dung trên trang rồi chọn tệp cần lưu';

  @override
  String get guideBrowseStep1Title => 'Mở trang có video';

  @override
  String get guideBrowseStep1Description =>
      'Dùng trình duyệt tích hợp để mở trang chứa video mà bạn được phép tải xuống.';

  @override
  String get guideBrowseStep2Title => 'Để VidKit phát hiện nội dung';

  @override
  String get guideBrowseStep2Description =>
      'Phát video nếu cần. Khi phát hiện nội dung, mở nút nội dung đã phát hiện.';

  @override
  String get guideBrowseStep3Title => 'Chọn và tải xuống';

  @override
  String get guideBrowseStep3Description =>
      'Kiểm tra định dạng và chất lượng có sẵn, sau đó chọn Tải xuống.';

  @override
  String get guidePasteTitle => 'Dán liên kết đã chia sẻ';

  @override
  String get guidePasteSubtitle =>
      'Xem trước và tải video từ liên kết đã chia sẻ';

  @override
  String get guidePasteStep1Title => 'Sao chép liên kết trang';

  @override
  String get guidePasteStep1Description =>
      'Dùng Chia sẻ hoặc Sao chép liên kết trong ứng dụng nguồn. Chỉ tải nội dung bạn được phép lưu.';

  @override
  String get guidePasteStep2Title => 'Xem trước rồi tải';

  @override
  String get guidePasteStep2Description =>
      'Dán liên kết, chờ trang xem trước và phát video nếu cần. Nút Tải xuống chỉ hiện sau khi VidKit tìm thấy media thật.';

  @override
  String get guideVaultTitle => 'Sử dụng Thư mục bảo mật';

  @override
  String get guideVaultSubtitle => 'Bảo vệ tệp riêng tư bằng mã PIN và mã hóa';

  @override
  String get guideVaultStep1Title => 'Thiết lập mã PIN';

  @override
  String get guideVaultStep1Description =>
      'Mở Thư mục bảo mật và tạo mã PIN 4 chữ số trước khi chuyển tệp riêng tư.';

  @override
  String get guideVaultStep2Title => 'Chuyển tệp vào Thư mục bảo mật';

  @override
  String get guideVaultStep2Description =>
      'Trong Tệp, chọn Chuyển vào Thư mục bảo mật. VidKit sẽ mã hóa tệp và xóa bản công khai.';

  @override
  String get guideVaultStep3Title => 'Truy cập tệp được bảo vệ';

  @override
  String get guideVaultStep3Description =>
      'Mở khóa bằng mã PIN để xem hoặc phát các tệp đã mã hóa trong VidKit.';

  @override
  String get guideAudioTitle => 'Âm thanh và danh sách phát';

  @override
  String get guideAudioSubtitle =>
      'Trích xuất âm thanh, phát nền và sắp xếp danh sách phát';

  @override
  String get guideAudioStep1Title => 'Trích xuất âm thanh từ video';

  @override
  String get guideAudioStep1Description =>
      'Trong Tệp, mở hành động của video đã tải và chọn Trích xuất âm thanh (M4A).';

  @override
  String get guideAudioStep2Title => 'Phát âm thanh trong nền';

  @override
  String get guideAudioStep2Description =>
      'Tiếp tục nghe khi tắt màn hình hoặc chuyển sang ứng dụng khác.';

  @override
  String get guideAudioStep3Title => 'Sắp xếp danh sách phát';

  @override
  String get guideAudioStep3Description =>
      'Mở Danh sách phát từ Tệp, tạo danh sách rồi thêm tệp âm thanh hoặc video đã lưu.';

  @override
  String get guideAudioBackgroundPlaybackLabel => 'Phát trong nền';

  @override
  String get browserGuideQueueTitle => 'Hàng đợi tải xuống';

  @override
  String get browserGuideQueueDescription =>
      'VidKit tải tối đa 3 tệp cùng lúc. Các tệp tiếp theo sẽ chờ và tự bắt đầu khi có lượt.';

  @override
  String get browserUserGuideSubtitle =>
      'Tìm hiểu các chức năng chính về trình duyệt, quyền riêng tư và tải xuống';

  @override
  String get browserGuideAdBlockGlobalTitle => 'Bật hoặc tắt bảo vệ';

  @override
  String get browserGuideAdBlockGlobalDescription =>
      'Vào Cài đặt > Trình duyệt > Chặn quảng cáo để kiểm soát việc chặn quảng cáo và trình theo dõi trên toàn trình duyệt.';

  @override
  String get browserGuideAdBlockStatusTitle => 'Kiểm tra bảo vệ trên một trang';

  @override
  String get browserGuideAdBlockStatusDescription =>
      'Biểu tượng khiên trên thanh địa chỉ cho biết bảo vệ đang hoạt động. Con số bên cạnh cho biết số yêu cầu đã bị chặn trên trang đó.';

  @override
  String get browserGuideVaultStorageTitle =>
      'Chuyển tệp riêng tư vào Kho bảo mật';

  @override
  String get browserGuideVaultStorageDescription =>
      'Trong Tệp, mở thao tác của tệp rồi chọn Chuyển vào Kho bảo mật. VidKit sẽ mã hóa tệp và xóa bản công khai.';

  @override
  String get browserGuideVaultDecoyTitle => 'Thiết lập PIN mồi';

  @override
  String get pasteScreenTitle => 'Dán liên kết';

  @override
  String get pasteScreenPrompt =>
      'Dán liên kết trang video TikTok, Facebook hoặc nguồn được hỗ trợ';

  @override
  String get pasteUrlHint => 'https://example.com/video';

  @override
  String get pasteResolveAction => 'Xem trước và tìm video';

  @override
  String get pasteResolving => 'Đang mở trang xem trước…';

  @override
  String get pastePreviewReady => 'Trang xem trước đã sẵn sàng';

  @override
  String get pastePlayToDetect =>
      'Hãy phát video xem trước để tìm media. Nếu nút Tải xuống vẫn không hiện, trang này chưa được hỗ trợ.';

  @override
  String pasteMediaDetected(int count, String source) {
    return 'Đã phát hiện $count video từ $source';
  }

  @override
  String get pasteDownloadAction => 'Tải xuống';

  @override
  String get pastePreviewAction => 'Xem trước';

  @override
  String get pasteRetryAction => 'Thử lại';

  @override
  String get pasteChangeLinkAction => 'Đổi liên kết';

  @override
  String get pasteInvalidLink => 'Hãy nhập liên kết HTTPS công khai hợp lệ.';

  @override
  String get pasteOpenError =>
      'Không thể mở liên kết này. Hãy kiểm tra mạng rồi thử lại.';

  @override
  String get pastePrivateAddressBlocked =>
      'Không thể mở đích đến thuộc mạng riêng.';

  @override
  String get pasteNetworkUnavailable =>
      'Không thể kết nối đến đích đến. Hãy kiểm tra mạng rồi thử lại.';

  @override
  String get pasteClipboardAction => 'Dán từ bộ nhớ tạm';

  @override
  String get pasteLocalVideoAction => 'Chọn video trên thiết bị';

  @override
  String get pasteCancelAction => 'Hủy';

  @override
  String get pasteNoMediaAction => 'Không tìm thấy video?';

  @override
  String get pasteNoMediaTitle => 'Không tìm thấy video có thể tải';

  @override
  String get pasteNoMediaDescription =>
      'Hãy phát video trong trang xem trước trước. Nếu đã phát, hãy thử lại hoặc dùng một liên kết video công khai khác.';

  @override
  String get pasteDownloadStarted => 'Đã bắt đầu tải xuống';

  @override
  String get pasteDownloadStartedDescription =>
      'Video đã được thêm vào Tải xuống và sẽ tiếp tục tải trong nền.';

  @override
  String get filesLibraryTitle => 'Thư viện';

  @override
  String get filesVaultShortcut => 'Bảo mật';

  @override
  String get filesOpenVault => 'Mở thư mục bảo mật';

  @override
  String get filesFilterTooltip => 'Lọc tệp';

  @override
  String get filesMoreOptions => 'Tùy chọn khác';

  @override
  String get filesFilterAll => 'Tất cả';

  @override
  String get filesFilterVideo => 'Video';

  @override
  String get filesFilterAudio => 'Âm thanh (MP3)';

  @override
  String get filesPlaylists => 'Danh sách phát';

  @override
  String get playlistCreateTitle => 'Tạo danh sách phát';

  @override
  String get playlistNameLabel => 'Tên danh sách phát';

  @override
  String get playlistEmptyTitle => 'Chưa có danh sách phát';

  @override
  String get playlistEmptyDescription =>
      'Tạo danh sách để sắp xếp âm thanh và video đã lưu.';

  @override
  String playlistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mục',
      one: '1 mục',
      zero: 'Chưa có mục nào',
    );
    return '$_temp0';
  }

  @override
  String playlistOptionsTooltip(String name) {
    return 'Tùy chọn cho $name';
  }

  @override
  String get playlistPlayTooltip => 'Phát danh sách';

  @override
  String get playlistDetailEmptyTitle => 'Danh sách phát này đang trống';

  @override
  String get playlistDetailEmptyDescription =>
      'Thêm tệp từ Thư viện để bắt đầu nghe.';

  @override
  String playlistRemoveTooltip(String name) {
    return 'Xóa $name khỏi danh sách phát';
  }

  @override
  String get playlistUnavailableTitle => 'Không tìm thấy danh sách phát';

  @override
  String playlistMissingFileLabel(String name) {
    return '$name không còn trên thiết bị';
  }

  @override
  String get playlistNoPlayableTitle => 'Không có tệp để phát';

  @override
  String get playlistNoPlayableDescription =>
      'Hãy xóa các tệp không còn trên thiết bị trước khi phát danh sách này.';

  @override
  String get filesActionAddToPlaylist => 'Thêm vào danh sách phát';

  @override
  String get playlistSelectTitle => 'Thêm vào danh sách phát';

  @override
  String get playlistAddFilesAction => 'Thêm tệp';

  @override
  String playlistAddedSuccess(String name) {
    return 'Đã thêm vào $name';
  }

  @override
  String get playlistLoading => 'Đang tải danh sách phát';

  @override
  String get playlistLoadError => 'Không thể tải danh sách phát';

  @override
  String get playlistLoadErrorDescription =>
      'Không thể tải danh sách phát của bạn. Hãy thử lại.';

  @override
  String get playlistRetry => 'Thử lại';

  @override
  String get playlistNameRequired => 'Bạn cần nhập tên danh sách phát.';

  @override
  String get playlistOperationFailed => 'Không thể lưu thay đổi. Hãy thử lại.';

  @override
  String get playlistRenameTitle => 'Đổi tên danh sách phát';

  @override
  String get playlistDeleteTitle => 'Xóa danh sách phát?';

  @override
  String get playlistDeleteDescription =>
      'Các tệp media vẫn được giữ trên thiết bị.';

  @override
  String get playlistDeleteAction => 'Xóa danh sách phát';

  @override
  String get playlistRemoveTitle => 'Xóa tệp khỏi danh sách phát?';

  @override
  String get playlistRemoveDescription =>
      'Tệp media vẫn được giữ trên thiết bị.';

  @override
  String get playlistRemoveAction => 'Xóa';

  @override
  String get filesDeviceMedia => 'Nội dung trên thiết bị';

  @override
  String get deviceMediaLoading => 'Đang tải video';

  @override
  String get deviceMediaPermissionDenied => 'Không thể truy cập video';

  @override
  String get deviceMediaError => 'Không thể tải video trên thiết bị này.';

  @override
  String get deviceMediaOpenSettings => 'Mở Cài đặt';

  @override
  String get deviceMediaLoadMore => 'Tải thêm video';

  @override
  String get deviceMediaLoadingMore => 'Đang tải thêm video';

  @override
  String get deviceMediaAllLoaded => 'Đã tải tất cả video hiện có';

  @override
  String get deviceMediaEmpty => 'Không tìm thấy video nào trên thiết bị này';

  @override
  String get filesSettings => 'Cài đặt';

  @override
  String get filesEmpty => 'Chưa có tệp nào được tải xuống';

  @override
  String get filesLoadError => 'Không thể tải danh sách tệp đã tải xuống.';

  @override
  String get filesFilterAudioName => 'Âm thanh';

  @override
  String get filesFilterVideoName => 'Video';

  @override
  String filesFilteredEmpty(String type) {
    return 'Không có tệp $type nào khớp với bộ lọc này.';
  }

  @override
  String get filesShowAll => 'Hiển thị tất cả tệp';

  @override
  String get filesRefresh => 'Làm mới tệp';

  @override
  String get filesLoading => 'Đang tải danh sách tệp';

  @override
  String filesFileOptions(String filename) {
    return 'Tùy chọn cho $filename';
  }

  @override
  String filesActionSheetLabel(String filename) {
    return 'Hành động cho tệp $filename';
  }

  @override
  String get filesActionPlayVideo => 'Phát video';

  @override
  String get filesActionPlayAudio => 'Phát âm thanh';

  @override
  String get filesActionExtractAudio => 'Trích xuất âm thanh (M4A)';

  @override
  String filesAudioExtracting(String filename) {
    return 'Đang trích xuất âm thanh từ $filename…';
  }

  @override
  String filesAudioSaved(String filename) {
    return 'Đã lưu âm thanh dưới tên $filename.';
  }

  @override
  String get filesAudioFailed => 'Không thể trích xuất âm thanh. Hãy thử lại.';

  @override
  String get filesVaultSetupTitle => 'Thiết lập PIN thư mục bảo mật';

  @override
  String get filesVaultAccessTitle => 'Nhập PIN thư mục bảo mật';

  @override
  String get filesVaultSetupDescription =>
      'Tạo mã PIN gồm 4 chữ số để bảo vệ video riêng tư.';

  @override
  String get filesVaultAccessDescription =>
      'Nhập mã PIN để mở thư mục bảo mật.';

  @override
  String get filesVaultPrimaryPinHint => 'PIN chính';

  @override
  String get filesVaultAccessPinHint => 'PIN';

  @override
  String get filesVaultDecoyDescription =>
      'Không bắt buộc: PIN mồi sẽ mở một thư mục trống nếu ai đó ép bạn mở khóa.';

  @override
  String get filesVaultDecoyPinHint => 'PIN mồi (mở thư mục trống)';

  @override
  String get filesVaultCreatePin => 'Tạo PIN';

  @override
  String get filesVaultSetupFailed =>
      'Thiết lập Vault thất bại. Yêu cầu của bạn vẫn có thể thử lại.';

  @override
  String get filesVaultSetupSavedRetry =>
      'PIN đã được lưu nhưng chưa thể mở Vault. Hãy dùng PIN đó để mở khóa và tiếp tục.';

  @override
  String get filesVaultSecurityUnavailable =>
      'Bảo mật Vault tạm thời không khả dụng. Hãy thử lại.';

  @override
  String get filesVaultBiometricFallback =>
      'Sinh trắc học không khả dụng. Hãy nhập PIN để tiếp tục.';

  @override
  String get filesVaultBiometricCancelled =>
      'Đã hủy mở khóa bằng sinh trắc học. Hãy nhập PIN để tiếp tục.';

  @override
  String get vaultIndexLoadFailed =>
      'Không thể tải danh sách tệp Vault. Các tệp bảo vệ của bạn vẫn an toàn.';

  @override
  String get filesVaultOpenAction => 'Mở thư mục';

  @override
  String get filesVaultPinLengthError => 'Nhập đúng 4 chữ số.';

  @override
  String get filesVaultDecoyPinLengthError =>
      'Nhập 4 chữ số hoặc để trống PIN mồi.';

  @override
  String get filesVaultDecoyPinMatchError => 'PIN mồi phải khác PIN chính.';

  @override
  String get filesVaultPinCreated => 'Đã tạo PIN thư mục bảo mật.';

  @override
  String filesVaultLocked(int seconds) {
    return 'Thư mục bảo mật đang bị khóa. Hãy thử lại sau $seconds giây.';
  }

  @override
  String filesVaultWrongPin(int attempts) {
    return 'PIN không đúng. Bạn còn $attempts lần thử.';
  }

  @override
  String get filesVaultWipeTitle => 'Thư mục bảo mật đã bị khóa';

  @override
  String get filesVaultWipeAttemptsExceeded => 'Đã nhập sai PIN quá nhiều lần.';

  @override
  String get filesVaultWipeDescription =>
      'Bạn có thể đợi hết thời gian khóa, hoặc xóa vĩnh viễn mọi tệp và PIN trong thư mục bảo mật để đặt lại. Thao tác này không thể hoàn tác.';

  @override
  String get filesVaultWipeAction => 'Xóa dữ liệu thư mục';

  @override
  String get filesVaultWipeAuthTitle =>
      'Xác thực để xóa dữ liệu thư mục bảo mật';

  @override
  String get filesVaultWipeSuccess =>
      'Đã xóa dữ liệu và đặt lại thư mục bảo mật.';

  @override
  String get filesVaultWipeFailed =>
      'Không thể hoàn tất việc đặt lại thư mục bảo mật. Hãy kiểm tra tệp trước khi thử lại.';

  @override
  String get filesActionMoveToVault => 'Di chuyển vào thư mục bảo mật';

  @override
  String get filesActionRename => 'Đổi tên tệp';

  @override
  String get filesActionShare => 'Chia sẻ tệp';

  @override
  String get filesActionDelete => 'Xóa tệp';

  @override
  String get filesRenameTitle => 'Đổi tên tệp';

  @override
  String get filesRenameHint => 'Tên tệp mới';

  @override
  String get filesRenameAction => 'Đổi tên';

  @override
  String filesDeleteTitle(String filename) {
    return 'Xóa $filename?';
  }

  @override
  String filesDeleteConfirmation(String filename) {
    return 'Thao tác này sẽ xóa vĩnh viễn $filename khỏi thiết bị.';
  }

  @override
  String get settingsClearCookiesTitle => 'Xóa cookie';

  @override
  String get settingsClearCookiesSubtitle =>
      'Bạn có thể cần đăng nhập lại vào các trang web';

  @override
  String get clearCookiesDialogTitle => 'Xóa toàn bộ cookie trình duyệt?';

  @override
  String get clearCookiesDialogDescription =>
      'Thao tác này đăng xuất bạn khỏi các trang web trong VidKit. Lịch sử, dấu trang và tệp đã tải vẫn được giữ nguyên.';

  @override
  String get clearCookiesConfirm => 'Xóa cookie';

  @override
  String get clearCookiesInProgress => 'Đang xóa cookie trình duyệt';

  @override
  String get clearCookiesFailed => 'Không thể xóa cookie. Vui lòng thử lại.';

  @override
  String get clearCookiesSuccess => 'Đã xóa cookie trình duyệt.';

  @override
  String get settingsDownloadsStorageSection => 'Tải xuống & bộ nhớ';

  @override
  String get settingsDownloadNotificationsTitle => 'Thông báo tải xuống';

  @override
  String get settingsDownloadNotificationsSubtitle =>
      'Hiển thị tiến trình tải và cảnh báo hoàn tất hoặc thất bại';

  @override
  String get settingsBackgroundDownloadsTitle => 'Độ tin cậy khi tải nền';

  @override
  String get settingsBackgroundDownloadsSubtitle =>
      'Xem lại cài đặt pin Android cho các lượt tải dài';

  @override
  String get batteryOptimizationDialogTitle => 'Giảm gián đoạn tải xuống?';

  @override
  String get batteryOptimizationDialogDescription =>
      'Android có thể tạm dừng lượt tải dài để tiết kiệm pin. Bạn có thể tùy chọn xem lại VidKit trong cài đặt pin hệ thống. Cho phép hoạt động nền không hạn chế có thể dùng nhiều pin hơn.';

  @override
  String get batteryOptimizationNotNow => 'Để sau';

  @override
  String get batteryOptimizationOpenSettings => 'Mở cài đặt';

  @override
  String get batteryOptimizationAlreadyEnabled =>
      'VidKit đã được phép hoạt động không bị tối ưu pin.';

  @override
  String get batteryOptimizationSettingsOpened =>
      'Đã mở cài đặt pin. Hãy chọn VidKit nếu bạn muốn cho phép hoạt động nền.';

  @override
  String get batteryOptimizationUnsupported =>
      'Cài đặt tối ưu pin chỉ khả dụng trên Android.';

  @override
  String get batteryOptimizationOpenFailed =>
      'Không thể mở cài đặt pin. Vui lòng thử lại.';

  @override
  String get settingsRetryFailedTitle => 'Tải lại các tác vụ lỗi';

  @override
  String get settingsRetryFailedSubtitle =>
      'Đưa các lượt tải lỗi trở lại hàng chờ';

  @override
  String get settingsRetryFailedInProgress => 'Đang tải lại các tác vụ lỗi';

  @override
  String get settingsRetryFailedNone => 'Không có lượt tải lỗi nào để thử lại.';

  @override
  String settingsRetryFailedSuccess(int count) {
    return 'Số lượt tải lỗi đã đưa lại vào hàng chờ: $count.';
  }

  @override
  String settingsRetryFailedPartial(int retried, int failed) {
    return 'Đã đưa lại: $retried. Không thể thử lại: $failed.';
  }

  @override
  String get settingsRetryFailedError =>
      'Không thể đưa các lượt tải lỗi trở lại hàng chờ. Vui lòng thử lại.';

  @override
  String get settingsClearCompletedTitle =>
      'Xóa bản ghi tải xuống đã hoàn thành';

  @override
  String get settingsClearCompletedSubtitle =>
      'Các tệp đã tải vẫn được giữ trên thiết bị';

  @override
  String get settingsClearCompletedDialogTitle =>
      'Xóa các bản ghi đã hoàn thành?';

  @override
  String get settingsClearCompletedDialogDescription =>
      'Thao tác này chỉ xóa bản ghi tải xuống đã hoàn thành khỏi danh sách. Các tệp đã tải vẫn được giữ trên thiết bị.';

  @override
  String get settingsClearCompletedConfirm => 'Xóa bản ghi';

  @override
  String get settingsClearCompletedInProgress =>
      'Đang xóa các bản ghi tải xuống đã hoàn thành';

  @override
  String get settingsClearCompletedNone =>
      'Không có bản ghi tải xuống đã hoàn thành để xóa.';

  @override
  String settingsClearCompletedSuccess(int count) {
    return 'Số bản ghi tải xuống đã xóa: $count.';
  }

  @override
  String settingsClearCompletedPartial(int cleared, int failed) {
    return 'Đã xóa: $cleared. Không thể xóa: $failed.';
  }

  @override
  String get settingsClearCompletedError =>
      'Không thể xóa các bản ghi tải xuống đã hoàn thành. Vui lòng thử lại.';

  @override
  String get settingsPrivacySecuritySection => 'Quyền riêng tư & bảo mật';

  @override
  String get settingsDiagnosticsSubtitle =>
      'Không bắt buộc. Chia sẻ thông tin ứng dụng và thiết bị, sự kiện sử dụng và chi tiết sự cố với Google Firebase.';

  @override
  String get settingsDiagnosticsUpdating =>
      'Đang cập nhật lựa chọn chia sẻ dữ liệu chẩn đoán';

  @override
  String get settingsDiagnosticsUpdateFailed =>
      'Không thể cập nhật lựa chọn chia sẻ dữ liệu chẩn đoán. Vui lòng thử lại.';

  @override
  String get notificationPermissionTitle => 'Theo dõi tiến trình tải xuống';

  @override
  String get notificationPermissionDescription =>
      'VidKit có thể hiển thị tiến trình và báo khi tệp hoàn tất hoặc gặp lỗi. Bạn có thể thay đổi lựa chọn này sau trong Cài đặt.';

  @override
  String get notificationPermissionNotNow => 'Để sau';

  @override
  String get notificationPermissionContinue => 'Tiếp tục';

  @override
  String get notificationPermissionDenied =>
      'Thông báo tải xuống vẫn đang tắt. Bạn có thể bật lại sau trong cài đặt hệ thống.';

  @override
  String get vaultLockedTitle => 'Thư mục bảo mật đã khóa';

  @override
  String get vaultLockedDescription =>
      'Xác thực lại để tiếp tục hoặc rời Thư mục bảo mật.';

  @override
  String get vaultCurrentPinLabel => 'Mã PIN hiện tại';

  @override
  String get vaultUnlockAction => 'Mở khóa';

  @override
  String get vaultUseBiometricsAction => 'Dùng sinh trắc học';

  @override
  String get vaultRestoring => 'Đang khôi phục…';

  @override
  String vaultFileOptions(String filename) {
    return 'Tùy chọn cho $filename';
  }

  @override
  String get vaultPlaySecureAction => 'Phát bảo mật';

  @override
  String get vaultRestoreAction => 'Khôi phục về Thư viện';

  @override
  String vaultRestoreCollisionMessage(String filename) {
    return 'Đã có tệp \"$filename\". Khôi phục thành một bản sao riêng?';
  }

  @override
  String vaultFilesProtected(int count) {
    return 'Đã mã hóa · $count tệp được bảo vệ';
  }

  @override
  String get vaultSettingsTooltip => 'Cài đặt Vault';

  @override
  String get vaultSettingsAuthenticationTitle => 'Xác thực để mở cài đặt Vault';

  @override
  String get vaultAuthenticationTitle => 'Xác thực quyền truy cập Vault';

  @override
  String get vaultAuthenticateAction => 'Xác thực';

  @override
  String get vaultSettingsTitle => 'Cài đặt bảo mật';

  @override
  String get vaultSettingsLockedTitle => 'Cài đặt Vault đã khóa';

  @override
  String get vaultLeaveSettingsAction => 'Rời cài đặt Vault';

  @override
  String get vaultPinManagementSection => 'Quản lý mã PIN';

  @override
  String get vaultChangePrimaryPinTitle => 'Đổi mã PIN chính';

  @override
  String get vaultChangePrimaryPinSubtitle =>
      'Dùng để mở khóa các tệp riêng tư';

  @override
  String get vaultSetDecoyPinTitle => 'Thiết lập PIN ngụy trang';

  @override
  String get vaultSetDecoyPinSubtitle =>
      'Mở thư mục rỗng khi bạn bị ép mở khóa';

  @override
  String get vaultBiometricsSection => 'Sinh trắc học';

  @override
  String get vaultBiometricUnlockTitle => 'Mở khóa bằng vân tay hoặc khuôn mặt';

  @override
  String get vaultAuthenticatePinChangeTitle => 'Xác thực thay đổi mã PIN';

  @override
  String get vaultNewPrimaryPinHint => 'PIN mới (4 số)';

  @override
  String get vaultNewDecoyPinHint => 'PIN ngụy trang (4 số)';

  @override
  String get vaultPrimaryPinDescription =>
      'Mã PIN này mở Thư mục bảo mật chứa các tệp riêng tư của bạn.';

  @override
  String get vaultDecoyPinDescription =>
      'PIN ngụy trang mở một thư mục rỗng nếu ai đó ép bạn mở khóa. Mã này phải khác PIN chính.';

  @override
  String get vaultPinUpdated => 'Đã cập nhật mã PIN.';

  @override
  String get vaultCredentialUpdateFailed =>
      'Không thể lưu mã PIN. Mã PIN cũ vẫn đang hoạt động. Hãy thử lại.';

  @override
  String get vaultBiometricSupportUnavailable =>
      'Thiết bị này không hỗ trợ mở khóa bằng sinh trắc học.';

  @override
  String get vaultBiometricChecking =>
      'Đang kiểm tra khả năng dùng sinh trắc học…';

  @override
  String get vaultBiometricEnableCancelled =>
      'Đã hủy thiết lập sinh trắc học. Tùy chọn vẫn tắt.';

  @override
  String get vaultBiometricEnableFailed =>
      'Không thể cập nhật mở khóa sinh trắc học. Hãy thử lại.';

  @override
  String get vaultPrimaryDecoyMatchError =>
      'Mã PIN chính phải khác mã PIN ngụy trang.';

  @override
  String get fakeVaultTitle => 'Video của tôi';

  @override
  String get fakeVaultFlutterIntro => 'Học Flutter cơ bản';

  @override
  String get fakeVaultCookingBasics => 'Nấu ăn cơ bản';

  @override
  String get fakeVaultMorningExercise => 'Bài tập thể dục sáng';

  @override
  String get playerBack => 'Quay lại';

  @override
  String get playerPictureInPicture => 'Hình trong hình';

  @override
  String get playerMoreOptions => 'Tùy chọn phát khác';

  @override
  String get playerPrevious => 'Video trước';

  @override
  String get playerNext => 'Video tiếp theo';

  @override
  String get playerPlaybackPosition => 'Vị trí phát';

  @override
  String get playerPlaybackSpeed => 'Tốc độ phát';

  @override
  String get playerLoading => 'Đang tải video…';

  @override
  String get playerErrorTitle => 'Không thể phát video này';

  @override
  String get playerErrorDescription =>
      'Hãy kiểm tra tệp hoặc kết nối rồi thử lại.';

  @override
  String get playerRetry => 'Thử lại';

  @override
  String playerTrackPosition(int current, int total, String name) {
    return '$current/$total: $name';
  }

  @override
  String get playerMissingMediaTitle => 'Tệp không còn khả dụng';

  @override
  String get playerMissingMediaDescription =>
      'Tệp này không còn khả dụng. Hãy quay lại danh sách để xóa hoặc chọn tệp khác.';

  @override
  String get playerReturnToPlaylist => 'Quay lại danh sách';

  @override
  String get playerPictureInPictureFailed =>
      'Tính năng hình trong hình hiện không khả dụng.';

  @override
  String playerBrightness(int value) {
    return 'Độ sáng: $value%';
  }

  @override
  String playerVolume(int value) {
    return 'Âm lượng: $value%';
  }

  @override
  String get batchMediaSheetLabel => 'Chọn nhiều phương tiện để tải xuống';

  @override
  String batchMediaFound(int count) {
    return 'Đã tìm thấy $count mục phương tiện';
  }

  @override
  String get batchSelectAll => 'Chọn tất cả';

  @override
  String get batchDeselectAll => 'Bỏ chọn tất cả';

  @override
  String get batchEmptyState => 'Không tìm thấy phương tiện nào trên trang này';

  @override
  String batchDownloadSelected(int count) {
    return 'Tải xuống ($count)';
  }

  @override
  String get batchScanError => 'Không thể quét trang này.';

  @override
  String get batchScanRetry => 'Thử lại';

  @override
  String get batchScanClose => 'Đóng';

  @override
  String get batchScanStale =>
      'Trang đã thay đổi trong khi quét. Hãy quét lại.';

  @override
  String get batchRescan => 'Quét lại';

  @override
  String batchQueueQueued(int count) {
    return 'Đã xếp hàng $count mục.';
  }

  @override
  String batchQueueSummary(int accepted, int failed) {
    return 'Đã xếp hàng $accepted; $failed mục lỗi.';
  }

  @override
  String get batchQueueRetry => 'Thử lại mục lỗi';

  @override
  String get batchViewProgress => 'Xem tiến trình';

  @override
  String get batchDone => 'Xong';

  @override
  String get filesSearchAction => 'Tìm tệp';

  @override
  String get filesSearchHint => 'Tìm tệp trong thư viện...';

  @override
  String get filesSortTooltip => 'Sắp xếp tệp';

  @override
  String get filesSortNewest => 'Mới nhất';

  @override
  String get filesSortOldest => 'Cũ nhất';

  @override
  String get filesSortName => 'Tên (A–Z)';

  @override
  String get filesSortSize => 'Dung lượng lớn nhất';

  @override
  String get filesSelectAction => 'Chọn nhiều';

  @override
  String get filesSelectAllAction => 'Chọn tất cả';

  @override
  String filesSelectedCount(int count) {
    return 'Đã chọn $count';
  }

  @override
  String filesBulkDeleteTitle(int count) {
    return 'Xóa $count tệp?';
  }

  @override
  String filesBulkDeleteConfirmation(int count) {
    return 'Hành động này sẽ xóa vĩnh viễn $count tệp đã chọn khỏi thiết bị.';
  }

  @override
  String filesBulkMoveTitle(int count) {
    return 'Đưa $count tệp vào Két bảo mật?';
  }

  @override
  String filesBulkDeletedCount(int count) {
    return 'Đã xóa $count tệp.';
  }

  @override
  String filesBulkMovedCount(int count) {
    return 'Đã đưa $count tệp vào Két bảo mật.';
  }

  @override
  String get filesActionViewImage => 'Xem ảnh';

  @override
  String get downloadsConverting => 'Đang chuyển đổi sang MP3…';

  @override
  String downloadsConvertingProgress(int progress) {
    return 'Đang chuyển đổi sang MP3 ($progress%)…';
  }

  @override
  String get downloadsPublishing => 'Đang lưu vào thiết bị…';

  @override
  String get downloadsClearCompletedAction => 'Dọn mục đã xong';

  @override
  String downloadsClearedCompletedMessage(int count) {
    return 'Đã dọn $count mục đã tải xong.';
  }

  @override
  String get deviceMediaAllAlbums => 'Tất cả video';

  @override
  String get deviceMediaAlbumLabel => 'Album';

  @override
  String get deviceMediaRefresh => 'Làm mới';

  @override
  String get browserBookmarksSearchHint => 'Tìm dấu trang...';

  @override
  String get browserBookmarksNoMatches =>
      'Không có dấu trang nào khớp tìm kiếm.';

  @override
  String get browserStartPageBookmarkBlocked =>
      'Hãy mở một trang web trước khi lưu dấu trang.';

  @override
  String get settingsRateAppTitle => 'Đánh giá VidKit';

  @override
  String get settingsRateAppSubtitle => 'Gửi đánh giá trên cửa hàng ứng dụng';

  @override
  String get downloadsNotificationDownloadingTitle => 'Đang tải xuống video';

  @override
  String downloadsNotificationProcessing(String title) {
    return '$title (Đang xử lý)';
  }

  @override
  String get downloadsStoragePermissionRequired =>
      'Cần quyền lưu trữ để lưu tệp vào thư mục công khai';

  @override
  String get downloadsNetworkInterrupted => 'Gián đoạn kết nối mạng';

  @override
  String get downloadsInterruptedTapRetry => 'Gián đoạn - Bấm thử lại';

  @override
  String get downloadsNotificationInterruptedTitle => 'Tải xuống bị gián đoạn';

  @override
  String downloadsNotificationInterruptedBody(String title) {
    return 'Tệp \"$title\" chưa hoàn tất. Bấm để thử lại.';
  }

  @override
  String downloadsCompletionError(String error) {
    return 'Không thể hoàn tất tải xuống: $error';
  }

  @override
  String downloadsInterruptedError(String error) {
    return 'Tải xuống bị gián đoạn: $error';
  }

  @override
  String get downloadsFileNotFoundError => 'Không tìm thấy tệp đã tải xuống';

  @override
  String downloadsPersistConversionError(String error) {
    return 'Không thể lưu trạng thái chuyển đổi: $error';
  }

  @override
  String get downloadsConversionFailed =>
      'Không thể chuyển đổi tệp tải xuống sang MP3';

  @override
  String downloadsPersistPublishError(String error) {
    return 'Không thể lưu trạng thái xuất bản: $error';
  }

  @override
  String downloadsVerifyFileError(String error) {
    return 'Không thể kiểm tra tệp đã xuất bản: $error';
  }

  @override
  String downloadsPrepareDestinationError(String error) {
    return 'Không thể chuẩn bị nơi lưu tệp: $error';
  }

  @override
  String downloadsSaveToDeviceError(String error) {
    return 'Không thể lưu tệp vào bộ nhớ thiết bị: $error';
  }

  @override
  String downloadsPersistCompleteError(String error) {
    return 'Không thể lưu trạng thái hoàn tất: $error';
  }

  @override
  String get downloadsNotificationCompletedTitle => 'Hoàn tất tải xuống';

  @override
  String downloadsRecoverConversionError(String error) {
    return 'Không thể khôi phục chuyển đổi: $error';
  }

  @override
  String get downloadsSaveFailedTapRetry => 'Lưu tệp thất bại - Bấm thử lại';

  @override
  String get downloadsNotificationSaveFailedTitle =>
      'Không thể lưu tệp tải xuống';

  @override
  String downloadsDiscardError(String error) {
    return 'Không thể hủy tải xuống: $error';
  }

  @override
  String get guideMockupBrowserTitle => 'Trình duyệt VidKit';

  @override
  String get guideMockupVideoSites => 'Trang web video';

  @override
  String get shieldsPanelTitle => 'Khiên bảo vệ VidKit';

  @override
  String get shieldsGlobalSubtitle => 'Bảo vệ toàn trình duyệt';

  @override
  String get shieldsStatusUp => 'Khiên đang BẬT';

  @override
  String get shieldsStatusDown => 'Khiên đang TẮT';

  @override
  String get shieldsBlockedThisPage => 'Trên trang này';

  @override
  String get shieldsBlockedTotal => 'Tổng đã chặn';

  @override
  String get shieldsProtectionLevelLabel => 'Mức độ chặn';

  @override
  String get shieldsLevelStandard => 'Tiêu chuẩn';

  @override
  String get shieldsLevelStandardDesc =>
      'Chặn quảng cáo, trình theo dõi và popup phổ biến mà không làm vỡ trang.';

  @override
  String get shieldsLevelAggressive => 'Mạnh mẽ';

  @override
  String get shieldsLevelAggressiveDesc =>
      'Chặn thêm trình phân tích bên thứ ba và gỡ khóa cuộn chống chặn quảng cáo.';

  @override
  String get shieldsPopupsTitle => 'Chặn cửa sổ bật lên';

  @override
  String get shieldsPopupsDesc =>
      'Ngăn trang web tự ý mở tab hoặc popup quảng cáo';

  @override
  String get shieldsTrackingParamsTitle => 'Xóa tham số theo dõi';

  @override
  String get shieldsTrackingParamsDesc =>
      'Loại bỏ utm_*, fbclid, gclid khỏi đường dẫn trước khi tải';

  @override
  String get shieldsFingerprintTitle => 'Chống dấu vân tay & GPC';

  @override
  String get shieldsFingerprintDesc =>
      'Gửi tín hiệu Global Privacy Control và làm nhiễu dấu vân tay trình duyệt';

  @override
  String shieldsFilterListsStatus(int domains, int cosmetics) {
    return '$domains tên miền · $cosmetics bộ lọc giao diện';
  }

  @override
  String get shieldsUpdateFiltersAction => 'Cập nhật bộ lọc';

  @override
  String get shieldsUpdateFiltersSuccess => 'Đã cập nhật bộ lọc mới nhất';

  @override
  String get shieldsUpdateFiltersFailed => 'Không thể cập nhật bộ lọc';

  @override
  String get filesFilterImage => 'Hình ảnh';

  @override
  String get filesFilterImageName => 'hình ảnh';

  @override
  String get downloadsOpenLibraryAction => 'Mở thư viện';

  @override
  String get settingsSaveLocationResetTooltip => 'Khôi phục thư mục mặc định';

  @override
  String get settingsSaveLocationResetSuccess =>
      'Đã khôi phục vị trí lưu mặc định';
}
