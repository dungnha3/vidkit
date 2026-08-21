import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/widgets/video_thumbnail_widget.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _access = VaultAccessController.instance;
  final _pinController = TextEditingController();
  final _security = VaultSecurityService.instance;

  List<File> _vaultFiles = [];
  bool _authorized = false;
  bool _loading = false;
  bool _reauthenticating = false;
  String? _busyMessage;

  @override
  void initState() {
    super.initState();
    _access.enterVault();
    _access.addListener(_onAccessChanged);
    _security.enableScreenshotBlocking();
    _authorized = _access.isUnlocked;
    if (_authorized) _loadVaultFiles();
  }

  @override
  void dispose() {
    _access.removeListener(_onAccessChanged);
    _access.leaveVault();
    _security.disableScreenshotBlocking();
    _pinController.dispose();
    super.dispose();
  }

  void _onAccessChanged() {
    if (!mounted) return;
    final unlocked = _access.isUnlocked;
    if (!unlocked) {
      setState(() {
        _authorized = false;
        _vaultFiles = [];
        _loading = false;
        _busyMessage = null;
      });
      return;
    }

    final needsReload = !_authorized;
    setState(() => _authorized = true);
    if (needsReload) _loadVaultFiles();
  }

  Future<void> _tryBiometricReauthentication() async {
    if (_reauthenticating || !mounted) return;
    setState(() => _reauthenticating = true);
    await _access.reauthenticate();
    if (mounted) setState(() => _reauthenticating = false);
  }

  Future<void> _unlockWithPin() async {
    if (_reauthenticating) return;
    setState(() => _reauthenticating = true);
    final authenticated = await _access.authenticateWithPin(
      _pinController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _reauthenticating = false);
    if (authenticated) {
      _pinController.clear();
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mã PIN không hợp lệ.')));
    }
  }

  Future<void> _loadVaultFiles() async {
    if (!await _access.requireUnlocked(operation: VaultOperation.list)) return;
    if (mounted) setState(() => _loading = true);
    try {
      final files = await VaultService.getVaultFiles();
      files.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
      if (mounted && _access.isUnlocked) {
        setState(() => _vaultFiles = files);
      }
    } catch (_) {
      if (mounted) setState(() => _vaultFiles = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _playFile(File vaultFile) async {
    if (!await _access.requireUnlocked(operation: VaultOperation.play)) return;
    setState(
      () => _busyMessage = AppLocalizations.of(context)!.vaultDecrypting,
    );
    try {
      final tempFile = await VaultService.getTempDecryptedFile(vaultFile);
      if (!mounted || !_access.isUnlocked) {
        if (await tempFile.exists()) await tempFile.delete();
        return;
      }
      setState(() => _busyMessage = null);
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(
            filePath: tempFile.path,
            title: vaultFile.uri.pathSegments.last,
          ),
        ),
      );
      if (await tempFile.exists()) await tempFile.delete();
    } catch (e) {
      if (mounted && _access.isUnlocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.vaultDecryptError(e.toString()),
            ),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  Future<void> _restoreFile(File vaultFile) async {
    if (!await _access.requireUnlocked(operation: VaultOperation.restore)) {
      return;
    }
    setState(() => _busyMessage = 'Đang khôi phục…');
    try {
      final publicDir = await getExternalStorageDirectory();
      if (publicDir != null) {
        await VaultService.restoreFromVault(vaultFile, publicDir);
        await _loadVaultFiles();
      }
    } catch (e) {
      if (mounted && _access.isUnlocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.vaultRestoreError(e.toString()),
            ),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  Future<void> _deleteFile(File vaultFile) async {
    if (!await _access.requireUnlocked(operation: VaultOperation.delete))
      return;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppLocalizations.of(context)!.actionDeletePermanently,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          AppLocalizations.of(context)!.vaultDeleteConfirmMsg,
          style: const TextStyle(color: Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.actionCancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () async {
              try {
                await VaultService.deleteFromVault(vaultFile);
                await _loadVaultFiles();
              } catch (e, st) {
                debugPrint('Vault delete failed: $e\n$st');
              }
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: Text(AppLocalizations.of(context)!.actionDelete),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedGate() {
    return ColoredBox(
      color: const Color(0xFF090D14),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock, color: Color(0xFFFF3B30), size: 56),
              const SizedBox(height: 16),
              const Text(
                'Thư mục bảo mật đã khóa',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Xác thực lại để tiếp tục hoặc rời Thư mục bảo mật.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF9CA3AF)),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  letterSpacing: 12,
                ),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  counterText: '',
                  hintText: 'Mã PIN hiện tại',
                  hintStyle: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 14,
                    letterSpacing: 0,
                  ),
                ),
                onSubmitted: (_) => _unlockWithPin(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _reauthenticating ? null : _unlockWithPin,
                icon: _reauthenticating
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lock_open),
                label: const Text('Mở khóa'),
              ),
              TextButton.icon(
                onPressed: _reauthenticating
                    ? null
                    : _tryBiometricReauthentication,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Dùng sinh trắc học'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Rời Thư mục bảo mật'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVaultContent() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFF3B30)),
      );
    }
    if (_vaultFiles.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_open_rounded, size: 64, color: Colors.grey[700]),
            const SizedBox(height: 16),
            const Text(
              'Thư mục bảo mật trống',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Di chuyển tệp từ Thư viện vào đây để bảo vệ',
              style: TextStyle(color: Color(0xFF4B5563), fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _vaultFiles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final file = _vaultFiles[index];
        final size = file.statSync().size / 1024 / 1024;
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
              VideoThumbnailWidget(videoPath: file.path, isAudio: false),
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
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Color(0xFF9CA3AF)),
                color: const Color(0xFF151B2C),
                onSelected: (value) {
                  if (value == 'play') _playFile(file);
                  if (value == 'restore') _restoreFile(file);
                  if (value == 'delete') _deleteFile(file);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'play', child: Text('Phát bảo mật')),
                  PopupMenuItem(
                    value: 'restore',
                    child: Text('Khôi phục về Thư viện'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Xóa vĩnh viễn',
                      style: TextStyle(color: Color(0xFFEF4444)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text(
          'Thư mục bảo mật',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: _authorized
            ? [
                IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: () async {
                    if (!await _access.authenticateForOperation(
                      context,
                      operation: VaultOperation.changePin,
                      title: 'Xác thực để mở cài đặt Vault',
                      routeName: '/vault/settings-auth',
                    )) {
                      return;
                    }
                    if (context.mounted) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          settings: const RouteSettings(
                            name: '/vault/settings',
                          ),
                          builder: (_) => const VaultSettingsScreen(),
                        ),
                      );
                    }
                  },
                ),
              ]
            : null,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_authorized) _buildVaultContent() else _buildLockedGate(),
          if (_authorized && _busyMessage != null)
            ColoredBox(
              color: Colors.black54,
              child: Center(
                child: Card(
                  color: const Color(0xFF151B2C),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: Color(0xFFFF3B30),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _busyMessage!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
