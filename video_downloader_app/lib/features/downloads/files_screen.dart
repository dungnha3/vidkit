import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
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
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/services/media_file_type.dart';

part 'file_actions.dart';

class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({
    super.key,
    this.loadDirectories,
    this.thumbnailPathFor,
    this.hasVaultPin,
    this.setupVault,
    this.openVault,
    this.checkVaultBiometricSupport,
    this.authenticateVaultBiometric,
    this.initializeVaultPin,
    this.authenticateVaultPin,
    this.hasVaultFile,
    this.authenticateVaultMove,
    this.moveToVault,
    this.extractAudio,
  });

  final Future<List<Directory>> Function()? loadDirectories;
  final Future<String?> Function(String)? thumbnailPathFor;
  final Future<bool> Function()? hasVaultPin;
  final Future<void> Function({required String primaryPin, String? decoyPin})? setupVault;
  final Future<void> Function()? openVault;
  final Future<dynamic> Function()? checkVaultBiometricSupport;
  final Future<dynamic> Function()? authenticateVaultBiometric;
  final Future<void> Function(String)? initializeVaultPin;
  final Future<bool> Function(String)? authenticateVaultPin;
  final Future<bool> Function(dynamic)? hasVaultFile;
  final Future<bool> Function(File)? authenticateVaultMove;
  final Future<void> Function(File)? moveToVault;
  final Future<void> Function(File)? extractAudio;

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  List<FileSystemEntity> _files = [];
  Map<String, String> _thumbnails = {};
  bool _loading = false;
  String? _loadError;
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
      owner: 'FilesScreen',
      adSize: AdSize.banner,
      onAdLoaded: (ad, _) {
        if (mounted) {
          setState(() {
            _bannerAd = ad;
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
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      if (widget.loadDirectories == null) {
        if (await Permission.videos.isDenied) {
          await Permission.videos.request();
        }
      }

      List<Directory> dirs = [];
      if (widget.loadDirectories != null) {
        dirs = await widget.loadDirectories!();
      } else {
        final appDir = await getExternalStorageDirectory();
        if (appDir != null) dirs.add(appDir);
      }
      
      final all = <FileSystemEntity>[];
      for (final dir in dirs) {
        all.addAll(
          dir.listSync().where((e) => e is File && e.existsSync() && e.statSync().size > 0)
        );
      }
      all.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );

      final thumbs = <String, String>{};
      for (final f in all) {
        final path = widget.thumbnailPathFor != null ? await widget.thumbnailPathFor!(f.path) : await ThumbnailService.getThumbnailPath(f.path);
        if (path != null && await File(path).exists()) {
          thumbs[f.path] = path;
        }
      }

      if (mounted) {
        setState(() {
          _files = all;
          _thumbnails = thumbs;
        });
      }
    } catch (e) {
      debugPrint('Load files error: $e');
      if (mounted) {
        setState(() {
          _files = [];
          _thumbnails = {};
          _loadError = "Couldn't load your downloaded files.";
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
                    hintStyle: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                    ),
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
          SnackBar(content: Text(AppLocalizations.of(context)!.fileMoveFailed)),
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
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(context)!.fileRenameFailed,
                    ),
                  ),
                );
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
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(context)!.fileDeleteFailed,
                    ),
                  ),
                );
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

  void _addToPlaylist(File file) {
    // ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to playlist')));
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Library',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${filteredFiles.length} videos saved',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          color: Color(0xFF6B7690),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: _openSecureVault,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_outline,
                            color: Color(0xFF111827),
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        key: const ValueKey('library-filter-button'),
                        icon: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.sort,
                            color: Color(0xFF111827),
                            size: 16,
                          ),
                        ),
                        onSelected: (val) => setState(() => _filterType = val),
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            key: ValueKey('library-filter-all'),
                            value: 'all',
                            child: Text('All'),
                          ),
                          const PopupMenuItem(
                            key: ValueKey('library-filter-video'),
                            value: 'video',
                            child: Text('Video'),
                          ),
                          const PopupMenuItem(
                            key: ValueKey('library-filter-audio'),
                            value: 'audio',
                            child: Text('Audio'),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, '/settings');
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.menu,
                            color: Color(0xFF111827),
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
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
                  : _loadError != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_loadError!, style: const TextStyle(color: Colors.red, fontSize: 16)),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadFiles,
                            child: const Text('Retry'),
                          ),
                        ],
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
                          Text(
                            _filterType == 'audio'
                                ? 'No Audio files match this filter.'
                                : _filterType == 'video'
                                    ? 'No Video files match this filter.'
                                    : 'No downloaded files yet',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_filterType != 'all')
                            ElevatedButton(
                              onPressed: () => setState(() => _filterType = 'all'),
                              child: const Text('Show all files'),
                            )
                          else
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
                  : GridView.builder(
                      padding: const EdgeInsets.all(16).copyWith(bottom: 100),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 3 / 4,
                          ),
                      itemCount: filteredFiles.length,
                      itemBuilder: (context, index) {
                        final file = filteredFiles[index] as File;
                        final filename = file.uri.pathSegments.last;
                        final isVideo = _isVideo(file);
                        final isAudio = _isAudio(file);
                        final thumbnail = _thumbnails[file.path];

                        return GestureDetector(
                          onTap: () async {
                            if (isVideo || isAudio) {
                              if (!await file.exists()) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('File not found'),
                                    ),
                                  );
                                }
                                return;
                              }
                              if (!context.mounted) return;
                              await Navigator.of(
                                context,
                                rootNavigator: true,
                              ).pushNamed(
                                '/player',
                                arguments: {
                                  'filePath': file.path,
                                  'title': filename,
                                },
                              );
                            } else {
                              _showFileDetailBottomSheet(context, file);
                            }
                          },
                          onLongPress: () =>
                              _showFileDetailBottomSheet(context, file),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (thumbnail != null)
                                  LazyLoadImage(
                                    imageUrl: thumbnail,
                                    fit: BoxFit.cover,
                                    placeholder: Container(
                                      color: const Color(0xFFF3F4F6),
                                    ),
                                  )
                                else
                                  Center(
                                    child: Icon(
                                      isVideo
                                          ? Icons.video_library
                                          : (isAudio
                                                ? Icons.music_note
                                                : Icons.insert_drive_file),
                                      color: const Color(0xFF9AA4BD),
                                    ),
                                  ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  height: 40,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.6),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _showFileDetailBottomSheet(
                                      context,
                                      file,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.more_vert,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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
}

class VaultMoveConfirmationDialog extends StatelessWidget {
  const VaultMoveConfirmationDialog({
    super.key,
    required this.filename,
    this.isCollision = false,
    this.onCancel,
    this.onConfirm,
  });

  final String filename;
  final bool isCollision;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Move to Vault?'),
      content: Text('Are you sure you want to move $filename to vault?${isCollision ? ' A file with this name already exists in the vault.' : ''}'),
      actions: [
        TextButton(
          onPressed: () {
            if (onCancel != null) onCancel!();
            Navigator.pop(context, false);
          },
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (onConfirm != null) onConfirm!();
            Navigator.pop(context, true);
          },
          child: const Text('Move'),
        ),
      ],
    );
  }
}

class VaultEmergencyWipeDialog extends StatelessWidget {
  const VaultEmergencyWipeDialog({
    super.key,
    this.filename,
    this.onCancel,
    this.onConfirm,
  });

  final String? filename;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Emergency Wipe'),
      content: Text('Are you sure you want to wipe $filename?'),
      actions: [
        TextButton(onPressed: onCancel, child: const Text('Cancel')),
        TextButton(onPressed: onConfirm, child: const Text('Wipe')),
      ],
    );
  }
}


