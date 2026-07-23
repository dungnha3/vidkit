import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _isMounted = true;
  @override
  ThemeMode build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final modeStr = await SettingsService.getThemeMode();
    ThemeMode mode;
    switch (modeStr) {
      case 'light':
        mode = ThemeMode.light;
      case 'dark':
        mode = ThemeMode.dark;
      default:
        mode = ThemeMode.system;
    }
    if (_isMounted) state = mode;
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

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
