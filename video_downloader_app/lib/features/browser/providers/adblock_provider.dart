import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class AdBlockerEnabledNotifier extends Notifier<bool> {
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
    final val = await SettingsService.isAdBlockerEnabled();
    if (_isMounted && revision == _revision) state = val;
  }

  Future<void> toggle(bool value) async {
    _revision++;
    state = value;
    await SettingsService.setAdBlockerEnabled(value);
  }
}

final adBlockerEnabledProvider =
    NotifierProvider<AdBlockerEnabledNotifier, bool>(
      AdBlockerEnabledNotifier.new,
    );

class AdBlockDisabledDomainsNotifier extends Notifier<List<String>> {
  bool _isMounted = true;
  @override
  List<String> build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return [];
  }

  Future<void> _load() async {
    final val = await SettingsService.getAdBlockDisabledDomains();
    if (_isMounted) state = val;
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

final adBlockDisabledDomainsProvider =
    NotifierProvider<AdBlockDisabledDomainsNotifier, List<String>>(
      AdBlockDisabledDomainsNotifier.new,
    );

class PopupBlockDisabledDomainsNotifier extends Notifier<List<String>> {
  bool _isMounted = true;
  @override
  List<String> build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return [];
  }

  Future<void> _load() async {
    final val = await SettingsService.getPopupDisabledDomains();
    if (_isMounted) state = val;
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

final popupBlockDisabledDomainsProvider =
    NotifierProvider<PopupBlockDisabledDomainsNotifier, List<String>>(
      PopupBlockDisabledDomainsNotifier.new,
    );

// AdGuard-style AdBlocker Provider
final adBlockManagerProvider = Provider<AdBlockManager>(
  (ref) => AdBlockManager(),
);
