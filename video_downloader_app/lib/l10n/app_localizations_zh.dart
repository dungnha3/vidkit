// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '视频下载器';

  @override
  String get navBrowser => '浏览器';

  @override
  String get navDownloads => '下载';

  @override
  String get navVault => '保险箱';

  @override
  String get navSettings => '设置';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get downloadsEmpty => '没有下载的视频';

  @override
  String get downloadsPaused => '已暂停';

  @override
  String get downloadsCompleted => '已完成';

  @override
  String get downloadsFailed => '失败';

  @override
  String get actionResume => '恢复';

  @override
  String get actionPause => '暂停';

  @override
  String get actionCancel => '取消';

  @override
  String get actionDelete => '删除';

  @override
  String get actionCopyLink => '复制链接';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeSystem => '系统';

  @override
  String get vaultPinPrompt => '输入 PIN';

  @override
  String get vaultSetupPin => '设置新 PIN';

  @override
  String get vaultConfirmPin => '确认 PIN';

  @override
  String get vaultWrongPin => 'PIN 错误';

  @override
  String get browserSearchHint => '输入 URL 或搜索...';

  @override
  String get browserAdblockTitle => '广告拦截器';

  @override
  String get browserAdblockDesc => '拦截网站上的广告和跟踪器';

  @override
  String get clipboardTitle => '剪贴板';

  @override
  String get clipboardSub => '下载复制的链接';

  @override
  String get pauseAll => '全部暂停';

  @override
  String get resumeAll => '全部恢复';

  @override
  String queuedTasks(int count) {
    return '$count 个任务在队列中';
  }

  @override
  String get vaultTitle => '保险箱';

  @override
  String get vaultLocked => '已锁定';

  @override
  String get vaultUnlockPrompt => '输入 PIN 解锁';

  @override
  String get browserHome => '主页';

  @override
  String get browserBookmarks => '书签';

  @override
  String get browserHistory => '历史记录';

  @override
  String get vaultDecrypting => '正在安全解密...';

  @override
  String vaultDecryptError(String error) {
    return '安全文件播放错误: $error';
  }

  @override
  String get actionDeletePermanently => '永久删除';

  @override
  String get vaultDeleteConfirmMsg => '您确定要从保险箱中永久删除此文件吗？';

  @override
  String vaultRestoreError(String error) {
    return '恢复错误: $error';
  }

  @override
  String get vaultEmpty => '保险箱为空';

  @override
  String get vaultEmptySub => '安全的视频将显示在这里';

  @override
  String get actionRestore => '恢复';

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
  String get splashSubtitle => '浏览 · 保存 · 整理';

  @override
  String get tabSuspendedTitle => '标签已暂停以节省内存';

  @override
  String get tabSuspendedDesc => '点击以自动重新加载页面';

  @override
  String get tabReloadAction => '重新加载页面';

  @override
  String get feedbackTitle => '反馈';

  @override
  String get feedbackSuccess => '感谢您的反馈！我们将尽快审核和改进。';

  @override
  String get downloadsProTip => '提示：升级到 Pro 可将下载速度提高多达 8 倍！';

  @override
  String get downloadsEmptyDesc => '您从浏览器下载的视频将显示并在此处进行管理。';

  @override
  String get downloadsActive => '下载中';

  @override
  String get downloadsDoneTitle => '已完成';

  @override
  String get downloadsWaitingMax => '等待中... (最多 3 个并发下载)';

  @override
  String get downloadsStarting => '开始中...';

  @override
  String get downloadsSpeedPrefix => '速度: ';

  @override
  String get legalNoYtTitle => '不支持 YouTube';

  @override
  String get legalNoYtDesc => '由于 Google 服务条款，不支持从 YouTube 下载。';

  @override
  String get legalGotIt => '我知道了';

  @override
  String get legalCopyrightTitle => '版权确认';

  @override
  String get legalCopyrightDesc => 'continue. Ứng';

  @override
  String get legalDecline => '拒绝';

  @override
  String get legalAgree => '同意';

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
