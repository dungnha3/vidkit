// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get fileMutationRecoveryPending =>
      '一项文件更改需要恢复。重试只会修复已保存的列表，不会重复文件操作。如果此提示仍然存在，说明无法确认中断操作的结果；再次操作前请检查文件。';

  @override
  String get appTitle => 'VidKit - Video Downloader & Tool';

  @override
  String get navBrowser => '浏览器';

  @override
  String get navDownloads => '下载';

  @override
  String get navFiles => '媒体库';

  @override
  String get navSettings => '设置';

  @override
  String get settingsHelpAboutSection => '帮助与关于';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsChooseLanguage => '选择语言';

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
  String get actionRetry => '重试';

  @override
  String get actionCreate => '创建';

  @override
  String get actionSave => '保存';

  @override
  String get actionDelete => '删除';

  @override
  String get actionCopyLink => '复制链接';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeSystemDescription => '自动跟随设备外观';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeSystem => '系统';

  @override
  String get vaultSetupPin => '设置新 PIN';

  @override
  String get browserSearchHint => '输入 URL 或搜索...';

  @override
  String get browserSearchSuggestionsEmpty => '输入以搜索…';

  @override
  String browserSuggestionAction(String suggestion) {
    return '搜索或打开 $suggestion';
  }

  @override
  String get browserDetectedMediaAction => '下载检测到的视频';

  @override
  String get browserBackAction => '返回';

  @override
  String get browserAddressBarLabel => '地址和搜索';

  @override
  String browserOpenTabsAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '打开 $count 个标签页',
    );
    return '$_temp0';
  }

  @override
  String browserRunningDownloadsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在下载 $count 个项目',
    );
    return '$_temp0';
  }

  @override
  String get browserMenuAction => '打开浏览器菜单';

  @override
  String get browserHistoryAction => '历史记录';

  @override
  String get browserAddBookmarkAction => '添加书签';

  @override
  String get browserBookmarkNameLabel => '名称';

  @override
  String get browserBookmarkFolderLabel => '文件夹';

  @override
  String get browserBookmarkRootFolder => '根文件夹';

  @override
  String get browserBookmarkNameRequired => '请输入书签名称';

  @override
  String get browserBookmarkSaved => '书签已保存';

  @override
  String get browserBookmarkDuplicate => '此页面已添加书签，未进行任何更改。';

  @override
  String get browserManageBookmarksAction => '管理书签';

  @override
  String get browserDownloadStorageSettingsAction => '下载和存储设置';

  @override
  String get browserUserGuideAction => '使用指南';

  @override
  String get browserAddTabAction => '新建标签页';

  @override
  String get browserCloseTabAction => '关闭标签页';

  @override
  String get browserTabsTitle => '标签页';

  @override
  String get browserNoOpenTabs => '没有打开的标签页';

  @override
  String get browserQuickLinksTitle => '快捷链接';

  @override
  String get browserToolsTitle => '工具';

  @override
  String get browserAudioDownloadTitle => '下载音频';

  @override
  String get browserAudioDownloadSubtitle => '提取 MP3';

  @override
  String get browserCompressVideoTitle => '压缩视频';

  @override
  String get browserCompressVideoSubtitle => '减小文件大小';

  @override
  String get browserComingSoon => '即将推出';

  @override
  String get browserDownloadOptionsTitle => '选择画质';

  @override
  String get downloadOptionsVideoStarted => '视频已开始在后台下载。';

  @override
  String get downloadOptionsAudioStarted => '音频已开始下载，之后将转换为 MP3。';

  @override
  String get downloadOptionsViewProgress => '查看进度';

  @override
  String get downloadOptionsStreamingTitle => '流媒体视频';

  @override
  String get downloadOptionsNoFormats => '未找到兼容格式';

  @override
  String get downloadOptionsAudioStandard => '标准音质（128 kbps）';

  @override
  String get downloadOptionsAudioHigh => '高音质（256 kbps）';

  @override
  String get downloadOptionsAudioStudio => '录音室音质（320 kbps）';

  @override
  String get downloadOptionsDetectedStream => '已检测到的媒体流';

  @override
  String downloadOptionsFormat(String format) {
    return '格式：$format';
  }

  @override
  String downloadOptionsResolution(String resolution) {
    return '分辨率：$resolution';
  }

  @override
  String downloadOptionsEstimatedSize(int size) {
    return '预计大小：$size MB';
  }

  @override
  String get downloadOptionsRequiresAccess => '需要 Pro 或单个视频通行证';

  @override
  String get downloadOptionsIncluded => '已包含';

  @override
  String get downloadOptionsVideoTab => '视频 (MP4)';

  @override
  String get downloadOptionsAudioTab => '音频 (MP3)';

  @override
  String get browserChooseDownloadPrompt => '选择要下载的内容';

  @override
  String browserDetectedVideos(int count) {
    return '检测到 $count 个视频';
  }

  @override
  String get browserBatchGrabberTitle => '批量下载';

  @override
  String get browserBatchGrabberSubtitle => '获取此页面上的所有媒体';

  @override
  String get browserUnknownSource => '未知来源';

  @override
  String browserVideoFrom(String source) {
    return '来自 $source 的视频';
  }

  @override
  String get browserChooseQualityAction => '选择画质';

  @override
  String get browserBatchScanning => '正在扫描此页面上的媒体…';

  @override
  String get browserAdblockTitle => '广告拦截器';

  @override
  String get browserAdblockDesc => '拦截网站上的广告和跟踪器';

  @override
  String get clipboardTitle => '剪贴板链接检测';

  @override
  String get clipboardSub => '返回 VidKit 时在设备上检查已复制的链接';

  @override
  String get settingsBrowserSection => '浏览器';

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
  String get browserBookmarks => '书签';

  @override
  String get browserBookmarksNestedTitle => '书签文件夹';

  @override
  String get browserCreateFolderAction => '创建文件夹';

  @override
  String get browserFolderNameLabel => '文件夹名称';

  @override
  String get browserFolderNameRequired => '请输入文件夹名称';

  @override
  String get browserFolderCreated => '文件夹已创建';

  @override
  String get browserRenameAction => '重命名';

  @override
  String get browserNameRequired => '请输入名称';

  @override
  String get browserNameUpdated => '名称已更新';

  @override
  String get browserEditUrlAction => '编辑 URL';

  @override
  String get browserUrlLabel => '网页地址';

  @override
  String get browserUrlRequired => '请输入 URL';

  @override
  String get browserUrlInvalid => '请输入有效的 HTTP 或 HTTPS URL';

  @override
  String get browserUrlUpdated => '链接已更新';

  @override
  String get browserMoveAction => '移动';

  @override
  String get browserMoveTitle => '移动到';

  @override
  String get browserCurrentLocation => '当前位置';

  @override
  String get browserMoved => '已移动';

  @override
  String get browserDeleteAction => '删除';

  @override
  String browserDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get browserDeleteBookmarkConfirmation => '这会永久删除此书签。';

  @override
  String get browserDeleteFolderConfirmation => '这会永久删除此文件夹及其中的所有内容。';

  @override
  String get browserDeleted => '已删除';

  @override
  String get browserBookmarksLoading => '正在加载书签';

  @override
  String get browserBookmarksEmpty => '暂无书签';

  @override
  String browserBookmarkOptions(String title) {
    return '$title 的选项';
  }

  @override
  String browserOpenFolderAction(String title) {
    return '打开文件夹 $title';
  }

  @override
  String browserOpenBookmarkAction(String title) {
    return '打开书签 $title';
  }

  @override
  String get browserHistory => '历史记录';

  @override
  String get browserHistoryClearAction => '清除历史记录';

  @override
  String get browserHistoryClearShort => '清除';

  @override
  String get browserHistoryClearTitle => '清除全部历史记录？';

  @override
  String get browserHistoryClearConfirmation =>
      '这会从此设备永久删除所有浏览历史记录。书签和已下载文件将保留。';

  @override
  String get settingsBrowserHistorySubtitle => '从此设备永久移除已访问页面';

  @override
  String get browserHistoryCleared => '历史记录已清除';

  @override
  String get browserHistoryEmpty => '暂无浏览历史记录';

  @override
  String get browserHistoryToday => '今天';

  @override
  String get browserHistoryYesterday => '昨天';

  @override
  String get browserHistoryRemoveAction => '从历史记录中移除';

  @override
  String get browserHistoryLoading => '正在加载历史记录';

  @override
  String get vaultDecrypting => '正在安全解密...';

  @override
  String get actionDeletePermanently => '永久删除';

  @override
  String get vaultDeleteConfirmMsg => '您确定要从保险箱中永久删除此文件吗？';

  @override
  String get vaultDeleteFailedProtected => '无法删除文件，该文件仍受保护。请重试。';

  @override
  String get vaultEmpty => '保险箱为空';

  @override
  String get vaultEmptySub => '安全的视频将显示在这里';

  @override
  String get onboardingNext => '下一步';

  @override
  String onboardingStepProgress(int current, int total) {
    return '第 $current 步，共 $total 步';
  }

  @override
  String get onboardingSkip => '跳过';

  @override
  String get onboardingTermsAgree => '我同意';

  @override
  String get onboardingTerms => '使用条款';

  @override
  String get onboardingPrivacy => '隐私政策';

  @override
  String get onboardingAgreePrompt => '请同意使用条款后继续';

  @override
  String get slide1Title => '智能网页浏览';

  @override
  String get slide1Desc => '使用安全的内置浏览器搜索并访问你喜爱的网站。';

  @override
  String get slide2Title => '自动检测视频流';

  @override
  String get slide2Desc => '只需播放视频，应用便会立即捕获下载链接。';

  @override
  String get slide3Title => '高清且安全';

  @override
  String get slide3Desc => '选择下载分辨率，并将视频加密保存在安全保险库中。';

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
  String get settingsFeedbackTitle => '发送反馈';

  @override
  String get settingsFeedbackSubtitle => '告诉我们您的使用体验';

  @override
  String get feedbackIntro => '请告诉我们发生了什么。VidKit 会准备一封邮件供您检查并发送。';

  @override
  String get feedbackIssueMediaDetection => '找不到视频下载按钮或链接';

  @override
  String get feedbackIssueBrowsing => '页面无法加载或浏览失败';

  @override
  String get feedbackIssueAds => '干扰性广告过多';

  @override
  String get feedbackIssueDownloadFailed => '下载失败或中途停止';

  @override
  String get feedbackIssueSlowDownload => '下载速度太慢';

  @override
  String get feedbackIssuePlayback => '已下载的视频无法播放';

  @override
  String get feedbackIssueVault => '保险箱或隐藏文件出现问题';

  @override
  String get feedbackIssueOther => '其他反馈';

  @override
  String get feedbackDescriptionLabel => '详细信息（可选，至少 6 个字符）';

  @override
  String get feedbackDescriptionHint => '描述发生的情况或分享建议…';

  @override
  String get feedbackContinueEmail => '在邮件中继续';

  @override
  String get feedbackEmailUnavailable => '无法打开邮件应用，请重试。';

  @override
  String get feedbackEmailSubject => 'VidKit 反馈';

  @override
  String get feedbackEmailCategoriesLabel => '问题类型';

  @override
  String get feedbackEmailDetailsLabel => '详细信息';

  @override
  String get downloadsEmptyDesc => '您从浏览器下载的视频将显示并在此处进行管理。';

  @override
  String get downloadsActive => '下载中';

  @override
  String get downloadsDoneTitle => '已完成';

  @override
  String get downloadsWaitingWifi => '正在等待 Wi-Fi';

  @override
  String get wifiOnlyDownloadTitle => '仅通过 Wi-Fi 下载';

  @override
  String get wifiOnlyDownloadSubtitle => 'Wi-Fi 可用时自动继续下载';

  @override
  String get downloadsStarting => '开始中...';

  @override
  String downloadsFailedDetail(String error) {
    return '错误：$error';
  }

  @override
  String downloadsPausedProgress(int progress) {
    return '已暂停（$progress%）';
  }

  @override
  String get downloadsWaiting => '等待中…';

  @override
  String get downloadsPlaybackFileMissing => '找不到已下载的视频文件。';

  @override
  String get downloadsShareFileMissing => '找不到可分享的已下载文件。';

  @override
  String get downloadsClearTaskRecord => '清除任务记录';

  @override
  String get downloadsCancelTask => '取消任务';

  @override
  String get downloadsDiscardTitle => '放弃下载？';

  @override
  String get downloadsDiscardMessage => '这将取消下载并删除可恢复的部分数据。';

  @override
  String get downloadsDiscardConfirm => '放弃';

  @override
  String get downloadsDiscardFailed => '无法放弃下载，请重试。';

  @override
  String get legalNoYtTitle => '不支持 YouTube';

  @override
  String get legalNoYtDesc => '由于 Google 服务条款，不支持从 YouTube 下载。';

  @override
  String get legalNoYtAlternativesTitle => '官方替代方案';

  @override
  String get legalNoYtAlternativePremium => '使用 YouTube Premium 官方离线观看';

  @override
  String get legalNoYtAlternativeMusic => '使用 YouTube Music 离线听音乐';

  @override
  String get legalNoYtAlternativeSites => '从其他受支持的网站下载';

  @override
  String get legalGotIt => '我知道了';

  @override
  String get legalCopyrightTitle => '版权确认';

  @override
  String get legalCopyrightDesc =>
      '我确认所选内容由我创作或拥有、属于公有领域，或我已获准下载。我有责任遵守版权规定和来源网站的条款。';

  @override
  String get legalDecline => '拒绝';

  @override
  String get legalAgree => '同意';

  @override
  String get legalCopyrightNoticeTitle => '版权声明';

  @override
  String get legalTermsTitle => '使用条款';

  @override
  String get legalTermsSubtitle => '使用规则与版权';

  @override
  String get legalPrivacyTitle => '隐私政策';

  @override
  String get legalPrivacySubtitle => '数据处理方式';

  @override
  String get legalClose => '关闭';

  @override
  String get legalHelpAndLegal => '帮助与法律信息';

  @override
  String get diagnosticsConsentTitle => '共享诊断数据';

  @override
  String get diagnosticsConsentSubtitle => '此项为可选；你可以在设置中更改。';

  @override
  String get adPrivacyOptionsTitle => '广告隐私选项';

  @override
  String get adPrivacyOptionsSubtitle => '查看 Google 如何将数据用于广告';

  @override
  String get adPrivacyOptionsUpdated => '广告隐私选项已更新。';

  @override
  String get adPrivacyOptionsUnavailable => '广告隐私选项目前不可用。';

  @override
  String get adPrivacyOptionsError => '无法打开广告隐私选项，请重试。';

  @override
  String get operationFailed => '无法完成操作，请重试。';

  @override
  String get contentLoadFailed => '无法加载内容。';

  @override
  String get vaultPlaybackFailed => '无法打开安全文件。';

  @override
  String get vaultRestoreFailed => '无法恢复文件。';

  @override
  String get fileMoveFailed => '无法移动文件。';

  @override
  String get fileRenameFailed => '无法重命名文件。';

  @override
  String get fileDeleteFailed => '无法删除文件。';

  @override
  String get cacheCleanupFailed => '无法清除缓存。';

  @override
  String get settingsClearCacheTitle => '清除浏览器缓存';

  @override
  String get settingsClearCacheSubtitle => '移除网站和应用的临时数据';

  @override
  String get clearCacheDialogTitle => '清除浏览器缓存？';

  @override
  String get clearCacheDialogDescription =>
      '这会移除网站和应用的临时数据。Cookie、历史记录、书签和已下载文件将保留。';

  @override
  String get clearCacheConfirm => '清除缓存';

  @override
  String get cacheCleanupInProgress => '正在清除浏览器缓存';

  @override
  String get cacheCleanupSuccess => '浏览器缓存已清除。';

  @override
  String get subscriptionTitle => '解锁 VidKit 的更多功能';

  @override
  String get settingsProMemberTitle => 'Pro 会员';

  @override
  String get settingsUpgradeProTitle => '升级到 Pro';

  @override
  String get settingsUpgradeProDescription => '解锁 4K 画质、批量下载和无广告体验';

  @override
  String get settingsAppVersion => '应用版本';

  @override
  String get settingsLoading => '正在加载…';

  @override
  String get settingsDefaultBrowserTitle => '设为默认浏览器';

  @override
  String get settingsDefaultBrowserSubtitle => '在 VidKit 中打开支持的视频链接';

  @override
  String get settingsSaveLocationTitle => '文件保存位置';

  @override
  String settingsSaveLocationChanged(String path) {
    return '保存位置已更改为：$path';
  }

  @override
  String get settingsOpenSourceLicenses => '开源许可';

  @override
  String get settingsOpenSourceLicensesSubtitle => '查看第三方库';

  @override
  String get subscriptionSubtitle => '选择适合你的方案。';

  @override
  String get subscriptionBenefitNoAds => '无广告浏览和下载';

  @override
  String get subscriptionBenefit4k => '4K 下载画质';

  @override
  String get subscriptionBenefitBatchDownloads => '批量下载';

  @override
  String get subscriptionBenefitFastDownloads => '更快的多线程下载';

  @override
  String get subscriptionLoadingPackages => '正在加载方案…';

  @override
  String get subscriptionPackagesUnavailable => '当前没有可用的订阅方案。';

  @override
  String get subscriptionPackagesError => '无法加载订阅方案。';

  @override
  String get subscriptionRetry => '重试';

  @override
  String get subscriptionPurchase => '继续';

  @override
  String get subscriptionPurchaseSuccess => '你的 Pro 权限已生效。';

  @override
  String get subscriptionPurchaseFailed => '未能完成购买。';

  @override
  String get subscriptionPurchaseCancelled => '已取消购买。你可以随时重试。';

  @override
  String get settingsPreferenceSaving => '正在保存偏好设置…';

  @override
  String get settingsPreferenceLoadFailed => '无法加载已保存的偏好设置。';

  @override
  String get settingsPreferenceSaveFailed => '无法保存偏好设置。';

  @override
  String get settingsPreferenceRetry => '重试';

  @override
  String get subscriptionRestore => '恢复购买';

  @override
  String get subscriptionRestoreSuccess => '你的购买已恢复。';

  @override
  String get subscriptionRestoreNoPurchases => '未找到有效购买记录。';

  @override
  String get subscriptionRestoreFailed => '无法恢复你的购买记录。';

  @override
  String get subscriptionTerms => '使用条款';

  @override
  String get subscriptionPrivacy => '隐私政策';

  @override
  String get subscriptionManage => '管理订阅';

  @override
  String get subscriptionManageFailed => '无法打开订阅管理页面。';

  @override
  String get subscriptionActiveRecurring => '您的定期订阅已生效。';

  @override
  String get subscriptionActiveLifetime => '您的终身购买已生效。';

  @override
  String get subscriptionActivePro => '您的 Pro 权限已生效。';

  @override
  String subscriptionRecurringDisclosure(String price, String period) {
    return '每 $period $price。在商店账户中取消前会自动续订；访问权限持续到已付款周期结束。';
  }

  @override
  String subscriptionPrepaidDisclosure(String price, String period) {
    return '$period 为 $price。此预付方案不会自动续订。';
  }

  @override
  String subscriptionLifetimeDisclosure(String price) {
    return '一次性支付 $price。不会自动续订；受商店恢复规则约束。';
  }

  @override
  String subscriptionStoreDisclosure(String price) {
    return '商店会在购买前确认 $price 的结算条款。';
  }

  @override
  String subscriptionPeriodDays(int count) {
    return '$count 天';
  }

  @override
  String subscriptionPeriodWeeks(int count) {
    return '$count 周';
  }

  @override
  String subscriptionPeriodMonths(int count) {
    return '$count 个月';
  }

  @override
  String subscriptionPeriodYears(int count) {
    return '$count 年';
  }

  @override
  String get subscriptionDurationLifetime => '终身';

  @override
  String get subscriptionDurationUnknown => '订阅';

  @override
  String get subscriptionRewardedWatch => '观看广告：一个视频享受 Pro';

  @override
  String get subscriptionRewardedWatching => '正在打开广告…';

  @override
  String get subscriptionRewardedSuccess => '一个 Pro 视频通行证已就绪。';

  @override
  String get subscriptionRewardedUnavailable => '目前没有可用的激励广告。';

  @override
  String get subscriptionRewardedDismissed => '请看完整广告，为一个视频解锁 Pro。';

  @override
  String get subscriptionRewardedFailed => '无法显示激励广告。';

  @override
  String get subscriptionRewardedPassReady => '1 个 Pro 视频通行证已就绪';

  @override
  String get subscriptionRewardedScope =>
      '广告通行证仅为一次下载提供 Pro 画质和速度；广告与批量下载仍保持锁定。';

  @override
  String get onboardingStart => '开始使用';

  @override
  String get onboardingTermsConnector => '和';

  @override
  String get clipboardUnknownLink => '链接';

  @override
  String clipboardLinkDetected(String domain) {
    return '在剪贴板中检测到链接：$domain';
  }

  @override
  String get actionOpen => '打开';

  @override
  String downloadCompletedSingle(String title) {
    return '下载完成：$title';
  }

  @override
  String downloadCompletedMultiple(String title, int count) {
    return '下载完成：$title\n以及另外 $count 个视频';
  }

  @override
  String get actionPlay => '播放';

  @override
  String get actionShare => '分享';

  @override
  String get shareSheetTitle => '分享文件';

  @override
  String get shareGenericAction => '分享';

  @override
  String get shareWhatsAppAction => 'WhatsApp';

  @override
  String get shareTelegramAction => 'Telegram';

  @override
  String get shareCopyLinkAction => '复制链接';

  @override
  String get shareCopied => '文件路径已复制。';

  @override
  String get shareCompleted => '分享成功。';

  @override
  String get shareFailed => '分享失败，请重试。';

  @override
  String get actionSecure => '保护';

  @override
  String get vaultMoveTitle => '移至保险箱';

  @override
  String get vaultMoveDescription => '移至保险箱会加密此文件，并从“文件”中移除其公开副本。';

  @override
  String get vaultMoveCollisionWarning => '保险箱中已存在同名文件。现有受保护文件不会被覆盖。';

  @override
  String get actionMove => '移至保险箱';

  @override
  String get vaultPinSetupRequired => '请先在设置中配置保险箱 PIN。';

  @override
  String get vaultProRequired => '保险箱安全功能需要 VIP/Pro。';

  @override
  String get vaultMoveAuthenticationTitle => '验证后移至保险箱';

  @override
  String get vaultMoveSuccess => '文件已成功移至保险箱。';

  @override
  String filesVaultMoveProgress(String filename) {
    return '正在加密并将 $filename 移至保险箱';
  }

  @override
  String get guideNext => '下一步';

  @override
  String get guideDone => '完成';

  @override
  String get guideBrowseAction => '浏览查找视频';

  @override
  String get guideBrowseTitle => '浏览并下载';

  @override
  String get guideBrowseSubtitle => '检测页面媒体，然后选择要保存的内容';

  @override
  String get guideBrowseStep1Title => '打开视频页面';

  @override
  String get guideBrowseStep1Description => '使用内置浏览器打开包含您有权下载的视频页面。';

  @override
  String get guideBrowseStep2Title => '让 VidKit 检测媒体';

  @override
  String get guideBrowseStep2Description => '需要时开始播放。检测到媒体后，打开已检测媒体操作。';

  @override
  String get guideBrowseStep3Title => '选择并下载';

  @override
  String get guideBrowseStep3Description => '查看可用格式和画质，然后选择下载。';

  @override
  String get guidePasteTitle => '粘贴分享链接';

  @override
  String get guidePasteSubtitle => '预览并下载分享的视频链接';

  @override
  String get guidePasteStep1Title => '复制页面链接';

  @override
  String get guidePasteStep1Description => '在来源应用中使用分享或复制链接。只下载您有权保存的内容。';

  @override
  String get guidePasteStep2Title => '预览后下载';

  @override
  String get guidePasteStep2Description =>
      '粘贴链接，等待页面预览；如有需要请播放视频。VidKit 发现真实媒体后才会显示下载按钮。';

  @override
  String get guideVaultTitle => '使用安全保险箱';

  @override
  String get guideVaultSubtitle => '通过 PIN 和加密保护私密文件';

  @override
  String get guideVaultStep1Title => '设置保险箱 PIN';

  @override
  String get guideVaultStep1Description => '移动私密文件前，打开保险箱并创建 4 位 PIN。';

  @override
  String get guideVaultStep2Title => '将文件移入保险箱';

  @override
  String get guideVaultStep2Description =>
      '在“文件”中选择“移入保险箱”。VidKit 会加密文件并删除其公开副本。';

  @override
  String get guideVaultStep3Title => '访问受保护的文件';

  @override
  String get guideVaultStep3Description =>
      '使用 PIN 解锁保险箱，以便在 VidKit 中查看或播放加密文件。';

  @override
  String get guideAudioTitle => '音频和播放列表';

  @override
  String get guideAudioSubtitle => '提取音频、后台播放并整理播放列表';

  @override
  String get guideAudioStep1Title => '从视频中提取音频';

  @override
  String get guideAudioStep1Description => '在“文件”中打开已下载视频的操作，然后选择“提取音频 (M4A)”。';

  @override
  String get guideAudioStep2Title => '在后台播放音频';

  @override
  String get guideAudioStep2Description => '关闭屏幕或切换到其他应用后继续收听。';

  @override
  String get guideAudioStep3Title => '整理播放列表';

  @override
  String get guideAudioStep3Description => '从“文件”打开播放列表，创建列表并添加已保存的音频或视频文件。';

  @override
  String get guideAudioBackgroundPlaybackLabel => '后台播放';

  @override
  String get browserGuideQueueTitle => '下载队列';

  @override
  String get browserGuideQueueDescription =>
      'VidKit 最多同时下载 3 个文件。其他文件会等待，并在有空位时自动开始。';

  @override
  String get browserUserGuideSubtitle => '了解浏览器、隐私和下载的基本功能';

  @override
  String get browserGuideAdBlockGlobalTitle => '开启或关闭保护';

  @override
  String get browserGuideAdBlockGlobalDescription =>
      '前往设置 > 浏览器 > 广告拦截器，控制整个浏览器中的广告和跟踪器拦截。';

  @override
  String get browserGuideAdBlockStatusTitle => '检查页面保护状态';

  @override
  String get browserGuideAdBlockStatusDescription =>
      '地址栏中的盾牌表示保护已启用。旁边的数字表示该页面上已拦截的请求数量。';

  @override
  String get browserGuideVaultStorageTitle => '将私密文件移入保险箱';

  @override
  String get browserGuideVaultStorageDescription =>
      '在文件中打开文件操作并选择移入保险箱。VidKit 会加密文件并删除公开副本。';

  @override
  String get browserGuideVaultDecoyTitle => '设置诱饵 PIN';

  @override
  String get pasteScreenTitle => '粘贴链接';

  @override
  String get pasteScreenPrompt => '粘贴 TikTok、Facebook 或受支持的视频页面链接';

  @override
  String get pasteUrlHint => 'https://example.com/video';

  @override
  String get pasteResolveAction => '预览并查找视频';

  @override
  String get pasteResolving => '正在打开预览…';

  @override
  String get pastePreviewReady => '预览已就绪';

  @override
  String get pastePlayToDetect => '播放预览以检测媒体。如果仍未显示下载按钮，则暂不支持此页面。';

  @override
  String pasteMediaDetected(int count, String source) {
    return '已从 $source 检测到 $count 个视频';
  }

  @override
  String get pasteDownloadAction => '下载';

  @override
  String get pastePreviewAction => '预览';

  @override
  String get pasteRetryAction => '重试';

  @override
  String get pasteChangeLinkAction => '更换链接';

  @override
  String get pasteInvalidLink => '请输入有效的公共 HTTPS 链接。';

  @override
  String get pasteOpenError => '无法打开此链接。请检查网络后重试。';

  @override
  String get pastePrivateAddressBlocked => '无法打开私有网络目标地址。';

  @override
  String get pasteNetworkUnavailable => '无法连接到目标地址。请检查网络后重试。';

  @override
  String get pasteClipboardAction => '从剪贴板粘贴';

  @override
  String get pasteLocalVideoAction => '从设备选择视频';

  @override
  String get pasteCancelAction => '取消';

  @override
  String get pasteNoMediaAction => '没有找到视频？';

  @override
  String get pasteNoMediaTitle => '未找到可下载的视频';

  @override
  String get pasteNoMediaDescription => '请先播放预览中的视频。如果已经播放，请重试或换一个公开视频链接。';

  @override
  String get pasteDownloadStarted => '下载已开始';

  @override
  String get pasteDownloadStartedDescription => '视频已添加到下载列表，并将在后台继续下载。';

  @override
  String get filesLibraryTitle => '媒体库';

  @override
  String get filesVaultShortcut => '保险箱';

  @override
  String get filesOpenVault => '打开安全保险箱';

  @override
  String get filesFilterTooltip => '筛选文件';

  @override
  String get filesMoreOptions => '更多选项';

  @override
  String get filesFilterAll => '全部';

  @override
  String get filesFilterVideo => '视频';

  @override
  String get filesFilterAudio => '音频 (MP3)';

  @override
  String get filesPlaylists => '播放列表';

  @override
  String get playlistCreateTitle => '创建播放列表';

  @override
  String get playlistNameLabel => '播放列表名称';

  @override
  String get playlistEmptyTitle => '还没有播放列表';

  @override
  String get playlistEmptyDescription => '创建播放列表来整理已保存的音频和视频。';

  @override
  String playlistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
      one: '1 个项目',
      zero: '没有项目',
    );
    return '$_temp0';
  }

  @override
  String playlistOptionsTooltip(String name) {
    return '$name 的选项';
  }

  @override
  String get playlistPlayTooltip => '播放播放列表';

  @override
  String get playlistDetailEmptyTitle => '此播放列表为空';

  @override
  String get playlistDetailEmptyDescription => '从媒体库添加文件即可开始播放。';

  @override
  String playlistRemoveTooltip(String name) {
    return '从播放列表中移除 $name';
  }

  @override
  String get playlistUnavailableTitle => '播放列表不可用';

  @override
  String playlistMissingFileLabel(String name) {
    return '设备上已不存在 $name';
  }

  @override
  String get playlistNoPlayableTitle => '没有可播放的文件';

  @override
  String get playlistNoPlayableDescription => '播放此列表前，请移除设备上已不存在的文件。';

  @override
  String get filesActionAddToPlaylist => '添加到播放列表';

  @override
  String get playlistSelectTitle => '添加到播放列表';

  @override
  String get playlistAddFilesAction => '添加文件';

  @override
  String playlistAddedSuccess(String name) {
    return '已添加到 $name';
  }

  @override
  String get playlistLoading => '正在加载播放列表';

  @override
  String get playlistLoadError => '无法加载播放列表';

  @override
  String get playlistLoadErrorDescription => '无法加载你的播放列表，请重试。';

  @override
  String get playlistRetry => '重试';

  @override
  String get playlistNameRequired => '请输入播放列表名称。';

  @override
  String get playlistOperationFailed => '无法保存更改，请重试。';

  @override
  String get playlistRenameTitle => '重命名播放列表';

  @override
  String get playlistDeleteTitle => '删除播放列表？';

  @override
  String get playlistDeleteDescription => '媒体文件仍会保留在此设备上。';

  @override
  String get playlistDeleteAction => '删除播放列表';

  @override
  String get playlistRemoveTitle => '从播放列表中移除文件？';

  @override
  String get playlistRemoveDescription => '媒体文件仍会保留在此设备上。';

  @override
  String get playlistRemoveAction => '移除';

  @override
  String get filesDeviceMedia => '此设备上的媒体';

  @override
  String get deviceMediaLoading => '正在加载视频';

  @override
  String get deviceMediaPermissionDenied => '无法访问视频';

  @override
  String get deviceMediaError => '无法从此设备加载视频。';

  @override
  String get deviceMediaOpenSettings => '打开设置';

  @override
  String get deviceMediaLoadMore => '加载更多视频';

  @override
  String get deviceMediaLoadingMore => '正在加载更多视频';

  @override
  String get deviceMediaAllLoaded => '所有可用视频均已加载';

  @override
  String get deviceMediaEmpty => '此设备上未找到视频';

  @override
  String get filesSettings => '设置';

  @override
  String get filesEmpty => '暂无已下载文件';

  @override
  String get filesLoadError => '无法加载已下载的文件。';

  @override
  String get filesFilterAudioName => '音频';

  @override
  String get filesFilterVideoName => '视频';

  @override
  String filesFilteredEmpty(String type) {
    return '没有符合此筛选条件的$type文件。';
  }

  @override
  String get filesShowAll => '显示全部文件';

  @override
  String get filesRefresh => '刷新文件';

  @override
  String get filesLoading => '正在加载已下载文件';

  @override
  String filesFileOptions(String filename) {
    return '$filename 的选项';
  }

  @override
  String filesActionSheetLabel(String filename) {
    return '$filename 的文件操作';
  }

  @override
  String get filesActionPlayVideo => '播放视频';

  @override
  String get filesActionPlayAudio => '播放音频';

  @override
  String get filesActionExtractAudio => '提取音频 (M4A)';

  @override
  String filesAudioExtracting(String filename) {
    return '正在从 $filename 提取音频…';
  }

  @override
  String filesAudioSaved(String filename) {
    return '音频已保存为 $filename。';
  }

  @override
  String get filesAudioFailed => '无法提取音频，请重试。';

  @override
  String get filesVaultSetupTitle => '设置安全保险箱 PIN';

  @override
  String get filesVaultAccessTitle => '输入安全保险箱 PIN';

  @override
  String get filesVaultSetupDescription => '创建一个 4 位 PIN，以保护你的私密视频。';

  @override
  String get filesVaultAccessDescription => '输入 PIN 以打开安全保险箱。';

  @override
  String get filesVaultPrimaryPinHint => '主 PIN';

  @override
  String get filesVaultAccessPinHint => 'PIN';

  @override
  String get filesVaultDecoyDescription => '可选：如果有人强迫你解锁，诱饵 PIN 会打开一个空保险箱。';

  @override
  String get filesVaultDecoyPinHint => '诱饵 PIN（打开空保险箱）';

  @override
  String get filesVaultCreatePin => '创建 PIN';

  @override
  String get filesVaultSetupFailed => 'Vault 设置失败。你仍可重试。';

  @override
  String get filesVaultSetupSavedRetry =>
      'PIN 已保存，但 Vault 暂时无法打开。请使用该 PIN 解锁后继续。';

  @override
  String get filesVaultSecurityUnavailable => 'Vault 安全功能暂时不可用，请重试。';

  @override
  String get filesVaultBiometricFallback => '生物识别解锁不可用。请输入 PIN 继续。';

  @override
  String get filesVaultBiometricCancelled => '生物识别解锁已取消。请输入 PIN 继续。';

  @override
  String get vaultIndexLoadFailed => '无法加载 Vault 文件。你的受保护文件仍然安全。';

  @override
  String get filesVaultOpenAction => '打开保险箱';

  @override
  String get filesVaultPinLengthError => '请输入正好 4 位数字。';

  @override
  String get filesVaultDecoyPinLengthError => '请输入 4 位数字，或将诱饵 PIN 留空。';

  @override
  String get filesVaultDecoyPinMatchError => '诱饵 PIN 必须与主 PIN 不同。';

  @override
  String get filesVaultPinCreated => '安全保险箱 PIN 已创建。';

  @override
  String filesVaultLocked(int seconds) {
    return '安全保险箱已锁定，请在 $seconds 秒后重试。';
  }

  @override
  String filesVaultWrongPin(int attempts) {
    return 'PIN 不正确，还可尝试 $attempts 次。';
  }

  @override
  String get filesVaultWipeTitle => '安全保险箱已锁定';

  @override
  String get filesVaultWipeAttemptsExceeded => 'PIN 错误次数过多。';

  @override
  String get filesVaultWipeDescription =>
      '你可以等待锁定结束，或永久清除安全保险箱中的所有文件和 PIN 以进行重置。此操作无法撤销。';

  @override
  String get filesVaultWipeAction => '清除保险箱数据';

  @override
  String get filesVaultWipeAuthTitle => '验证身份以清除安全保险箱数据';

  @override
  String get filesVaultWipeSuccess => '安全保险箱数据已清除并重置。';

  @override
  String get filesVaultWipeFailed => '无法完成安全保险箱重置。请检查保险箱后再试。';

  @override
  String get filesActionMoveToVault => '移至安全保险箱';

  @override
  String get filesActionRename => '重命名文件';

  @override
  String get filesActionShare => '分享文件';

  @override
  String get filesActionDelete => '删除文件';

  @override
  String get filesRenameTitle => '重命名文件';

  @override
  String get filesRenameHint => '新文件名';

  @override
  String get filesRenameAction => '重命名';

  @override
  String filesDeleteTitle(String filename) {
    return '删除 $filename？';
  }

  @override
  String filesDeleteConfirmation(String filename) {
    return '此操作会从设备中永久删除 $filename。';
  }

  @override
  String get settingsClearCookiesTitle => '清除 Cookie';

  @override
  String get settingsClearCookiesSubtitle => '你可能需要重新登录网站';

  @override
  String get clearCookiesDialogTitle => '清除所有浏览器 Cookie？';

  @override
  String get clearCookiesDialogDescription =>
      '这会让你退出 VidKit 中的网站。历史记录、书签和已下载文件将保留。';

  @override
  String get clearCookiesConfirm => '清除 Cookie';

  @override
  String get clearCookiesInProgress => '正在清除浏览器 Cookie';

  @override
  String get clearCookiesFailed => '无法清除 Cookie，请重试。';

  @override
  String get clearCookiesSuccess => '浏览器 Cookie 已清除。';

  @override
  String get settingsDownloadsStorageSection => '下载与存储';

  @override
  String get settingsDownloadNotificationsTitle => '下载通知';

  @override
  String get settingsDownloadNotificationsSubtitle => '显示下载进度以及完成或失败提醒';

  @override
  String get settingsBackgroundDownloadsTitle => '后台下载可靠性';

  @override
  String get settingsBackgroundDownloadsSubtitle => '为长时间下载查看 Android 电池设置';

  @override
  String get batteryOptimizationDialogTitle => '减少下载中断？';

  @override
  String get batteryOptimizationDialogDescription =>
      'Android 可能会暂停长时间下载以节省电量。你可以选择在系统电池设置中查看 VidKit。允许不受限制的后台活动可能会消耗更多电量。';

  @override
  String get batteryOptimizationNotNow => '暂不';

  @override
  String get batteryOptimizationOpenSettings => '打开设置';

  @override
  String get batteryOptimizationAlreadyEnabled => 'VidKit 已获准不受电池优化限制地运行。';

  @override
  String get batteryOptimizationSettingsOpened =>
      '已打开电池设置。如需允许后台活动，请选择 VidKit。';

  @override
  String get batteryOptimizationUnsupported => '电池优化设置仅适用于 Android。';

  @override
  String get batteryOptimizationOpenFailed => '无法打开电池设置，请重试。';

  @override
  String get settingsRetryFailedTitle => '重试失败的下载';

  @override
  String get settingsRetryFailedSubtitle => '将失败的下载重新加入队列';

  @override
  String get settingsRetryFailedInProgress => '正在重试失败的下载';

  @override
  String get settingsRetryFailedNone => '没有可重试的失败下载。';

  @override
  String settingsRetryFailedSuccess(int count) {
    return '已重新加入队列的失败下载：$count。';
  }

  @override
  String settingsRetryFailedPartial(int retried, int failed) {
    return '已重新加入队列：$retried。无法重试：$failed。';
  }

  @override
  String get settingsRetryFailedError => '无法将失败的下载重新加入队列，请重试。';

  @override
  String get settingsClearCompletedTitle => '清除已完成的下载记录';

  @override
  String get settingsClearCompletedSubtitle => '已下载的文件仍保留在此设备上';

  @override
  String get settingsClearCompletedDialogTitle => '清除已完成的记录？';

  @override
  String get settingsClearCompletedDialogDescription =>
      '此操作只会从列表中移除已完成的下载记录。已下载的文件仍保留在此设备上。';

  @override
  String get settingsClearCompletedConfirm => '清除记录';

  @override
  String get settingsClearCompletedInProgress => '正在清除已完成的下载记录';

  @override
  String get settingsClearCompletedNone => '没有可清除的已完成下载记录。';

  @override
  String settingsClearCompletedSuccess(int count) {
    return '已清除的下载记录：$count。';
  }

  @override
  String settingsClearCompletedPartial(int cleared, int failed) {
    return '已清除：$cleared。无法清除：$failed。';
  }

  @override
  String get settingsClearCompletedError => '无法清除已完成的下载记录，请重试。';

  @override
  String get settingsPrivacySecuritySection => '隐私与安全';

  @override
  String get settingsDiagnosticsSubtitle =>
      '可选。与 Google Firebase 分享应用和设备信息、使用事件及崩溃详情。';

  @override
  String get settingsDiagnosticsUpdating => '正在更新诊断数据分享偏好';

  @override
  String get settingsDiagnosticsUpdateFailed => '无法更新诊断数据分享设置，请重试。';

  @override
  String get notificationPermissionTitle => '及时了解下载状态';

  @override
  String get notificationPermissionDescription =>
      'VidKit 可显示下载进度，并在文件完成或失败时通知你。你可以稍后在设置中更改此选项。';

  @override
  String get notificationPermissionNotNow => '暂不';

  @override
  String get notificationPermissionContinue => '继续';

  @override
  String get notificationPermissionDenied => '下载通知仍处于关闭状态。你可以稍后在系统设置中启用。';

  @override
  String get vaultLockedTitle => '安全保险箱已锁定';

  @override
  String get vaultLockedDescription => '请重新验证以继续，或离开安全保险箱。';

  @override
  String get vaultCurrentPinLabel => '当前 PIN';

  @override
  String get vaultUnlockAction => '解锁';

  @override
  String get vaultUseBiometricsAction => '使用生物识别';

  @override
  String get vaultRestoring => '正在恢复…';

  @override
  String vaultFileOptions(String filename) {
    return '$filename 的选项';
  }

  @override
  String get vaultPlaySecureAction => '安全播放';

  @override
  String get vaultRestoreAction => '恢复到媒体库';

  @override
  String vaultRestoreCollisionMessage(String filename) {
    return '名为“$filename”的文件已存在。要恢复为单独副本吗？';
  }

  @override
  String vaultFilesProtected(int count) {
    return '已加密 · 已保护 $count 个文件';
  }

  @override
  String get vaultSettingsTooltip => '保险箱设置';

  @override
  String get vaultSettingsAuthenticationTitle => '验证后打开保险箱设置';

  @override
  String get vaultAuthenticationTitle => '验证保险箱访问权限';

  @override
  String get vaultAuthenticateAction => '验证';

  @override
  String get vaultSettingsTitle => '安全设置';

  @override
  String get vaultSettingsLockedTitle => '保险箱设置已锁定';

  @override
  String get vaultLeaveSettingsAction => '离开保险箱设置';

  @override
  String get vaultPinManagementSection => 'PIN 管理';

  @override
  String get vaultChangePrimaryPinTitle => '更改主 PIN';

  @override
  String get vaultChangePrimaryPinSubtitle => '用于解锁您的私密文件';

  @override
  String get vaultSetDecoyPinTitle => '设置诱饵 PIN';

  @override
  String get vaultSetDecoyPinSubtitle => '被迫解锁时打开空保险箱';

  @override
  String get vaultBiometricsSection => '生物识别';

  @override
  String get vaultBiometricUnlockTitle => '使用指纹或面容解锁';

  @override
  String get vaultAuthenticatePinChangeTitle => '验证 PIN 更改';

  @override
  String get vaultNewPrimaryPinHint => '新 PIN（4 位）';

  @override
  String get vaultNewDecoyPinHint => '诱饵 PIN（4 位）';

  @override
  String get vaultPrimaryPinDescription => '此 PIN 用于打开包含您私密文件的安全保险箱。';

  @override
  String get vaultDecoyPinDescription =>
      '如果有人强迫您解锁，诱饵 PIN 会打开一个空保险箱。它必须与主 PIN 不同。';

  @override
  String get vaultPinUpdated => 'PIN 已更新。';

  @override
  String get vaultCredentialUpdateFailed => '无法保存 PIN。之前的 PIN 仍然有效。请重试。';

  @override
  String get vaultBiometricSupportUnavailable => '此设备不支持生物识别解锁。';

  @override
  String get vaultBiometricChecking => '正在检查生物识别可用性…';

  @override
  String get vaultBiometricEnableCancelled => '生物识别设置已取消。该选项仍处于关闭状态。';

  @override
  String get vaultBiometricEnableFailed => '无法更新生物识别解锁。请重试。';

  @override
  String get vaultPrimaryDecoyMatchError => '主 PIN 必须与诱饵 PIN 不同。';

  @override
  String get fakeVaultTitle => '我的视频';

  @override
  String get fakeVaultFlutterIntro => 'Flutter 基础';

  @override
  String get fakeVaultCookingBasics => '烹饪基础';

  @override
  String get fakeVaultMorningExercise => '晨练';

  @override
  String get playerBack => '返回';

  @override
  String get playerPictureInPicture => '画中画';

  @override
  String get playerMoreOptions => '更多播放选项';

  @override
  String get playerPrevious => '上一个视频';

  @override
  String get playerNext => '下一个视频';

  @override
  String get playerPlaybackPosition => '播放位置';

  @override
  String get playerPlaybackSpeed => '播放速度';

  @override
  String get playerLoading => '正在加载视频…';

  @override
  String get playerErrorTitle => '无法播放此视频';

  @override
  String get playerErrorDescription => '请检查文件或网络连接，然后重试。';

  @override
  String get playerRetry => '重试';

  @override
  String playerTrackPosition(int current, int total, String name) {
    return '$current/$total：$name';
  }

  @override
  String get playerMissingMediaTitle => '媒体已不可用';

  @override
  String get playerMissingMediaDescription => '此文件已不可用。返回播放列表将其移除，或选择其他文件。';

  @override
  String get playerReturnToPlaylist => '返回播放列表';

  @override
  String get playerPictureInPictureFailed => '画中画目前不可用。';

  @override
  String playerBrightness(int value) {
    return '亮度：$value%';
  }

  @override
  String playerVolume(int value) {
    return '音量：$value%';
  }

  @override
  String get batchMediaSheetLabel => '选择多个媒体项目进行下载';

  @override
  String batchMediaFound(int count) {
    return '找到 $count 个媒体项目';
  }

  @override
  String get batchSelectAll => '全选';

  @override
  String get batchDeselectAll => '取消全选';

  @override
  String get batchEmptyState => '此页面未找到媒体';

  @override
  String batchDownloadSelected(int count) {
    return '下载（$count）';
  }

  @override
  String get batchScanError => '无法扫描此页面。';

  @override
  String get batchScanRetry => '重试';

  @override
  String get batchScanClose => '关闭';

  @override
  String get batchScanStale => '扫描期间页面已更改，请重新扫描。';

  @override
  String get batchRescan => '重新扫描';

  @override
  String batchQueueQueued(int count) {
    return '已加入队列 $count 项。';
  }

  @override
  String batchQueueSummary(int accepted, int failed) {
    return '已加入队列 $accepted 项；$failed 项失败。';
  }

  @override
  String get batchQueueRetry => '重试失败项';

  @override
  String get batchViewProgress => '查看进度';

  @override
  String get batchDone => '完成';

  @override
  String get filesSearchAction => '搜索文件';

  @override
  String get filesSearchHint => '搜索媒体库文件...';

  @override
  String get filesSortTooltip => '排序文件';

  @override
  String get filesSortNewest => '最新优先';

  @override
  String get filesSortOldest => '最早优先';

  @override
  String get filesSortName => '名称 (A–Z)';

  @override
  String get filesSortSize => '最大优先';

  @override
  String get filesSelectAction => '多选';

  @override
  String get filesSelectAllAction => '全选';

  @override
  String filesSelectedCount(int count) {
    return '已选 $count 项';
  }

  @override
  String filesBulkDeleteTitle(int count) {
    return '删除 $count 个文件？';
  }

  @override
  String filesBulkDeleteConfirmation(int count) {
    return '这将从设备中永久删除所选的 $count 个文件。';
  }

  @override
  String filesBulkMoveTitle(int count) {
    return '将 $count 个文件移至保险箱？';
  }

  @override
  String filesBulkDeletedCount(int count) {
    return '已删除 $count 个文件。';
  }

  @override
  String filesBulkMovedCount(int count) {
    return '已将 $count 个文件移至保险箱。';
  }

  @override
  String get filesActionViewImage => '查看图片';

  @override
  String get downloadsConverting => '正在转换为 MP3…';

  @override
  String downloadsConvertingProgress(int progress) {
    return '正在转换为 MP3 ($progress%)…';
  }

  @override
  String get downloadsPublishing => '正在保存到设备…';

  @override
  String get downloadsClearCompletedAction => '清除已完成';

  @override
  String downloadsClearedCompletedMessage(int count) {
    return '已清除 $count 条已完成记录。';
  }

  @override
  String get deviceMediaAllAlbums => '全部视频';

  @override
  String get deviceMediaAlbumLabel => '相册';

  @override
  String get deviceMediaRefresh => '刷新';

  @override
  String get browserBookmarksSearchHint => '搜索书签...';

  @override
  String get browserBookmarksNoMatches => '没有匹配的书签。';

  @override
  String get browserStartPageBookmarkBlocked => '请先打开网页再保存书签。';

  @override
  String get settingsRateAppTitle => '评价 VidKit';

  @override
  String get settingsRateAppSubtitle => '在应用商店分享您的评价';

  @override
  String get downloadsNotificationDownloadingTitle => '正在下载视频';

  @override
  String downloadsNotificationProcessing(String title) {
    return '$title（处理中）';
  }

  @override
  String get downloadsStoragePermissionRequired => '需要存储权限才能保存到公共文件夹';

  @override
  String get downloadsNetworkInterrupted => '网络连接中断';

  @override
  String get downloadsInterruptedTapRetry => '已中断 — 点击重试';

  @override
  String get downloadsNotificationInterruptedTitle => '下载已中断';

  @override
  String downloadsNotificationInterruptedBody(String title) {
    return '“$title”尚未完成。点击重试。';
  }

  @override
  String downloadsCompletionError(String error) {
    return '无法完成下载：$error';
  }

  @override
  String downloadsInterruptedError(String error) {
    return '下载已中断：$error';
  }

  @override
  String get downloadsFileNotFoundError => '未找到已下载的文件';

  @override
  String downloadsPersistConversionError(String error) {
    return '无法保存转换状态：$error';
  }

  @override
  String get downloadsConversionFailed => '无法将下载的文件转换为 MP3';

  @override
  String downloadsPersistPublishError(String error) {
    return '无法保存文件状态：$error';
  }

  @override
  String downloadsVerifyFileError(String error) {
    return '无法验证已保存的文件：$error';
  }

  @override
  String downloadsPrepareDestinationError(String error) {
    return '无法准备保存位置：$error';
  }

  @override
  String downloadsSaveToDeviceError(String error) {
    return '无法将文件保存到设备存储：$error';
  }

  @override
  String downloadsPersistCompleteError(String error) {
    return '无法保存完成状态：$error';
  }

  @override
  String get downloadsNotificationCompletedTitle => '下载完成';

  @override
  String downloadsRecoverConversionError(String error) {
    return '无法恢复转换：$error';
  }

  @override
  String get downloadsSaveFailedTapRetry => '保存失败 — 点击重试';

  @override
  String get downloadsNotificationSaveFailedTitle => '无法保存下载文件';

  @override
  String downloadsDiscardError(String error) {
    return '无法取消下载：$error';
  }

  @override
  String get guideMockupBrowserTitle => 'VidKit 浏览器';

  @override
  String get guideMockupVideoSites => '视频网站';

  @override
  String get shieldsPanelTitle => 'VidKit 防护盾';

  @override
  String get shieldsGlobalSubtitle => '全局浏览器防护';

  @override
  String get shieldsStatusUp => '防护已开启';

  @override
  String get shieldsStatusDown => '防护已关闭';

  @override
  String get shieldsBlockedThisPage => '本页已拦截';

  @override
  String get shieldsBlockedTotal => '累计拦截';

  @override
  String get shieldsProtectionLevelLabel => '拦截模式';

  @override
  String get shieldsLevelStandard => '标准';

  @override
  String get shieldsLevelStandardDesc => '拦截常见广告、跟踪器和弹窗，同时保持大多数网站正常显示。';

  @override
  String get shieldsLevelAggressive => '强力';

  @override
  String get shieldsLevelAggressiveDesc => '增强第三方分析脚本拦截，并自动恢复反广告拦截导致的页面锁定滚动。';

  @override
  String get shieldsPopupsTitle => '拦截弹窗';

  @override
  String get shieldsPopupsDesc => '阻止此网站打开不需要的弹出窗口';

  @override
  String get shieldsTrackingParamsTitle => '清理跟踪参数';

  @override
  String get shieldsTrackingParamsDesc => '在加载前移除链接中的 utm_*、fbclid 和 gclid 参数';

  @override
  String get shieldsFingerprintTitle => '防指纹追踪与 GPC';

  @override
  String get shieldsFingerprintDesc => '发送 Global Privacy Control 信号并模糊画布与硬件指纹';

  @override
  String shieldsFilterListsStatus(int domains, int cosmetics) {
    return '$domains 个域名 · $cosmetics 条页面规则';
  }

  @override
  String get shieldsUpdateFiltersAction => '更新过滤规则';

  @override
  String get shieldsUpdateFiltersSuccess => '过滤规则已更新';

  @override
  String get shieldsUpdateFiltersFailed => '无法更新过滤规则';

  @override
  String get filesFilterImage => '图片';

  @override
  String get filesFilterImageName => '图片';

  @override
  String get downloadsOpenLibraryAction => '打开媒体库';

  @override
  String get settingsSaveLocationResetTooltip => '恢复默认文件夹';

  @override
  String get settingsSaveLocationResetSuccess => '已恢复默认保存位置';
}
