import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class WifiOnlyDownloadNotifier extends Notifier<bool> {
  bool _isMounted = true;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return false;
  }

  Future<void> _load() async {
    final val = await SettingsService.isWifiOnlyDownloadEnabled();
    if (_isMounted) state = val;
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setWifiOnlyDownloadEnabled(value);
  }
}

final wifiOnlyDownloadProvider =
    NotifierProvider<WifiOnlyDownloadNotifier, bool>(
        WifiOnlyDownloadNotifier.new);

class SaveToGalleryNotifier extends Notifier<bool> {
  bool _isMounted = true;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return true;
  }

  Future<void> _load() async {
    final val = await SettingsService.isSaveToGalleryEnabled();
    if (_isMounted) state = val;
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setSaveToGalleryEnabled(value);
  }
}

final saveToGalleryProvider = NotifierProvider<SaveToGalleryNotifier, bool>(
    SaveToGalleryNotifier.new);
