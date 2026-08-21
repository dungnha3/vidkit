import 'package:video_downloader_app/widgets/no_ads_button.dart';
import 'dart:io';

import 'package:video_downloader_app/features/downloads/device_media_screen.dart';
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/fake_vault_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/performance_service.dart';
import 'package:video_downloader_app/services/social_features_service.dart';
import 'package:video_downloader_app/services/thumbnail_service.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({super.key});

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  List<FileSystemEntity> _files = [];
  Map<String, String> _thumbnails = {};
  bool _loading = false;
  bool _hasVaultPin = false;
  String _filterType = 'all';

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  late final AdService _adService;

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _checkVaultPin();
    _adService = ref.read(adServiceProvider);
    _loadBannerAd();
  }

  void _loadBannerAd() {
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription)) return;

    _adService.loadBannerAd(
      adSize: AdSize.banner,
      onAdLoaded: (ad) {
        if (mounted) {
          setState(() {
            _bannerAd = ad as BannerAd;
            _isBannerAdLoaded = true;
          });
        }
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
      },
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _checkVaultPin() async {
    final has = await VaultService.hasPin();
    if (mounted) setState(() => _hasVaultPin = has);
  }

  Future<void> _loadFiles() async {
    // Request storage permission for Android 13+
    if (await Permission.videos.isDenied) {
      await Permission.videos.request();
    }

    setState(() => _loading = true);
    try {
      final appDir = await getExternalStorageDirectory();
      if (appDir == null) {
        setState(() {
          _files = [];
          _thumbnails = {};
        });
        return;
      }
      final all = appDir
          .listSync()
          .where((e) => e is File && e.existsSync() && e.statSync().size > 0)
          .toList();
      all.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );

      final thumbs = <String, String>{};
      for (final f in all) {
        final path = await ThumbnailService.getThumbnailPath(f.path);
        if (await File(path).exists()) {
          thumbs[f.path] = path;
        }
      }

      setState(() {
        _files = all;
        _thumbnails = thumbs;
      });
    } catch (_) {
      setState(() {
        _files = [];
        _thumbnails = {};
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _openSecureVault() async {
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Thư mục bảo mật là tính năng Pro — vui lòng nâng cấp hoặc xem quảng cáo để mở khóa',
          ),
        ),
      );
      return;
    }
    final pinCtrl = TextEditingController();
    final decoyCtrl = TextEditingController();
    final setupMode = !_hasVaultPin;
    final title = setupMode
        ? 'Thiết lập mã PIN Thư mục bảo mật'
        : 'Nhập mã PIN Bảo mật';
    final subtitle = setupMode
        ? 'Tạo mã PIN 4 chữ số để bảo vệ video riêng tư của bạn'
        : 'Nhập mã PIN để truy cập thư mục bảo mật';
    final access = VaultAccessController.instance;

    access.beginAuthenticationSurface();
    try {
      await showDialog(
        context: context,
        routeSettings: const RouteSettings(name: '/vault/auth'),
        builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.lock,
              color: setupMode
                  ? const Color(0xFF06B6D4)
                  : const Color(0xFFFF3B30),
            ),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                letterSpacing: 16,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                counterText: '',
                hintText: setupMode ? 'Mã PIN gốc' : 'Mã PIN',
                hintStyle: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 14,
                ),
              ),
            ),
            if (setupMode) ...[
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'PIN Giả lập (Decoy PIN) là mật khẩu phụ mở ra một thư mục rỗng để bảo vệ khi bị người khác cưỡng ép xem nội dung.',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: decoyCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  letterSpacing: 16,
                ),
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  counterText: '',
                  hintText: 'PIN Giả lập (mở khóa rỗng)',
                  hintStyle: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: setupMode
                  ? const Color(0xFF06B6D4)
                  : const Color(0xFFFF3B30),
            ),
            child: Text(setupMode ? 'Tạo' : 'Truy cập'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final pin = pinCtrl.text.trim();
              if (pin.length != 4) return;

              if (setupMode) {
                await VaultService.initializePin(pin);
                await access.authenticateWithPin(pin);
                final decoy = decoyCtrl.text.trim();
                if (decoy.length == 4 && decoy != pin) {
                  await VaultService.setDecoyPin(decoy);
                }
                setState(() => _hasVaultPin = true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mã PIN Thư mục bảo mật đã được tạo!'),
                      backgroundColor: Color(0xFF22C55E),
                    ),
                  );
                }
              } else {
                final securityService = VaultSecurityService.instance;
                if (securityService.isInLockout) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Thư mục bảo mật đang bị khóa. Vui lòng chờ: ${securityService.lockoutSecondsRemaining} giây',
                        ),
                        backgroundColor: const Color(0xFFF59E0B),
                      ),
                    );
                  }
                  return;
                }

                final authentication = await access.authenticatePin(pin);
                if (authentication == VaultPinAuthentication.decoy) {
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => FakeVaultScreen()),
                    );
                  }
                  return;
                }

                if (authentication == VaultPinAuthentication.real) {
                  if (context.mounted) {
                    Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pushNamed('/vault');
                  }
                } else {
                  if (context.mounted) {
                    if (securityService.shouldOfferEmergencyWipe) {
                      _showWipeConfirmationDialog();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Sai mã PIN! Số lần thử còn lại: ${securityService.remainingAttempts}',
                          ),
                          backgroundColor: const Color(0xFFEF4444),
                        ),
                      );
                    }
                  }
                }
              }
            },
          ),
        ],
        ),
      );
    } finally {
      access.endAuthenticationSurface();
    }
  }

  void _showWipeConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 8),
            Text(
              'Thư mục bảo mật đã bị khóa',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bạn đã vượt quá số lần thử PIN tối đa.',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Để bảo mật, bạn cần đợi thời gian khóa kết thúc, hoặc chọn XÓA SẠCH DỮ LIỆU trong Thư mục bảo mật để thiết lập lại mã PIN.',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (!await _authenticateEmergencyWipe()) return;
              final wiped = await VaultSecurityService.instance
                  .confirmEmergencyWipe();
              if (!wiped) return;
              await _checkVaultPin();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Dữ liệu Thư mục bảo mật đã được xóa sạch và thiết lập lại thành công.',
                    ),
                    backgroundColor: Color(0xFF22C55E),
                  ),
                );
              }
            },
            child: const Text('Xóa sạch dữ liệu Thư mục bảo mật'),
          ),
        ],
      ),
    );
  }

  Future<bool> _authenticateEmergencyWipe() async {
    return VaultAccessController.instance.authenticateForOperation(
      context,
      operation: VaultOperation.delete,
      allowDuringLockout: true,
      title: 'Xác thực xóa Vault',
      routeName: '/vault/wipe-auth',
    );
  }

  Future<void> _moveToVault(File file) async {
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Thư mục bảo mật là tính năng Pro — nâng cấp hoặc xem quảng cáo để mở khóa',
          ),
        ),
      );
      return;
    }
    final has = await VaultService.hasPin();
    if (!has) {
      if (mounted) {
        _openSecureVault();
      }
      return;
    }
    if (!await VaultAccessController.instance.authenticateForOperation(
      context,
      operation: VaultOperation.move,
      title: 'Xác thực di chuyển vào Vault',
      routeName: '/vault/move-auth',
    )) {
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFFF3B30)),
      ),
    );
    try {
      await VaultService.moveToVault(file);
      await _loadFiles();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Đã di chuyển tệp tin vào thư mục bảo mật thành công!',
            ),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi di chuyển vào Thư mục bảo mật: $e')),
        );
      }
    }
  }

  Future<void> _extractAudio(File file) async {
    final filename = file.uri.pathSegments.last;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đang trích xuất âm thanh từ $filename...')),
    );
    final outputPath = await AudioExtractor.extract(file.path);
    if (!mounted) return;
    if (outputPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã lưu âm thanh: ${outputPath.split('/').last}'),
          backgroundColor: const Color(0xFF22C55E),
        ),
      );
      _loadFiles();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trích xuất âm thanh thất bại'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _renameFile(File file) async {
    final controller = TextEditingController(text: file.uri.pathSegments.last);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Đổi tên tệp tin',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Tên tệp tin mới...',
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
            ),
            child: const Text('Đổi tên'),
            onPressed: () {
              try {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  final newPath = '${file.parent.path}/$newName';
                  file.renameSync(newPath);
                  _loadFiles();
                }
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Lỗi đổi tên: $e')));
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _deleteFile(File file) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xóa tệp tin', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Bạn có chắc chắn muốn xóa vĩnh viễn tệp tin này không?',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
            onPressed: () {
              try {
                file.deleteSync();
                _loadFiles();
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Lỗi xóa tệp: $e')));
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  bool _isVideo(File f) {
    final ext = f.path.split('.').last.toLowerCase();
    return [
      'mp4',
      'mkv',
      'avi',
      'mov',
      'flv',
      'wmv',
      'webm',
      'm4v',
    ].contains(ext);
  }

  bool _isAudio(File f) {
    final ext = f.path.split('.').last.toLowerCase();
    return ['mp3', 'm4a', 'wav', 'aac', 'flac', 'ogg', 'wma'].contains(ext);
  }

  @override
  Widget build(BuildContext context) {
    final filteredFiles = _files.where((file) {
      if (file is! File) return false;
      if (_filterType == 'video') return _isVideo(file);
      if (_filterType == 'audio') return _isAudio(file);
      return true;
    }).toList();
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Thư viện',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _openSecureVault,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.lock_outline,
                            color: Colors.white60,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.filter_list,
                            color: Colors.white60,
                            size: 20,
                          ),
                        ),
                        color: const Color(0xFF1E293B),
                        offset: const Offset(0, 48),
                        onSelected: (value) {
                          setState(() {
                            _filterType = value;
                          });
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'all',
                            child: Text(
                              'Tất cả',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'video',
                            child: Text(
                              'Video',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'audio',
                            child: Text(
                              'Âm thanh (MP3)',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.menu,
                            color: Colors.white60,
                            size: 20,
                          ),
                        ),
                        color: const Color(0xFF1E293B),
                        offset: const Offset(0, 48),
                        onSelected: (value) {
                          if (value == 'device_media') {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const DeviceMediaScreen(),
                              ),
                            );
                          } else if (value == 'playlists') {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PlaylistScreen(),
                              ),
                            );
                          } else if (value == 'settings') {
                            Navigator.pushNamed(context, '/settings');
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'playlists',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.queue_music,
                                  color: Colors.white70,
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Danh sách phát',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'device_media',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.perm_media,
                                  color: Colors.white70,
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Video trên thiết bị',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'settings',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.settings,
                                  color: Colors.white70,
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Cài đặt',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const NoAdsButton(),
                ],
              ),
            ),

            // Content
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFA9BBFF),
                      ),
                    )
                  : filteredFiles.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.video_library_outlined,
                            size: 64,
                            color: Colors.white24,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Chưa có tệp tin video nào',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00B074),
                                  foregroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                  elevation: 2,
                                ),
                                onPressed: () {
                                  Navigator.of(context).pushNamedAndRemoveUntil(
                                    '/',
                                    (route) => false,
                                  );
                                },
                                icon: const Icon(Icons.public, size: 18),
                                label: const Text(
                                  'Duyệt Web & Tải Video Ngay',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: _loadFiles,
                                icon: const Icon(
                                  Icons.refresh,
                                  color: Colors.white60,
                                ),
                                tooltip: 'Làm mới',
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 100),
                      itemCount: filteredFiles.length,
                      itemBuilder: (context, index) {
                        final file = filteredFiles[index] as File;
                        final filename = file.uri.pathSegments.last;
                        final size = file.existsSync()
                            ? _formatSize(file.lengthSync())
                            : '0 B';
                        final isVideo = _isVideo(file);
                        final isAudio = _isAudio(file);
                        final thumbnail = _thumbnails[file.path];

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 4,
                          ),
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: thumbnail != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LazyLoadImage(
                                      imageUrl: thumbnail,
                                      fit: BoxFit.cover,
                                      placeholder: Container(
                                        color: Colors.white10,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    isVideo
                                        ? Icons.video_library
                                        : (isAudio
                                              ? Icons.music_note
                                              : Icons.insert_drive_file),
                                    color: Colors.white54,
                                  ),
                          ),
                          title: Text(
                            filename,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            size,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.more_vert,
                              color: Colors.white54,
                            ),
                            onPressed: () => _showFileDetailBottomSheet(
                              context,
                              file,
                              thumbnail,
                            ),
                          ),
                          onTap: () {
                            if (isVideo || isAudio) {
                              Navigator.pushNamed(
                                context,
                                '/player',
                                arguments: {
                                  'filePath': file.path,
                                  'title': filename,
                                },
                              );
                            } else {
                              _showFileDetailBottomSheet(
                                context,
                                file,
                                thumbnail,
                              );
                            }
                          },
                        );
                      },
                    ),
            ),
            // Banner Ads
            if (FeatureGate.showAds(ref.watch(subscriptionProvider)) &&
                _isBannerAdLoaded &&
                _bannerAd != null)
              Container(
                alignment: Alignment.center,
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
          ],
        ),
      ),
    );
  }

  void _showFileDetailBottomSheet(
    BuildContext context,
    File file,
    String? thumbnailPath,
  ) {
    final filename = file.uri.pathSegments.last;
    final sizeBytes = file.existsSync() ? file.lengthSync() : 0;
    final sizeString = _formatSize(sizeBytes);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A), // Slate 900
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ), // Bo góc 30px thời thượng
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(ctx).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thanh kéo
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // File preview header
              Row(
                children: [
                  Container(
                    width: 76,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: thumbnailPath != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(thumbnailPath),
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(
                            Icons.video_library,
                            color: Colors.white54,
                            size: 24,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          filename,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Manrope',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sizeString,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontFamily: 'Manrope',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.white10, height: 32),

              // Nút 1: Phát Video
              _buildBottomSheetActionTile(
                icon: Icons.play_arrow_rounded,
                title: 'Phát video',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PlayerScreen(filePath: file.path, title: filename),
                    ),
                  );
                },
              ),

              // Nút 2: Trích xuất âm thanh
              _buildBottomSheetActionTile(
                icon: Icons.music_note_rounded,
                title: 'Trích xuất âm thanh (M4A)',
                onTap: () {
                  Navigator.pop(ctx);
                  _extractAudio(file);
                },
              ),

              // Nút 3: Di chuyển vào Thư mục bảo mật
              _buildBottomSheetActionTile(
                icon: Icons.lock_outline_rounded,
                title: 'Di chuyển vào thư mục bảo mật',
                onTap: () {
                  Navigator.pop(ctx);
                  _moveToVault(file);
                },
              ),

              // Nút 4: Đổi tên tệp
              _buildBottomSheetActionTile(
                icon: Icons.edit_outlined,
                title: 'Đổi tên tệp',
                onTap: () {
                  Navigator.pop(ctx);
                  _renameFile(file);
                },
              ),

              // Nút 5: Chia sẻ tệp
              _buildBottomSheetActionTile(
                icon: Icons.share_outlined,
                title: 'Chia sẻ tệp',
                onTap: () {
                  Navigator.pop(ctx);
                  _shareFileDirect(file);
                },
              ),

              // Nút 6: Xóa tệp (màu đỏ cảnh báo)
              _buildBottomSheetActionTile(
                icon: Icons.delete_outline_rounded,
                title: 'Xóa tệp',
                isDestructive: true,
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteFile(file);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomSheetActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? const Color(0xFFEF4444) : Colors.white70;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: isDestructive ? FontWeight.bold : FontWeight.normal,
          fontFamily: 'Manrope',
        ),
      ),
      onTap: onTap,
    );
  }

  Future<void> _shareFileDirect(File file) async {
    final title = file.path.split(Platform.pathSeparator).last;
    await SocialFeaturesService.instance.showShareSheet(
      context,
      filePath: file.path,
      title: title,
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    var size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }
}
