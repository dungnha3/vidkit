import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_downloader_app/core/providers/theme_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/features/settings/backend_status_screen.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/widgets/feedback_dialog.dart';
import 'package:video_downloader_app/widgets/flat_ui.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';
  String _saveLocation = '';
  double _storageUsedMb = 0;
  double _vaultStorageUsedMb = 0;
  double _cacheStorageUsedMb = 0;
  int _downloadFilesCount = 0;
  int _vaultFilesCount = 0;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _loadSaveLocation();
    _calculateStorageUsed();
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
    });
  }

  Future<void> _loadSaveLocation() async {
    final customPath = await SettingsService.getCustomDownloadDir();
    if (customPath != null) {
      setState(() {
        _saveLocation = customPath;
      });
      return;
    }

    Directory dir;
    if (Platform.isAndroid) {
      final extDir = await getExternalStorageDirectory();
      dir = Directory('${extDir!.path}/Downloads');
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    setState(() {
      _saveLocation = dir.path;
    });
  }

  Future<void> _calculateStorageUsed() async {
    try {
      Directory downloadDir;
      if (Platform.isAndroid) {
        final extDir = await getExternalStorageDirectory();
        downloadDir = Directory('${extDir!.path}/Downloads');
      } else {
        downloadDir = await getApplicationDocumentsDirectory();
      }

      double downloadBytes = 0;
      var downloadFilesCount = 0;
      if (await downloadDir.exists()) {
        await for (final entity in downloadDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            downloadBytes += await entity.length();
            downloadFilesCount++;
          }
        }
      }

      final docDir = await getApplicationDocumentsDirectory();
      final vaultDir = Directory('${docDir.path}/.vault_files');
      double vaultBytes = 0;
      var vaultFilesCount = 0;
      if (await vaultDir.exists()) {
        await for (final entity in vaultDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            vaultBytes += await entity.length();
            vaultFilesCount++;
          }
        }
      }

      final tempDir = await getTemporaryDirectory();
      double tempBytes = 0;
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            tempBytes += await entity.length();
          }
        }
      }

      setState(() {
        _storageUsedMb = downloadBytes / 1024 / 1024;
        _vaultStorageUsedMb = vaultBytes / 1024 / 1024;
        _cacheStorageUsedMb = tempBytes / 1024 / 1024;
        _downloadFilesCount = downloadFilesCount;
        _vaultFilesCount = vaultFilesCount;
      });
    } catch (e, st) { debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st'); }
  }

  Future<void> _clearCache() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B30))),
    );
    try {
      // Clear app temp directory
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        tempDir.deleteSync(recursive: true);
      }
      await _calculateStorageUsed();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã dọn dẹp cache trình duyệt thành công!'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi dọn dẹp: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subscription = ref.watch(subscriptionProvider);
    final chameleonMode = ref.watch(chameleonModeProvider);
    final clipboardSniffing = ref.watch(clipboardSniffingProvider);
    final adBlockerEnabled = ref.watch(adBlockerEnabledProvider);
    final analyticsEnabled = ref.watch(analyticsEnabledProvider);
    
    // New providers linking
    final recentSitesEnabled = ref.watch(recentSitesEnabledProvider);
    final wifiOnlyDownload = ref.watch(wifiOnlyDownloadProvider);
    final saveToGallery = ref.watch(saveToGalleryProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Cài đặt',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white, letterSpacing: -0.5),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        children: [
          // 1. Giao diện Section
          _buildSectionHeader('Giao diện'),
          _buildThemeSelector(),
          _buildSettingTile(
            icon: Icons.language_outlined,
            iconColor: const Color(0xFF6B7280),
            title: AppLocalizations.of(context)!.settingsLanguage,
            subtitle: ref.watch(localeProvider).languageCode == 'vi' 
                ? 'Tiếng Việt'
                : ref.watch(localeProvider).languageCode == 'en'
                    ? 'English'
                    : ref.watch(localeProvider).languageCode == 'es'
                        ? 'Español'
                        : ref.watch(localeProvider).languageCode == 'zh'
                            ? '中文 (Chinese)'
                            : 'हिन्दी (Hindi)',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              showModalBottomSheet(
                context: context,
                builder: (ctx) {
                  return Container(
                    color: Theme.of(ctx).scaffoldBackgroundColor,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          title: const Text('Tiếng Việt'),
                          onTap: () {
                            ref.read(localeProvider.notifier).setLocale(const Locale('vi'));
                            Navigator.pop(ctx);
                          },
                        ),
                        ListTile(
                          title: const Text('English'),
                          onTap: () {
                            ref.read(localeProvider.notifier).setLocale(const Locale('en'));
                            Navigator.pop(ctx);
                          },
                        ),
                        ListTile(
                          title: const Text('Español (Spanish)'),
                          onTap: () {
                            ref.read(localeProvider.notifier).setLocale(const Locale('es'));
                            Navigator.pop(ctx);
                          },
                        ),
                        ListTile(
                          title: const Text('中文 (Chinese)'),
                          onTap: () {
                            ref.read(localeProvider.notifier).setLocale(const Locale('zh'));
                            Navigator.pop(ctx);
                          },
                        ),
                        ListTile(
                          title: const Text('हिन्दी (Hindi)'),
                          onTap: () {
                            ref.read(localeProvider.notifier).setLocale(const Locale('hi'));
                            Navigator.pop(ctx);
                          },
                        ),
                      ],
                    ),
                  );
                }
              );
            },
          ),
          const SizedBox(height: 24),

          // Pro Subscription Section
          _buildSectionHeader('Gói tài khoản Pro'),
          _buildSubscriptionCard(subscription, context),
          const SizedBox(height: 24),

          // 2. Trình duyệt Section
          _buildSectionHeader('Trình duyệt'),
          _buildSettingTile(
            icon: Icons.content_paste_search,
            iconColor: const Color(0xFF10B981),
            title: 'Phát hiện từ bộ nhớ tạm',
            subtitle: '',
            trailing: FlatToggle(
              value: clipboardSniffing,
              onChanged: (value) {
                ref.read(clipboardSniffingProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.block,
            iconColor: const Color(0xFFEF4444),
            title: 'Chặn quảng cáo',
            subtitle: '',
            trailing: FlatToggle(
              value: adBlockerEnabled,
              onChanged: (value) {
                ref.read(adBlockerEnabledProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.history_toggle_off,
            iconColor: const Color(0xFF06B6D4),
            title: 'Trang web gần đây',
            subtitle: '',
            trailing: FlatToggle(
              value: recentSitesEnabled,
              onChanged: (value) {
                ref.read(recentSitesEnabledProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.search,
            iconColor: const Color(0xFF8B5CF6),
            title: 'Công cụ tìm kiếm',
            subtitle: 'Google',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.delete_outline,
            iconColor: const Color(0xFFF59E0B),
            title: 'Xóa cache',
            subtitle: 'Giải phóng dữ liệu tạm',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: _confirmClearCache,
          ),
          _buildSettingTile(
            icon: Icons.history_rounded,
            iconColor: const Color(0xFFEF4444),
            title: 'Xóa lịch sử duyệt web',
            subtitle: 'Không thể hoàn tác',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              ref.read(historyProvider.notifier).clear();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã xóa lịch sử duyệt web thành công!'), backgroundColor: Color(0xFF22C55E)),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.cookie_outlined,
            iconColor: const Color(0xFF3B82F6),
            title: 'Xóa cookie',
            subtitle: 'Bạn có thể cần đăng nhập lại',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () async {
              await CookieManager.instance().deleteAllCookies();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã dọn dẹp cookie trình duyệt thành công!'), backgroundColor: Color(0xFF22C55E)),
                );
              }
            },
          ),
          const SizedBox(height: 24),

          // 3. Tải xuống Section
          _buildSectionHeader('Tải xuống'),
          _buildSettingTile(
            icon: Icons.folder_open,
            iconColor: const Color(0xFF06B6D4),
            title: 'Vị trí lưu tệp',
            subtitle: _saveLocation.isEmpty ? 'Đang tải...' : _saveLocation,
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () async {
              final selectedPath = await FilePicker.platform.getDirectoryPath();
              if (selectedPath != null) {
                await SettingsService.setCustomDownloadDir(selectedPath);
                await _loadSaveLocation();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Đã đổi vị trí lưu sang: $selectedPath'),
                      backgroundColor: const Color(0xFF22C55E),
                    ),
                  );
                }
              }
            },
          ),
          _buildSettingTile(
            icon: Icons.wifi,
            iconColor: const Color(0xFF3B82F6),
            title: 'Chỉ tải bằng Wi‑Fi',
            subtitle: '',
            trailing: FlatToggle(
              value: wifiOnlyDownload,
              onChanged: (value) {
                ref.read(wifiOnlyDownloadProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.photo_library_outlined,
            iconColor: const Color(0xFF10B981),
            title: 'Lưu vào thư viện thiết bị',
            subtitle: '',
            trailing: FlatToggle(
              value: saveToGallery,
              onChanged: (value) {
                ref.read(saveToGalleryProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.battery_saver,
            iconColor: const Color(0xFFF59E0B),
            title: 'Tải nền',
            subtitle: 'Tối ưu pin cho tệp lớn',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () async {
              await Permission.ignoreBatteryOptimizations.request();
            },
          ),
          _buildStorageCard(context),
          _buildSettingTile(
            icon: Icons.refresh_rounded,
            iconColor: const Color(0xFF10B981),
            title: 'Tải lại tất cả tác vụ lỗi',
            subtitle: 'Đưa các video tải lỗi vào lại hàng chờ',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              ref.read(downloadsListProvider.notifier).retryAllFailed();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã đưa tất cả video lỗi vào lại hàng chờ tải.'), backgroundColor: Color(0xFF22C55E)),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.clear_all_rounded,
            iconColor: const Color(0xFFFF3B30),
            title: 'Xóa lịch sử tải hoàn thành',
            subtitle: 'Dọn sạch danh sách video đã tải xong',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              ref.read(downloadsListProvider.notifier).clearCompleted();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã dọn dẹp danh sách tải xuống hoàn thành.'), backgroundColor: Color(0xFF22C55E)),
              );
            },
          ),
          const SizedBox(height: 24),

          // 4. Bảo mật & hỗ trợ Section
          _buildSectionHeader('Bảo mật & hỗ trợ'),
          _buildSettingTile(
            icon: Icons.lock,
            iconColor: const Color(0xFFFF3B30),
            title: 'Thư mục bảo mật',
            subtitle: 'Tệp mã hóa, chỉ có trên thiết bị',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              if (FeatureGate.canUseVault(subscription)) {
                Navigator.of(context).pushNamed('/vault');
              } else {
                _showProFeatureDialog('Thư mục bảo mật');
              }
            },
          ),
          _buildSettingTile(
            icon: Icons.visibility_off,
            iconColor: const Color(0xFF06B6D4),
            title: 'Chế độ ngụy trang',
            subtitle: '',
            trailing: FlatToggle(
              value: chameleonMode,
              onChanged: (value) {
                ref.read(chameleonModeProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.help_outline,
            iconColor: const Color(0xFF3B82F6),
            title: 'Cách tải video',
            subtitle: 'Duyệt web, phát video và lưu tệp',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () => Navigator.of(context).pushNamed('/help'),
          ),
          _buildSettingTile(
            icon: Icons.chat_bubble_outline,
            iconColor: const Color(0xFF10B981),
            title: 'Gửi phản hồi',
            subtitle: 'Cho chúng tôi biết trải nghiệm của bạn',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () => FeedbackDialog.show(context),
          ),
          _buildSettingTile(
            icon: Icons.analytics_outlined,
            iconColor: const Color(0xFF8B5CF6),
            title: 'Chia sẻ dữ liệu chẩn đoán',
            subtitle: '',
            trailing: FlatToggle(
              value: analyticsEnabled,
              onChanged: (value) {
                ref.read(analyticsEnabledProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.dns_outlined,
            iconColor: const Color(0xFF8B5CF6),
            title: 'Trạng thái hệ thống',
            subtitle: 'Kiểm tra kết nối và máy chủ trích xuất',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const BackendStatusScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader('Thông tin'),
          _buildSettingTile(
            icon: Icons.info,
            iconColor: const Color(0xFF06B6D4),
            title: 'Phiên bản ứng dụng',
            subtitle: _appVersion.isEmpty ? 'Đang tải...' : _appVersion,
            trailing: null,
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.privacy_tip,
            iconColor: const Color(0xFF6B7280),
            title: 'Chính sách bảo mật',
            subtitle: 'Đọc cam kết bảo vệ dữ liệu',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF1E293B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text(
                    'Chính sách bảo mật & Quyền riêng tư',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  content: const SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cam kết chung',
                            style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Chúng tôi không yêu cầu tài khoản và không bán dữ liệu cá nhân. Một số dữ liệu kỹ thuật ẩn danh có thể được xử lý bởi các dịch vụ bên thứ ba để cải thiện độ ổn định, phục vụ quảng cáo và xử lý thanh toán.',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '1. Dữ liệu lưu trên thiết bị',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Mọi lịch sử duyệt web, danh mục ưa thích (Bookmarks), tệp tin đã tải xuống và các khóa mật mã hoàn toàn được lưu trữ cục bộ trên thiết bị của bạn.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '2. Thư mục bảo mật & Không khôi phục mật khẩu trực tuyến',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Khóa giải mã AES-256 được bảo mật bởi Android Keystore/iOS Keychain. Ứng dụng không lưu mật khẩu trên máy chủ, do đó không hỗ trợ khôi phục mật khẩu trực tuyến để bảo vệ tính riêng tư tuyệt đối.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '3. Dữ liệu gửi tới backend khi tải',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Khi bạn bắt đầu phân tích liên kết tải xuống, địa chỉ URL của video sẽ được gửi tới máy chủ trích xuất (backend) để phân tích định dạng (.mp4, .m3u8). Máy chủ không lưu trữ tệp video của bạn.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '4. Analytics & Báo cáo lỗi (Crash Reports)',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Ứng dụng sử dụng Firebase Analytics và Crashlytics để thu thập thông số hiệu năng và ghi nhận báo cáo crash ẩn danh nhằm sửa lỗi phần mềm.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '5. Quảng cáo & Subscription',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Google AdMob hiển thị quảng cáo cho tài khoản Free và sử dụng mã định danh quảng cáo ẩn danh. RevenueCat được tích hợp để đồng bộ và quản lý hóa đơn mua gói VIP/Pro.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '6. Quyền kiểm soát của người dùng',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Bạn có quyền bật hoặc tắt tính năng chia sẻ dữ liệu chẩn đoán và báo cáo lỗi bất kỳ lúc nào thông qua công tắc tương ứng trong phần Cài đặt này.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                          SizedBox(height: 12),
                          Text(
                            '7. Liên hệ hỗ trợ',
                            style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Mọi ý kiến đóng góp hoặc yêu cầu giải đáp thắc mắc bảo mật, vui lòng liên hệ với đội ngũ kỹ thuật thông qua mục "Gửi phản hồi" trong Cài đặt.',
                            style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Đóng', style: TextStyle(color: Color(0xFF06B6D4))),
                    ),
                  ],
                ),
              );
            },
          ),

          _buildSettingTile(
            icon: Icons.help_outline,
            iconColor: const Color(0xFFF59E0B),
            title: 'Cách tải về (Hướng dẫn)',
            subtitle: 'Xem hướng dẫn các bước tải video',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const OnboardingScreen(isTutorialOnly: true),
                ),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.code,
            iconColor: const Color(0xFF6B7280),
            title: 'Giấy phép mã nguồn mở',
            subtitle: 'Xem thư viện bên thứ ba',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: 'VideoDowload',
                applicationVersion: _appVersion,
              );
            },
          ),


          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard(dynamic subscription, BuildContext context) {
    final isPro = subscription.isPro;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPro 
              ? [const Color(0xFFF59E0B), const Color(0xFFD97706)]
              : [const Color(0xFF8B5CF6), const Color(0xFF06B6D4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isPro ? const Color(0xFFF59E0B) : const Color(0xFF06B6D4)).withValues(alpha: 0.2),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isPro ? null : () => Navigator.of(context).pushNamed('/subscription'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPro ? Icons.workspace_premium : Icons.star,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPro ? 'Thành viên PRO' : 'Nâng cấp bản PRO',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isPro 
                              ? 'Bạn đang sở hữu mọi tính năng cao cấp'
                              : 'Mở khóa tải 4K, tốc độ x8 và chặn quảng cáo',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isPro)
                    const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return FlatLabel(text: title);
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget? trailing,
    required VoidCallback? onTap,
  }) {
    // Simplify for Figma UI
    var rightWidget = trailing;
    if (trailing == null && onTap != null) {
      rightWidget = const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white24);
    }
    
    // Ignore iconColor and subtitle per Figma
    return FlatSetting(
      icon: icon,
      label: title,
      right: rightWidget,
      onTap: onTap,
    );
  }

  void _showProFeatureDialog(String featureName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1.5,
          ),
        ),
        title: Row(
          children: [
            const Icon(Icons.star, color: Color(0xFFF59E0B), size: 28),
            const SizedBox(width: 12),
            Text(
              featureName,
              style: const TextStyle(color: Colors.white, fontSize: 20),
            ),
          ],
        ),
        content: const Text(
          'Đây là tính năng PRO. Vui lòng nâng cấp tài khoản để sử dụng không giới hạn mọi tính năng đặc quyền.',
          style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Để sau', style: TextStyle(color: Color(0xFF6B7280))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/subscription');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Nâng cấp', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageCard(BuildContext context) {
    final totalAppMb = _storageUsedMb + _vaultStorageUsedMb + _cacheStorageUsedMb;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Lưu trữ ứng dụng',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(
                'Tổng: ${_formatSize(totalAppMb)}',
                style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStorageBreakdownRow(
            title: 'Tải về công khai',
            sizeText: _formatSize(_storageUsedMb),
            subtitle: '$_downloadFilesCount tệp tin',
            color: const Color(0xFF06B6D4),
          ),
          const Divider(color: Colors.white10, height: 16),
          _buildStorageBreakdownRow(
            title: 'Thư mục bảo mật',
            sizeText: _formatSize(_vaultStorageUsedMb),
            subtitle: '$_vaultFilesCount tệp tin',
            color: const Color(0xFF10B981),
          ),
          const Divider(color: Colors.white10, height: 16),
          _buildStorageBreakdownRow(
            title: 'Tệp tạm / cache',
            sizeText: _formatSize(_cacheStorageUsedMb),
            subtitle: 'Cookies, dữ liệu WebView, ảnh đệm',
            color: const Color(0xFFF59E0B),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.delete_sweep, color: Colors.white, size: 18),
              label: const Text('Dọn dẹp tệp tạm / cache', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.1),
                side: const BorderSide(color: Color(0xFFEF4444)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _confirmClearCache,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageBreakdownRow({
    required String title,
    required String sizeText,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 11)),
            ],
          ),
        ),
        Text(
          sizeText,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatSize(double mb) {
    if (mb < 1.0) {
      return '${(mb * 1024).toStringAsFixed(0)} KB';
    } else if (mb < 1024.0) {
      return '${mb.toStringAsFixed(1)} MB';
    } else {
      return '${(mb / 1024).toStringAsFixed(2)} GB';
    }
  }

  Future<void> _confirmClearCache() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Dọn dẹp cache', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text(
          'Bạn có chắc chắn muốn dọn dẹp cache trình duyệt? Việc này sẽ xóa toàn bộ cookie, tệp tạm thời và giúp giải phóng dung lượng bộ nhớ thiết bị.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _clearCache();
            },
            child: const Text('Đồng ý dọn', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector() {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Giao diện',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tự động theo chế độ của thiết bị',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? const Color(0xFF717182) : Colors.black45,
                    ),
                  ),
                ],
              ),
              Text(
                themeMode == ThemeMode.system
                    ? 'Theo máy'
                    : themeMode == ThemeMode.light
                        ? 'Sáng'
                        : 'Tối',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildThemeOptionButton(
                  value: ThemeMode.system,
                  label: 'Theo máy',
                  icon: Icons.brightness_auto_outlined,
                  isSelected: themeMode == ThemeMode.system,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOptionButton(
                  value: ThemeMode.light,
                  label: 'Sáng',
                  icon: Icons.light_mode_outlined,
                  isSelected: themeMode == ThemeMode.light,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOptionButton(
                  value: ThemeMode.dark,
                  label: 'Tối',
                  icon: Icons.dark_mode_outlined,
                  isSelected: themeMode == ThemeMode.dark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOptionButton({
    required ThemeMode value,
    required String label,
    required IconData icon,
    required bool isSelected,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: () {
        ref.read(themeModeProvider.notifier).setMode(value);
      },
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? const Color(0xFF1B2230) : primaryColor.withValues(alpha: 0.08))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected 
                ? primaryColor 
                : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? primaryColor : (isDark ? const Color(0xFF717182) : Colors.black54),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isSelected ? primaryColor : (isDark ? const Color(0xFF717182) : Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
