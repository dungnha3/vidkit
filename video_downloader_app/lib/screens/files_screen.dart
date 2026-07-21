import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/subscription_provider.dart';
import '../services/feature_gate.dart';
import '../services/vault_service.dart';
import '../services/vault_security_service.dart';
import '../services/audio_extractor.dart';
import '../services/social_features_service.dart';
import '../services/thumbnail_service.dart';
import '../widgets/micro_animations.dart';
import 'fake_vault_screen.dart';
import 'player_screen.dart';
import 'vault_screen.dart';
import 'file_detail_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _checkVaultPin();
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
      final all = appDir.listSync().where((e) => e is File && e.statSync().size > 0).toList();
      all.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      final Map<String, String> thumbs = {};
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

  void _openSecureVault() {
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thư mục bảo mật là tính năng Pro — vui lòng nâng cấp hoặc xem quảng cáo để mở khóa')),
      );
      return;
    }
    final pinCtrl = TextEditingController();
    final decoyCtrl = TextEditingController();
    final setupMode = !_hasVaultPin;
    final title = setupMode ? 'Thiết lập mã PIN Vault' : 'Nhập mã PIN Bảo mật';
    final subtitle = setupMode
        ? 'Tạo mã PIN 4 chữ số để bảo vệ video riêng tư của bạn'
        : 'Nhập mã PIN để truy cập thư mục bảo mật';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.lock, color: setupMode ? const Color(0xFF06B6D4) : const Color(0xFFFF3B30)),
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
              style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 16),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                counterText: '',
                hintText: setupMode ? 'Mã PIN gốc' : 'Mã PIN',
                hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
              ),
            ),
            if (setupMode) ...[
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'PIN Giả lập (Decoy PIN) là mật khẩu phụ mở ra một thư mục rỗng để bảo vệ khi bị người khác cưỡng ép xem nội dung.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 11, fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: decoyCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 16),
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
              backgroundColor: setupMode ? const Color(0xFF06B6D4) : const Color(0xFFFF3B30),
            ),
            child: Text(setupMode ? 'Tạo' : 'Truy cập'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final pin = pinCtrl.text.trim();
              if (pin.length != 4) return;

              if (setupMode) {
                await VaultService.setPin(pin);
                final decoy = decoyCtrl.text.trim();
                if (decoy.length == 4 && decoy != pin) {
                  await VaultService.setDecoyPin(decoy);
                }
                setState(() => _hasVaultPin = true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mã PIN Vault đã được tạo!'),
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
                        content: Text('Vault đang bị khóa. Vui lòng chờ: ${securityService.lockoutSecondsRemaining} giây'),
                        backgroundColor: const Color(0xFFF59E0B),
                      ),
                    );
                  }
                  return;
                }

                // Check decoy PIN first
                final isDecoy = await securityService.authenticateWithPin(pin, true);
                if (isDecoy) {
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FakeVaultScreen()),
                    );
                  }
                  return;
                }

                // Check real PIN
                final isReal = await securityService.authenticateWithPin(pin, false);
                if (isReal) {
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const VaultScreen()),
                    );
                  }
                } else {
                  if (context.mounted) {
                    if (securityService.shouldOfferEmergencyWipe) {
                      _showWipeConfirmationDialog();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sai mã PIN! Số lần thử còn lại: ${securityService.remainingAttempts}'),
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
            Text('Vault đã bị khóa', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bạn đã vượt quá số lần thử PIN tối đa.',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 12),
            Text(
              'Để bảo mật, bạn cần đợi thời gian khóa kết thúc, hoặc chọn XÓA SẠCH DỮ LIỆU trong Vault để thiết lập lại mã PIN.',
              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13, height: 1.4),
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
              // Perform emergency wipe
              await VaultSecurityService.instance.confirmEmergencyWipe();
              await _checkVaultPin();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Dữ liệu Vault đã được xóa sạch và thiết lập lại thành công.'),
                    backgroundColor: Color(0xFF22C55E),
                  ),
                );
              }
            },
            child: const Text('Xóa sạch dữ liệu Vault'),
          ),
        ],
      ),
    );
  }
  Future<void> _moveToVault(File file) async {
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thư mục bảo mật là tính năng Pro — nâng cấp hoặc xem quảng cáo để mở khóa')),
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
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B30))),
    );
    try {
      await VaultService.moveToVault(file);
      await _loadFiles();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã di chuyển tệp tin vào thư mục bảo mật thành công!'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi di chuyển vào Vault: $e')),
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
        title: const Text('Đổi tên tệp tin', style: TextStyle(color: Colors.white)),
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
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF3B30)),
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
                  SnackBar(content: Text('Lỗi đổi tên: $e')),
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
        content: const Text('Bạn có chắc chắn muốn xóa vĩnh viễn tệp tin này không?', style: TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Xóa'),
            onPressed: () {
              try {
                file.deleteSync();
                _loadFiles();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Lỗi xóa tệp: $e')),
                );
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Thư viện',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white, letterSpacing: -0.5),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          Center(
            child: Text(
              '${_files.length} tệp',
              style: const TextStyle(
                color: Color(0xFF717182),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.lock_outline, size: 20, color: Theme.of(context).primaryColor),
            onPressed: _openSecureVault,
            tooltip: 'Thư mục bảo mật',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const ShimmerFileGrid()
          : _files.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.video_library_outlined, size: 64, color: Colors.grey[700]),
                      const SizedBox(height: 16),
                      Text('Chưa có tệp tin video nào',
                        style: TextStyle(color: Colors.grey[400], fontSize: 16, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      Text('Tải video để xem tại đây',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF3B30),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: _loadFiles,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Làm mới'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 110),
                  itemCount: _files.length,
                  itemBuilder: (context, i) {
                    final file = File(_files[i].path);
                    final stat = file.statSync();
                    final size = stat.size / 1024 / 1024;
                    final filename = file.uri.pathSegments.last;

                    // Compute dynamic gradient color based on filename hash to keep it consistent
                    final gradients = [
                      const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      const LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF059669)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      const LinearGradient(colors: [Color(0xFFDB2777), Color(0xFFE11D48)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF0284C7)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    ];
                    final grad = gradients[filename.hashCode % gradients.length];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        children: [
                          // Poster geometry with gradient or thumbnail
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlayerScreen(
                                  filePath: file.path,
                                  title: filename,
                                ),
                              ),
                            ),
                            child: Container(
                              width: 110,
                              height: 68,
                              decoration: BoxDecoration(
                                gradient: grad,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (_thumbnails.containsKey(file.path))
                                      Image.file(
                                        File(_thumbnails[file.path]!),
                                        fit: BoxFit.cover,
                                      ),
                                    const Center(
                                      child: Text(
                                        '1080p',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 4,
                                      right: 6,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'MP4',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 7,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          
                          // Title and Details (Middle section)
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                _showFileDetailBottomSheet(
                                  context,
                                  file,
                                  _thumbnails[file.path],
                                );
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    filename,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${size.toStringAsFixed(1)} MB • Đã lưu',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF717182),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF717182)),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            color: const Color(0xFF101722),
                            onSelected: (val) {
                              if (val == 'details') {
                                _showFileDetailBottomSheet(
                                  context,
                                  file,
                                  _thumbnails[file.path],
                                );
                              } else if (val == 'play') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PlayerScreen(
                                      filePath: file.path,
                                      title: filename,
                                    ),
                                  ),
                                );
                              } else if (val == 'vault') {
                                _moveToVault(file);
                              } else if (val == 'extract') {
                                _extractAudio(file);
                              } else if (val == 'rename') {
                                _renameFile(file);
                              } else if (val == 'delete') {
                                _deleteFile(file);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'details',
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline, size: 18, color: Color(0xFF9CA3AF)),
                                    SizedBox(width: 8),
                                    Text('Chi tiết tệp', style: TextStyle(color: Color(0xFFF9FAFB))),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'play',
                                child: Row(
                                  children: [
                                    Icon(Icons.play_arrow, size: 18, color: Color(0xFF9CA3AF)),
                                    SizedBox(width: 8),
                                    Text('Phát video', style: TextStyle(color: Color(0xFFF9FAFB))),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'vault',
                                child: Row(
                                  children: [
                                    Icon(Icons.lock_outline, size: 18, color: Color(0xFFFF3B30)),
                                    SizedBox(width: 8),
                                    Text('Đưa vào Vault', style: TextStyle(color: Color(0xFFF9FAFB))),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'extract',
                                child: Row(
                                  children: [
                                    Icon(Icons.audiotrack, size: 18, color: Color(0xFF9CA3AF)),
                                    SizedBox(width: 8),
                                    Text('Trích xuất âm thanh', style: TextStyle(color: Color(0xFFF9FAFB))),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'rename',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 18, color: Color(0xFF9CA3AF)),
                                    SizedBox(width: 8),
                                    Text('Đổi tên', style: TextStyle(color: Color(0xFFF9FAFB))),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                                    SizedBox(width: 8),
                                    Text('Xóa', style: TextStyle(color: Color(0xFFEF4444))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          
                          // Circular Play Button
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlayerScreen(
                                  filePath: file.path,
                                  title: filename,
                                ),
                              ),
                            ),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF101722),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.04),
                                  width: 1.0,
                                ),
                              ),
                              child: Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  void _showFileDetailBottomSheet(BuildContext context, File file, String? thumbnailPath) {
    final filename = file.uri.pathSegments.last;
    final sizeBytes = file.existsSync() ? file.lengthSync() : 0;
    final sizeString = _formatSize(sizeBytes);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A), // Slate 900
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)), // Bo góc 30px thời thượng
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).padding.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thanh kéo
              Center(
                child: Container(
                  width: 38, height: 4,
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
                        : const Icon(Icons.video_library, color: Colors.white54, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          filename,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Manrope'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sizeString,
                          style: const TextStyle(color: Colors.white54, fontSize: 12, fontFamily: 'Manrope'),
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
                      builder: (_) => PlayerScreen(
                        filePath: file.path,
                        title: filename,
                      ),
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
        style: TextStyle(color: color, fontSize: 14, fontWeight: isDestructive ? FontWeight.bold : FontWeight.normal, fontFamily: 'Manrope'),
      ),
      onTap: onTap,
    );
  }

  Future<void> _shareFileDirect(File file) async {
    final success = await SocialFeaturesService.instance.shareVideo(file.path);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể chia sẻ tệp tin này.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }
}

