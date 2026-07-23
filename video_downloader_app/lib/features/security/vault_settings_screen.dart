import 'package:flutter/material.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class VaultSettingsScreen extends StatefulWidget {
  const VaultSettingsScreen({super.key});

  @override
  State<VaultSettingsScreen> createState() => _VaultSettingsScreenState();
}

class _VaultSettingsScreenState extends State<VaultSettingsScreen> with WidgetsBindingObserver, VaultAutoLockObserver<VaultSettingsScreen> {
  final _securityService = VaultSecurityService.instance;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _biometricEnabled = _securityService.isBiometricEnabled;
  }

  Future<void> _changePin(bool isDecoy) async {
    onUserInteraction();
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
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(description, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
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
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14, letterSpacing: 0),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Color(0xFF9CA3AF))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                    const SnackBar(content: Text('Cập nhật mã PIN thành công!'), backgroundColor: Color(0xFF22C55E)),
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
    onUserInteraction();
    return Scaffold(
      backgroundColor: const Color(0xFF090D14),
      appBar: AppBar(
        title: const Text('Cài đặt Bảo mật', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF090D14),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 8),
            child: Text('QUẢN LÝ MÃ PIN', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: Icon(Icons.password, color: Theme.of(context).colorScheme.primary),
            title: const Text('Đổi mã PIN chính', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Mã dùng để mở khóa video thật', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () => _changePin(false),
          ),
          ListTile(
            leading: const Icon(Icons.masks, color: Color(0xFFF59E0B)),
            title: const Text('Thiết lập PIN ngụy trang', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Mở thư mục giả (rỗng) khi bị ép buộc', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () => _changePin(true),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 8),
            child: Text('SINH TRẮC HỌC', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint, color: Color(0xFF10B981)),
            title: const Text('Mở khóa bằng Vân tay/Khuôn mặt', style: TextStyle(color: Colors.white)),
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