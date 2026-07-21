import 'dart:io';
import 'package:path_provider/path_provider.dart';

class SettingsService {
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



  static Future<bool> isChameleonUnlocked() async {
    final file = await _file('.chameleon_unlocked');
    if (!await file.exists()) return false;
    return await file.readAsString() == 'true';
  }

  static Future<void> setChameleonUnlocked(bool value) async {
    final file = await _file('.chameleon_unlocked');
    await file.writeAsString(value.toString());
  }


  // --- Default Browser Prompt ---

  static Future<int> getSuccessfulDownloadCount() async {
    final file = await _file('.download_count');
    if (!await file.exists()) return 0;
    return int.tryParse(await file.readAsString()) ?? 0;
  }

  static Future<void> incrementSuccessfulDownloadCount() async {
    final count = await getSuccessfulDownloadCount();
    final file = await _file('.download_count');
    await file.writeAsString((count + 1).toString());
  }

  static Future<bool> hasShownDefaultBrowserPrompt() async {
    final file = await _file('.default_browser_prompt_shown');
    return await file.exists();
  }

  static Future<void> setShownDefaultBrowserPrompt() async {
    final file = await _file('.default_browser_prompt_shown');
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
    return text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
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
    return text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  static Future<void> savePopupDisabledDomains(List<String> domains) async {
    final file = await _file('.popup_disabled_domains');
    await file.writeAsString(domains.join('\n'));
  }

  static Future<bool> isCopyrightAccepted() async {
    final file = await _file('.copyright_accepted');
    if (!await file.exists()) return false;
    return await file.readAsString() == 'true';
  }

  static Future<void> setCopyrightAccepted(bool value) async {
    final file = await _file('.copyright_accepted');
    await file.writeAsString(value.toString());
  }

  static Future<String> getThemeMode() async {
    final file = await _file('.theme_mode');
    if (!await file.exists()) return 'system';
    return await file.readAsString();
  }

  static Future<void> setThemeMode(String value) async {
    final file = await _file('.theme_mode');
    await file.writeAsString(value);
  }

  static Future<bool> isRecentSitesEnabled() async {
    final file = await _file('.recent_sites_enabled');
    if (!await file.exists()) return true;
    return await file.readAsString() == 'true';
  }

  static Future<void> setRecentSitesEnabled(bool value) async {
    final file = await _file('.recent_sites_enabled');
    await file.writeAsString(value.toString());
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

  static Future<bool> isSaveToGalleryEnabled() async {
    final file = await _file('.save_to_gallery');
    if (!await file.exists()) return true;
    return await file.readAsString() == 'true';
  }

  static Future<void> setSaveToGalleryEnabled(bool value) async {
    final file = await _file('.save_to_gallery');
    await file.writeAsString(value.toString());
  }

  static Future<String?> getCustomDownloadDir() async {
    final file = await _file('.custom_download_dir');
    if (!await file.exists()) return null;
    final path = await file.readAsString();
    if (path.trim().isEmpty) return null;
    return path;
  }

  static Future<void> setCustomDownloadDir(String? path) async {
    final file = await _file('.custom_download_dir');
    await file.writeAsString(path ?? '');
  }
}

