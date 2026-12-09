import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class SettingsService {
  @visibleForTesting
  static Future<String> Function(String filename)? testReadOverride;

  @visibleForTesting
  static Future<void> Function(String filename, String content)? testWriteOverride;

  static Future<File> _file(String filename) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$filename');
  }

  static Future<bool> isOnboardingCompleted() async {
    final file = await _file('.onboarding_completed');
    if (!await file.exists()) return false;
    return await file.readAsString() == 'true';
  }

  static Future<void> setOnboardingCompleted(bool value) async {
    final file = await _file('.onboarding_completed');
    await file.writeAsString(value.toString());
  }

  static Future<bool> hasShownFeatureGuide(String guideId) async {
    final file = await _file('.feature_guide_$guideId');
    return file.exists();
  }

  static Future<void> setFeatureGuideShown(String guideId) async {
    final file = await _file('.feature_guide_$guideId');
    await file.writeAsString('true');
  }

  static Future<bool> isClipboardSniffingEnabled() async {
    final file = await _file('.clipboard_sniffing_enabled');
    if (!await file.exists()) return true;
    return await file.readAsString() == 'true';
  }

  static Future<void> setClipboardSniffingEnabled(bool value) async {
    final file = await _file('.clipboard_sniffing_enabled');
    await file.writeAsString(value.toString());
  }

  static Future<bool> isAdBlockerEnabled() async {
    final file = await _file('.adblocker_enabled');
    if (!await file.exists()) return true;
    return await file.readAsString() == 'true';
  }

  static Future<void> setAdBlockerEnabled(bool value) async {
    final file = await _file('.adblocker_enabled');
    await file.writeAsString(value.toString());
  }

  static Future<List<String>> getAdBlockDisabledDomains() async {
    final file = await _file('.adblock_disabled_domains');
    if (!await file.exists()) return [];
    final text = await file.readAsString();
    if (text.trim().isEmpty) return [];
    return text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static Future<void> saveAdBlockDisabledDomains(List<String> domains) async {
    final file = await _file('.adblock_disabled_domains');
    await file.writeAsString(domains.join('\n'));
  }

  static Future<List<String>> getPopupDisabledDomains() async {
    final file = await _file('.popup_disabled_domains');
    if (!await file.exists()) return [];
    final text = await file.readAsString();
    if (text.trim().isEmpty) return [];
    return text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static Future<void> savePopupDisabledDomains(List<String> domains) async {
    final file = await _file('.popup_disabled_domains');
    await file.writeAsString(domains.join('\n'));
  }

  static Future<bool> isCopyrightAccepted() async {
    if (testReadOverride != null) {
      try {
        final content = await testReadOverride!('.copyright_accepted');
        return content.trim() == 'true';
      } on PathNotFoundException {
        return false;
      } on FileSystemException catch (e) {
        if (e.osError?.errorCode == 2) {
          return false;
        }
        rethrow;
      }
    }

    final file = await _file('.copyright_accepted');
    try {
      final content = await file.readAsString();
      return content.trim() == 'true';
    } on PathNotFoundException {
      return false;
    } on FileSystemException catch (e) {
      if (e.osError?.errorCode == 2) {
        return false;
      }
      rethrow;
    }
  }

  static Future<void> setCopyrightAccepted(bool value) async {
    if (testWriteOverride != null) {
      await testWriteOverride!('.copyright_accepted', value.toString());
      return;
    }
    final file = await _file('.copyright_accepted');
    await file.writeAsString(value.toString());
  }

  static Future<String> getThemeMode() async {
    final file = await _file('.theme_mode');
    if (!await file.exists()) return 'system';
    return file.readAsString();
  }

  static Future<void> setThemeMode(String value) async {
    final file = await _file('.theme_mode');
    await file.writeAsString(value);
  }

  static Future<bool> isWifiOnlyDownloadEnabled() async {
    final file = await _file('.wifi_only_download');
    if (!await file.exists()) return false;
    return await file.readAsString() == 'true';
  }

  static Future<void> setWifiOnlyDownloadEnabled(bool value) async {
    final file = await _file('.wifi_only_download');
    await file.writeAsString(value.toString());
  }

  static Future<bool> isPersistentNotificationEnabled() async {
    final file = await _file('.persistent_notification_enabled');
    if (!await file.exists()) return true;
    return await file.readAsString() == 'true';
  }

  static Future<void> setPersistentNotificationEnabled(bool value) async {
    final file = await _file('.persistent_notification_enabled');
    await file.writeAsString(value.toString());
  }

  static Future<String?> getCustomDownloadDir() async {
    if (testReadOverride != null) {
      try {
        final path = await testReadOverride!('.custom_download_dir');
        if (path.trim().isEmpty) return null;
        return path;
      } catch (_) {
        return null;
      }
    }
    final file = await _file('.custom_download_dir');
    if (!await file.exists()) return null;
    final path = await file.readAsString();
    if (path.trim().isEmpty) return null;
    return path;
  }

  static Future<void> setCustomDownloadDir(String? path) async {
    if (testWriteOverride != null) {
      await testWriteOverride!('.custom_download_dir', path ?? '');
      return;
    }
    final file = await _file('.custom_download_dir');
    await file.writeAsString(path ?? '');
  }

  static Future<String> getShieldLevel() async {
    final file = await _file('.shield_level');
    if (!await file.exists()) return 'standard';
    final value = (await file.readAsString()).trim();
    return value == 'aggressive' ? 'aggressive' : 'standard';
  }

  static Future<void> setShieldLevel(String value) async {
    final file = await _file('.shield_level');
    await file.writeAsString(value);
  }

  static Future<bool> isTrackingParamStripEnabled() async {
    final file = await _file('.shield_strip_tracking_params');
    if (!await file.exists()) return true;
    return (await file.readAsString()).trim() == 'true';
  }

  static Future<void> setTrackingParamStripEnabled(bool value) async {
    final file = await _file('.shield_strip_tracking_params');
    await file.writeAsString(value.toString());
  }

  static Future<bool> isFingerprintProtectionEnabled() async {
    final file = await _file('.shield_fingerprint_protection');
    if (!await file.exists()) return true;
    return (await file.readAsString()).trim() == 'true';
  }

  static Future<void> setFingerprintProtectionEnabled(bool value) async {
    final file = await _file('.shield_fingerprint_protection');
    await file.writeAsString(value.toString());
  }

  static Future<int> getTotalBlockedCount() async {
    final file = await _file('.shield_total_blocked_count');
    if (!await file.exists()) return 0;
    return int.tryParse((await file.readAsString()).trim()) ?? 0;
  }

  static Future<void> setTotalBlockedCount(int count) async {
    final file = await _file('.shield_total_blocked_count');
    await file.writeAsString(count.toString());
  }
}
