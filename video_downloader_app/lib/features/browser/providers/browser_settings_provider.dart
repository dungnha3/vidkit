import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class ClipboardSniffingNotifier extends Notifier<bool> {
  bool _isMounted = true;
  int _revision = 0;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return true;
  }

  Future<void> _load() async {
    final revision = _revision;
    final val = await SettingsService.isClipboardSniffingEnabled();
    if (_isMounted && revision == _revision) state = val;
  }

  Future<void> toggle(bool value) async {
    _revision++;
    state = value;
    await SettingsService.setClipboardSniffingEnabled(value);
  }
}

final clipboardSniffingProvider =
    NotifierProvider<ClipboardSniffingNotifier, bool>(
      ClipboardSniffingNotifier.new,
    );
