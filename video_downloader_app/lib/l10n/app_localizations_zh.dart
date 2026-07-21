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
}
