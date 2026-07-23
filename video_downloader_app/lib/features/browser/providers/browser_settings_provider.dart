import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class ClipboardSniffingNotifier extends Notifier<bool> {
  bool _isMounted = true;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return true;
  }

  Future<void> _load() async {
    final val = await SettingsService.isClipboardSniffingEnabled();
    if (_isMounted) state = val;
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setClipboardSniffingEnabled(value);
  }
}

final clipboardSniffingProvider =
    NotifierProvider<ClipboardSniffingNotifier, bool>(
        ClipboardSniffingNotifier.new);

class RecentSitesEnabledNotifier extends Notifier<bool> {
  bool _isMounted = true;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return true;
  }

  Future<void> _load() async {
    final val = await SettingsService.isRecentSitesEnabled();
    if (_isMounted) state = val;
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setRecentSitesEnabled(value);
  }
}

final recentSitesEnabledProvider =
    NotifierProvider<RecentSitesEnabledNotifier, bool>(
        RecentSitesEnabledNotifier.new);
