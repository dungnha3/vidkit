import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
import 'package:video_downloader_app/services/analytics_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class ChameleonModeNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    state = await SettingsService.isChameleonUnlocked();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setChameleonUnlocked(value);
  }
}

final chameleonModeProvider = NotifierProvider<ChameleonModeNotifier, bool>(ChameleonModeNotifier.new);

class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    state = await SettingsService.isOnboardingCompleted();
  }

  Future<void> setCompleted(bool value) async {
    state = value;
    await SettingsService.setOnboardingCompleted(value);
  }
}

final onboardingCompletedProvider = NotifierProvider<OnboardingCompletedNotifier, bool>(OnboardingCompletedNotifier.new);

class ClipboardSniffingNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isClipboardSniffingEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setClipboardSniffingEnabled(value);
  }
}

final clipboardSniffingProvider = NotifierProvider<ClipboardSniffingNotifier, bool>(ClipboardSniffingNotifier.new);

class AdBlockerEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isAdBlockerEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setAdBlockerEnabled(value);
  }
}

final adBlockerEnabledProvider = NotifierProvider<AdBlockerEnabledNotifier, bool>(AdBlockerEnabledNotifier.new);

class AdBlockDisabledDomainsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    state = await SettingsService.getAdBlockDisabledDomains();
  }

  Future<void> addDomain(String domain) async {
    if (!state.contains(domain)) {
      state = [...state, domain];
      await SettingsService.saveAdBlockDisabledDomains(state);
    }
  }

  Future<void> removeDomain(String domain) async {
    if (state.contains(domain)) {
      state = state.where((d) => d != domain).toList();
      await SettingsService.saveAdBlockDisabledDomains(state);
    }
  }
}

final adBlockDisabledDomainsProvider = NotifierProvider<AdBlockDisabledDomainsNotifier, List<String>>(AdBlockDisabledDomainsNotifier.new);

class PopupBlockDisabledDomainsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    state = await SettingsService.getPopupDisabledDomains();
  }

  Future<void> addDomain(String domain) async {
    if (!state.contains(domain)) {
      state = [...state, domain];
      await SettingsService.savePopupDisabledDomains(state);
    }
  }

  Future<void> removeDomain(String domain) async {
    if (state.contains(domain)) {
      state = state.where((d) => d != domain).toList();
      await SettingsService.savePopupDisabledDomains(state);
    }
  }
}

final popupBlockDisabledDomainsProvider = NotifierProvider<PopupBlockDisabledDomainsNotifier, List<String>>(PopupBlockDisabledDomainsNotifier.new);

// AdGuard-style AdBlocker Provider
final adBlockManagerProvider = Provider<AdBlockManager>((ref) => AdBlockManager());

class AnalyticsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    return AnalyticsService.instance.analyticsEnabled;
  }

  Future<void> toggle(bool value) async {
    await AnalyticsService.instance.setAnalyticsEnabled(value);
    state = value;
  }
}

final analyticsEnabledProvider = NotifierProvider<AnalyticsEnabledNotifier, bool>(AnalyticsEnabledNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final modeStr = await SettingsService.getThemeMode();
    switch (modeStr) {
      case 'light':
        state = ThemeMode.light;
      case 'dark':
        state = ThemeMode.dark;
      default:
        state = ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    String modeStr;
    switch (mode) {
      case ThemeMode.light:
        modeStr = 'light';
      case ThemeMode.dark:
        modeStr = 'dark';
      default:
        modeStr = 'system';
    }
    await SettingsService.setThemeMode(modeStr);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class RecentSitesEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isRecentSitesEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setRecentSitesEnabled(value);
  }
}

final recentSitesEnabledProvider = NotifierProvider<RecentSitesEnabledNotifier, bool>(RecentSitesEnabledNotifier.new);

class WifiOnlyDownloadNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    state = await SettingsService.isWifiOnlyDownloadEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setWifiOnlyDownloadEnabled(value);
  }
}

final wifiOnlyDownloadProvider = NotifierProvider<WifiOnlyDownloadNotifier, bool>(WifiOnlyDownloadNotifier.new);

class SaveToGalleryNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    state = await SettingsService.isSaveToGalleryEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setSaveToGalleryEnabled(value);
  }
}

final saveToGalleryProvider = NotifierProvider<SaveToGalleryNotifier, bool>(SaveToGalleryNotifier.new);
