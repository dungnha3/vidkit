import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

/// Battery Optimization Dialog Service
/// 
/// Shows dialog to request battery optimization exemption for background downloads
class BatteryOptimizationService {
  static BatteryOptimizationService? _instance;
  static BatteryOptimizationService get instance {
    _instance ??= BatteryOptimizationService._();
    return _instance!;
  }

  BatteryOptimizationService._();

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
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.battery_alert,
                color: Color(0xFFF59E0B),
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Text(
                'Allow Background Downloads',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'To ensure your downloads complete even when you close the app or turn off the screen, VideoDowload needs to be exempted from battery optimization.',
              style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B0F19),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What this enables:',
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  _buildFeatureRow(Icons.cloud_download, 'Downloads continue in background'),
                  _buildFeatureRow(Icons.lock, 'Files finish even with screen off'),
                  _buildFeatureRow(Icons.notifications, 'Get notified when complete'),
                  _buildFeatureRow(Icons.battery_charging_full, 'No more interrupted downloads'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: const Text(
              'Not Now',
              style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _openBatterySettings();
              
              // Show follow-up snackbar
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please allow "Unrestricted" or "Allow background usage" for VideoDowload'),
                    backgroundColor: Color(0xFF1E293B),
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 5),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              'Open Settings',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openBatterySettings() async {
    if (kIsWeb) return;
    if (Platform.isAndroid) {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF10B981), size: 20),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }
}
