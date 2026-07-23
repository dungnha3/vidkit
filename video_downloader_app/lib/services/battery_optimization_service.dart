import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Battery Optimization Dialog Service
/// 
/// Shows dialog to request battery optimization exemption for background downloads
class BatteryOptimizationService {

  BatteryOptimizationService._();
  static BatteryOptimizationService? _instance;
  static BatteryOptimizationService get instance {
    _instance ??= BatteryOptimizationService._();
    return _instance!;
  }

  static const String _dialogShownKey = 'battery_dialog_shown';
  static const String _permissionGrantedKey = 'battery_permission_granted';

  // ==========================================
  // PUBLIC METHODS
  // ==========================================

  /// Show dialog if needed (only on Android and for large downloads > 100MB)
  Future<void> showDialogIfNeeded(BuildContext context, {int? fileSizeMb}) async {
    if (kIsWeb) return;
    if (!Platform.isAndroid) return; // Android-only check

    // Only prompt for large downloads (>100MB) to avoid annoying users on small files
    if (fileSizeMb == null || fileSizeMb <= 100) {
      debugPrint('BatteryOptimizationService: skip prompt, fileSizeMb=$fileSizeMb');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final dialogShown = prefs.getBool(_dialogShownKey) ?? false;
    final permissionGranted = prefs.getBool(_permissionGrantedKey) ?? false;

    // Don't show if already granted or dialog shown
    if (permissionGranted || dialogShown) return;

    // Check if already exempted
    if (await _isIgnoringBatteryOptimizations()) {
      await _markPermissionGranted();
      return;
    }

    // Show dialog
    await _showDialog(context);
    await _markDialogShown();
  }

  /// Check if app is ignoring battery optimizations
  Future<bool> _isIgnoringBatteryOptimizations() async {
    if (kIsWeb) return false;
    if (Platform.isAndroid) {
      try {
        final status = await Permission.ignoreBatteryOptimizations.status;
        return status.isGranted;
      } catch (e) {
        return false;
      }
    }
    return false;
  }

  Future<void> _markDialogShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dialogShownKey, true);
  }

  Future<void> _markPermissionGranted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_permissionGrantedKey, true);
  }

  Future<void> _showDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                blurRadius: 30,
                spreadRadius: 5,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFFF59E0B), size: 48),
              ),
              const SizedBox(height: 20),
              const Text(
                'Chế độ Tải Ngầm Không Giới Hạn',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Kích hoạt Background Keep-Alive để duy trì Động cơ Tải đa luồng x8 hoạt động với công suất tối đa ngay cả khi bạn thoát ứng dụng hoặc tắt màn hình.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.5,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Bỏ qua', style: TextStyle(color: Colors.white54)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _openBatterySettings();
                        await Permission.notification.request();
                        
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Đã kích hoạt Tải ngầm & Thông báo thành công!'),
                              backgroundColor: Color(0xFF1E293B),
                              behavior: SnackBarBehavior.floating,
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text(
                        'KÍCH HOẠT',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openBatterySettings() async {
    if (kIsWeb) return;
    if (Platform.isAndroid) {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

}
