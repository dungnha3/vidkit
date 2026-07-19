import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Handles battery optimization ignore request for large downloads.
/// Shows a dialog guiding the user to disable battery optimization
/// so foreground downloads aren't killed by the OS.
class BatteryService {
  /// Check if battery optimization is currently enabled (Android only).
  static Future<bool> isOptimizationEnabled() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    final status = await Permission.ignoreBatteryOptimizations.status;
    return status.isDenied || status.isPermanentlyDenied;
  }

  /// Request to ignore battery optimization.
  /// Returns true if granted or already disabled.
  static Future<bool> requestIgnore() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }

  /// Show a dialog prompting the user to disable battery optimization
  /// when downloading files larger than 100MB.
  static Future<bool> showBatteryDialog(BuildContext context) async {
    final enabled = await isOptimizationEnabled();
    if (!enabled) return true; // already disabled, no dialog needed

    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.battery_alert, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Battery Optimization',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This file is large (>100 MB). '
              'To ensure the download completes even when your phone goes to sleep, '
              'please disable battery optimization for this app.',
              style: TextStyle(color: Color(0xFFD1D5DB), fontSize: 14),
            ),
            SizedBox(height: 16),
            Text(
              'Tap "Disable" below and toggle off battery optimization.',
              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Skip', style: TextStyle(color: Color(0xFF9CA3AF))),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: Colors.black,
            ),
            icon: const Icon(Icons.power_settings_new, size: 18),
            label: const Text('Disable'),
            onPressed: () async {
              Navigator.of(ctx).pop(true);
            },
          ),
        ],
      ),
    );

    if (result == true) {
      return await requestIgnore();
    }
    return false;
  }
}
