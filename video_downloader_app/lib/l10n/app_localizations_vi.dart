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
  String get navBrowser => 'Trình duyệt';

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
}
