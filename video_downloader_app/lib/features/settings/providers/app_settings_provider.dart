import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/analytics_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class ChameleonModeNotifier extends Notifier<bool> {
  bool _isMounted = true;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return false;
  }

  Future<void> _load() async {
    final val = await SettingsService.isChameleonUnlocked();
    if (_isMounted) state = val;
  }

  Future<void> toggle(bool value) async {
    state = value;
    await SettingsService.setChameleonUnlocked(value);
  }
}

final chameleonModeProvider =
    NotifierProvider<ChameleonModeNotifier, bool>(ChameleonModeNotifier.new);

class OnboardingCompletedNotifier extends Notifier<bool> {
  bool _isMounted = true;
  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _load();
    return false;
  }

  Future<void> _load() async {
    final val = await SettingsService.isOnboardingCompleted();
    if (_isMounted) state = val;
  }

  Future<void> setCompleted(bool value) async {
    state = value;
    await SettingsService.setOnboardingCompleted(value);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
        OnboardingCompletedNotifier.new);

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

final analyticsEnabledProvider =
    NotifierProvider<AnalyticsEnabledNotifier, bool>(
        AnalyticsEnabledNotifier.new);

class PersistentNotificationNotifier extends Notifier<bool> {
  @override
  bool build() {
    return true; // Default to true
  }

  void toggle(bool value) {
    state = value;
  }
}

final persistentNotificationEnabledProvider =
    NotifierProvider<PersistentNotificationNotifier, bool>(
        PersistentNotificationNotifier.new);
