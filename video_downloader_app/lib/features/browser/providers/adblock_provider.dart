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

/// Normalizes a browser host for per-site Shield overrides.
String normalizeShieldHost(String host) {
  var normalized = host.toLowerCase().trim();
  if (normalized.startsWith('www.')) {
    normalized = normalized.substring(4);
  }
  return normalized;
}

/// Checks whether [host] or its parent/subdomain appears in [domains].
bool isHostInShieldDomains(String host, List<String> domains) {
  final normalizedHost = normalizeShieldHost(host);
  if (normalizedHost.isEmpty) return false;
  for (final raw in domains) {
    final d = normalizeShieldHost(raw);
    if (d.isEmpty) continue;
    if (normalizedHost == d ||
        normalizedHost.endsWith('.$d') ||
        d.endsWith('.$normalizedHost')) {
      return true;
    }
  }
  return false;
}

class ShieldLevelNotifier extends Notifier<ShieldLevel> {
  bool _isMounted = true;
  int _revision = 0;

  @override
  ShieldLevel build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return ShieldLevel.standard;
  }

  Future<void> _load() async {
    final revision = _revision;
    try {
      final raw = await SettingsService.getShieldLevel();
      if (_isMounted && revision == _revision) {
        state = raw == 'aggressive'
            ? ShieldLevel.aggressive
            : ShieldLevel.standard;
      }
    } catch (_) {
      // Keep default when platform storage is unavailable (e.g., widget tests).
    }
  }

  Future<void> setLevel(ShieldLevel level) async {
    _revision++;
    state = level;
    try {
      await SettingsService.setShieldLevel(level.name);
    } catch (_) {}
  }
}

final shieldLevelProvider = NotifierProvider<ShieldLevelNotifier, ShieldLevel>(
  ShieldLevelNotifier.new,
);

class TrackingParamStripNotifier extends Notifier<bool> {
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
    try {
      final val = await SettingsService.isTrackingParamStripEnabled();
      if (_isMounted && revision == _revision) state = val;
    } catch (_) {}
  }

  Future<void> toggle(bool value) async {
    _revision++;
    state = value;
    try {
      await SettingsService.setTrackingParamStripEnabled(value);
    } catch (_) {}
  }
}

final trackingParamStripProvider =
    NotifierProvider<TrackingParamStripNotifier, bool>(
      TrackingParamStripNotifier.new,
    );

class FingerprintProtectionNotifier extends Notifier<bool> {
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
    try {
      final val = await SettingsService.isFingerprintProtectionEnabled();
      if (_isMounted && revision == _revision) state = val;
    } catch (_) {}
  }

  Future<void> toggle(bool value) async {
    _revision++;
    state = value;
    try {
      await SettingsService.setFingerprintProtectionEnabled(value);
    } catch (_) {}
  }
}

final fingerprintProtectionProvider =
    NotifierProvider<FingerprintProtectionNotifier, bool>(
      FingerprintProtectionNotifier.new,
    );

class TotalBlockedCountNotifier extends Notifier<int> {
  bool _isMounted = true;
  bool _hydrated = false;
  int _sessionDelta = 0;
  Timer? _persistTimer;

  @override
  int build() {
    ref.onDispose(() {
      _isMounted = false;
      _persistTimer?.cancel();
    });
    _load();
    return 0;
  }

  Future<void> _load() async {
    try {
      final stored = await SettingsService.getTotalBlockedCount();
      if (!_isMounted) return;
      _hydrated = true;
      state = stored + _sessionDelta;
    } catch (_) {
      _hydrated = true;
    }
  }

  void increment([int delta = 1]) {
    if (delta <= 0) return;
    if (!_hydrated) _sessionDelta += delta;
    state += delta;
    _schedulePersist();
  }

  Future<void> reset() async {
    _sessionDelta = 0;
    state = 0;
    _persistTimer?.cancel();
    try {
      await SettingsService.setTotalBlockedCount(0);
    } catch (_) {}
  }

  void _schedulePersist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 500), () async {
      if (!_isMounted) return;
      try {
        await SettingsService.setTotalBlockedCount(state);
      } catch (_) {}
    });
  }
}

final totalBlockedCountProvider =
    NotifierProvider<TotalBlockedCountNotifier, int>(
      TotalBlockedCountNotifier.new,
    );
