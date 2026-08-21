// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Video Downloader';

  @override
  String get navBrowser => 'Trang chủ';

  @override
  String get navDownloads => 'Tải xuống';

  @override
  String get navVault => 'Bảo mật';

  @override
  String get navSettings => 'Cài đặt';

  @override
  String get settingsLanguage => 'Ngôn ngữ';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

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
  String get actionDelete => 'Xóa';

  @override
  String get actionCopyLink => 'Sao chép liên kết';

  @override
  String get settingsTheme => 'Giao diện';

  @override
  String get settingsThemeDark => 'Tối';

  @override
  String get settingsThemeLight => 'Sáng';

  @override
  String get settingsThemeSystem => 'Hệ thống';

  @override
  String get vaultPinPrompt => 'Nhập mã PIN';

  @override
  String get vaultSetupPin => 'Tạo mã PIN mới';

  @override
  String get vaultConfirmPin => 'Xác nhận mã PIN';

  @override
  String get vaultWrongPin => 'Mã PIN không đúng';

  @override
  String get browserSearchHint => 'Nhập URL hoặc tìm kiếm...';

  @override
  String get browserAdblockTitle => 'Chặn quảng cáo';

  @override
  String get browserAdblockDesc =>
      'Chặn quảng cáo và theo dõi trên các trang web';

  @override
  String get clipboardTitle => 'Bộ nhớ tạm';

  @override
  String get clipboardSub => 'Tải liên kết vừa sao chép';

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
  String get vaultLocked => 'Đã khóa';

  @override
  String get vaultUnlockPrompt => 'Nhập mã PIN để mở khóa';

  @override
  String get browserHome => 'Trang chủ';

  @override
  String get browserBookmarks => 'Đánh dấu';

  @override
  String get browserHistory => 'Lịch sử';

  @override
  String get vaultDecrypting => 'Đang giải mã an toàn...';

  @override
  String vaultDecryptError(String error) {
    return 'Lỗi phát tệp bảo mật: $error';
  }

  @override
  String get actionDeletePermanently => 'Xóa Vĩnh Viễn';

  @override
  String get vaultDeleteConfirmMsg =>
      'Bạn có chắc chắn muốn xóa vĩnh viễn tệp này khỏi thư mục bảo mật không?';

  @override
  String vaultRestoreError(String error) {
    return 'Lỗi khôi phục: $error';
  }

  @override
  String get vaultEmpty => 'Thư mục bảo mật trống';

  @override
  String get vaultEmptySub => 'Các video được bảo mật sẽ hiển thị ở đây';

  @override
  String get actionRestore => 'Khôi phục';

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
  String get feedbackSuccess =>
      'Cảm ơn phản hồi của bạn! Chúng tôi sẽ xem xét và cải tiến sớm nhất.';

  @override
  String get downloadsProTip =>
      'Mẹo: Nâng cấp Pro để tăng tốc tải video nhanh gấp 8 lần!';

  @override
  String get downloadsEmptyDesc =>
      'Các video bạn tải từ trình duyệt sẽ xuất hiện và được quản lý tại đây.';

  @override
  String get downloadsActive => 'ĐANG TẢI';

  @override
  String get downloadsDoneTitle => 'HOÀN TẤT';

  @override
  String get downloadsWaitingMax => 'Đang chờ... (Tải tối đa 3 video cùng lúc)';

  @override
  String get downloadsStarting => 'Đang bắt đầu...';

  @override
  String get downloadsSpeedPrefix => 'Tốc độ: ';

  @override
  String get legalNoYtTitle => 'Không hỗ trợ tải từ YouTube';

  @override
  String get legalNoYtDesc =>
      'Do điều khoản dịch vụ của Google và chính sách của Play Store, ứng dụng không hỗ trợ tải video từ YouTube.';

  @override
  String get legalGotIt => 'Tôi đã hiểu';

  @override
  String get legalCopyrightTitle => 'Xác nhận Bản quyền';

  @override
  String get legalCopyrightDesc =>
      'Tôi cam kết chỉ tải các nội dung mà tôi có quyền sử dụng hoặc được phép tải xuống.';

  @override
  String get legalDecline => 'Từ chối';

  @override
  String get legalAgree => 'Đồng ý';

  @override
  String get diagnosticsConsentTitle => 'Chia sẻ dữ liệu chẩn đoán';

  @override
  String get diagnosticsConsentSubtitle =>
      'Tùy chọn; có thể thay đổi trong Cài đặt.';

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
}
