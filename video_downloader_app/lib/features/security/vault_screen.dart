import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/vault_settings_screen.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/widgets/video_thumbnail_widget.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> with WidgetsBindingObserver, VaultAutoLockObserver<VaultScreen> {
  List<File> _vaultFiles = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadVaultFiles();
  }

  Future<void> _loadVaultFiles() async {
    setState(() => _loading = true);
    try {
      final files = await VaultService.getVaultFiles();
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      setState(() => _vaultFiles = files);
    } catch (_) {
      setState(() => _vaultFiles = []);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _playFile(File vaultFile) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          color: const Color(0xFF151B2C),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Color(0xFFFF3B30)),
                const SizedBox(height: 16),
                Text(AppLocalizations.of(context)!.vaultDecrypting, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final tempFile = await VaultService.getTempDecryptedFile(vaultFile);
      if (!mounted) return;
      Navigator.of(context).pop(); // Dismiss decrypting dialog

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(
            filePath: tempFile.path,
            title: vaultFile.uri.pathSegments.last,
          ),
        ),
      );

      // Clean up decrypted temp file immediately after playback is closed
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Dismiss dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.vaultDecryptError(e.toString())),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _restoreFile(File vaultFile) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFFF3B30)),
      ),
    );
    try {
      final publicDir = await getExternalStorageDirectory();
      if (publicDir != null) {
        await VaultService.restoreFromVault(vaultFile, publicDir);
        await _loadVaultFiles();
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.vaultRestoreError(e.toString())),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _deleteFile(File vaultFile) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppLocalizations.of(context)!.actionDeletePermanently, style: TextStyle(color: Colors.white)),
        content: Text(
          AppLocalizations.of(context)!.vaultDeleteConfirmMsg,
          style: TextStyle(color: Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            child: Text(AppLocalizations.of(context)!.actionCancel),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: Text(AppLocalizations.of(context)!.actionDelete),
            onPressed: () async {
              try {
                await vaultFile.delete();
                await _loadVaultFiles();
              } catch (e, st) { debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st'); }
              if (mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text(
          'Thư mục bảo mật',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VaultSettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B30)))
          : _vaultFiles.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_open_rounded, size: 64, color: Colors.grey[700]),
                      const SizedBox(height: 16),
                      const Text(
                        'Thư mục bảo mật trống',
                        style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Di chuyển tệp từ Thư viện vào đây để bảo vệ',
                        style: TextStyle(color: Color(0xFF4B5563), fontSize: 13),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _vaultFiles.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final file = _vaultFiles[index];
                    final stat = file.statSync();
                    final size = stat.size / 1024 / 1024;
                    final filename = file.uri.pathSegments.last;

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF293244)),
                      ),
                      child: Row(
                        children: [
                          VideoThumbnailWidget(
                            videoPath: file.path,
                            isAudio: false, // assuming all vault items are videos for simplicity, or we can parse extension
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  filename,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${size.toStringAsFixed(1)} MB',
                                  style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: Color(0xFF9CA3AF)),
                            color: const Color(0xFF151B2C),
                            onSelected: (val) {
                              if (val == 'play') {
                                _playFile(file);
                              } else if (val == 'restore') {
                                _restoreFile(file);
                              } else if (val == 'delete') {
                                _deleteFile(file);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'play',
                                child: Row(
                                  children: [
                                    Icon(Icons.play_arrow, color: Color(0xFF9CA3AF), size: 20),
                                    SizedBox(width: 8),
                                    Text('Phát bảo mật', style: TextStyle(color: Colors.white)),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'restore',
                                child: Row(
                                  children: [
                                    Icon(Icons.settings_backup_restore, color: Color(0xFF9CA3AF), size: 20),
                                    SizedBox(width: 8),
                                    Text('Khôi phục về Thư viện', style: TextStyle(color: Colors.white)),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 20),
                                    SizedBox(width: 8),
                                    Text('Xóa vĩnh viễn', style: TextStyle(color: Color(0xFFEF4444))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
