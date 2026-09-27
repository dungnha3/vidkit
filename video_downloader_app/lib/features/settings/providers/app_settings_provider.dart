import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/services/analytics_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class OnboardingCompletedNotifier extends AsyncNotifier<bool> {
  @override
  FutureOr<bool> build() async {
    return SettingsService.isOnboardingCompleted();
  }

  Future<void> setCompleted(bool value) async {
    await SettingsService.setOnboardingCompleted(value);
    state = AsyncData(value);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => SettingsService.isOnboardingCompleted());
  }
}

final onboardingCompletedProvider =
    AsyncNotifierProvider<OnboardingCompletedNotifier, bool>(
      OnboardingCompletedNotifier.new,
    );

class AnalyticsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.watch(analyticsConsentServiceProvider).analyticsEnabled;
  }

  Future<void> toggle(bool value) async {
    if (state == value) return;
    await ref.read(analyticsConsentServiceProvider).setAnalyticsEnabled(value);
    state = value;
  }
}

final analyticsConsentServiceProvider = Provider<AnalyticsConsentService>(
  (_) => AnalyticsService.instance,
);

final analyticsEnabledProvider =
    NotifierProvider<AnalyticsEnabledNotifier, bool>(
      AnalyticsEnabledNotifier.new,
    );

class PersistentNotificationNotifier extends Notifier<bool> {
  bool _isMounted = true;
  int _revision = 0;
  Future<void>? _loadFuture;

  @visibleForTesting
  Future<void> get whenLoaded => _loadFuture ?? Future<void>.value();

  @override
  bool build() {
    ref.onDispose(() => _isMounted = false);
    _loadFuture = _load();
    return true;
  }

  Future<void> _load() async {
    final revision = _revision;
    final value = await SettingsService.isPersistentNotificationEnabled();
    if (_isMounted && revision == _revision) state = value;
  }

  Future<void> toggle(bool value) async {
    _revision++;
    state = value;
    await SettingsService.setPersistentNotificationEnabled(value);
  }
}

final persistentNotificationEnabledProvider =
    NotifierProvider<PersistentNotificationNotifier, bool>(
      PersistentNotificationNotifier.new,
    );
