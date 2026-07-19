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
}

