import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class WifiOnlyDownloadNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => SettingsService.isWifiOnlyDownloadEnabled();

  Future<void> toggle(bool value) async {
    state = AsyncData(value);
    await SettingsService.setWifiOnlyDownloadEnabled(value);
  }
}

final wifiOnlyDownloadProvider =
    AsyncNotifierProvider<WifiOnlyDownloadNotifier, bool>(
      WifiOnlyDownloadNotifier.new,
    );
