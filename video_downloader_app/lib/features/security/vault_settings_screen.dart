import 'package:flutter/material.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class VaultSettingsScreen extends StatefulWidget {
  const VaultSettingsScreen({super.key});

  @override
  State<VaultSettingsScreen> createState() => _VaultSettingsScreenState();
}

class _VaultSettingsScreenState extends State<VaultSettingsScreen> {
  final _access = VaultAccessController.instance;
  final _gatePinController = TextEditingController();
  final _securityService = VaultSecurityService.instance;
  bool _biometricEnabled = false;
  bool _authorized = false;

  @override
  void initState() {
    super.initState();
    _access.addListener(_onAccessChanged);
    _authorized = _access.isUnlocked;
    _biometricEnabled = _securityService.isBiometricEnabled;
  }

  @override
  void dispose() {
    _access.removeListener(_onAccessChanged);
    _gatePinController.dispose();
    super.dispose();
  }

  void _onAccessChanged() {
    if (mounted) setState(() => _authorized = _access.isUnlocked);
  }

  Future<void> _unlockGate() async {
    final authenticated = await _access.authenticateWithPin(
      _gatePinController.text.trim(),
    );
    if (authenticated) _gatePinController.clear();
  }

  Future<bool> _requireFreshAuthentication() async {
    if (await _access.reauthenticate()) return true;
    if (!mounted) return false;

    final currentPin = TextEditingController();
    final authenticated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Xác thực thay đổi mã PIN',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: currentPin,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            counterText: '',
            hintText: 'Mã PIN hiện tại',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final valid = await _access.authenticateWithPin(
                currentPin.text.trim(),
              );
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop(valid);
              }
            },
            child: const Text('Xác thực'),
          ),
        ],
      ),
    );
    currentPin.dispose();
    return authenticated ?? false;
  }

  Future<void> _changePin(bool isDecoy) async {
    if (!await _requireFreshAuthentication()) return;
    if (!mounted) return;
    final pinCtrl = TextEditingController();
    final title = isDecoy ? 'Thiết lập PIN ngụy trang' : 'Đổi mã PIN chính';
    final hint = isDecoy ? 'Nhập mã PIN giả (4 số)' : 'Nhập mã PIN mới (4 số)';
    final description = isDecoy
        ? 'PIN ngụy trang sẽ mở ra một Thư mục ảo (rỗng) để đánh lừa người khác. Không được trùng với PIN chính.'
        : 'Mã PIN này dùng để mở Thư mục bảo mật chứa dữ liệu thật của bạn.';

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              description,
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
                hintText: hint,
                hintStyle: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 14,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Hủy',
              style: TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              final pin = pinCtrl.text.trim();
              if (pin.length == 4) {
                if (isDecoy) {
                  await VaultService.setDecoyPin(pin);
                } else {
                  await VaultService.setPin(pin);
                }
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cập nhật mã PIN thành công!'),
                      backgroundColor: Color(0xFF22C55E),
                    ),
                  );
                }
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_authorized) {
      return Scaffold(
        backgroundColor: const Color(0xFF090D14),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock, color: Color(0xFFFF3B30), size: 56),
                const SizedBox(height: 16),
                const Text(
                  'Cài đặt Vault đã khóa',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _gatePinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    counterText: '',
                    hintText: 'Mã PIN hiện tại',
                  ),
                  onSubmitted: (_) => _unlockGate(),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _unlockGate,
                  child: const Text('Mở khóa'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Rời cài đặt Vault'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF090D14),
      appBar: AppBar(
        title: const Text(
          'Cài đặt Bảo mật',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: const Color(0xFF090D14),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 8),
            child: Text(
              'QUẢN LÝ MÃ PIN',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.password,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text(
              'Đổi mã PIN chính',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              'Mã dùng để mở khóa video thật',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(0xFF6B7280),
            ),
            onTap: () => _changePin(false),
          ),
          ListTile(
            leading: const Icon(Icons.masks, color: Color(0xFFF59E0B)),
            title: const Text(
              'Thiết lập PIN ngụy trang',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              'Mở thư mục giả (rỗng) khi bị ép buộc',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(0xFF6B7280),
            ),
            onTap: () => _changePin(true),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 8),
            child: Text(
              'SINH TRẮC HỌC',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint, color: Color(0xFF10B981)),
            title: const Text(
              'Mở khóa bằng Vân tay/Khuôn mặt',
              style: TextStyle(color: Colors.white),
            ),
            value: _biometricEnabled,
            activeTrackColor: const Color(0xFF10B981),
            onChanged: (val) async {
              await _securityService.setBiometricEnabled(val);
              setState(() => _biometricEnabled = val);
            },
          ),
        ],
      ),
    );
  }
}
