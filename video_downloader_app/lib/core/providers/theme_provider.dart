import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/core/providers/persisted_preference_state.dart';
import 'package:video_downloader_app/services/settings_service.dart';

class FileThemePreferenceStore implements ThemePreferenceStore {
  @override
  Future<String> read() => SettingsService.getThemeMode();

  @override
  Future<void> write(String value) => SettingsService.setThemeMode(value);
}

final themePreferenceStoreProvider = Provider<ThemePreferenceStore>(
  (_) => FileThemePreferenceStore(),
);

final themePreferenceProvider = NotifierProvider<ThemePreferenceNotifier,
    PersistedPreferenceState<ThemeMode>>(ThemePreferenceNotifier.new);

/// Compatibility projection retained for existing consumers and test fakes.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(themePreferenceProvider).value;

  Future<void> setMode(ThemeMode mode) =>
      ref.read(themePreferenceProvider.notifier).setMode(mode);
}

class ThemePreferenceNotifier
    extends Notifier<PersistedPreferenceState<ThemeMode>> {
  var _mounted = true;
  var _epoch = 0;
  Future<void> _writeTail = Future<void>.value();

  @override
  PersistedPreferenceState<ThemeMode> build() {
    ref.onDispose(() => _mounted = false);
    final epoch = _epoch;
    final initial = const PersistedPreferenceState<ThemeMode>(
      value: ThemeMode.system,
      isLoading: true,
    );
    state = initial;
    unawaited(_hydrate(epoch));
    return initial;
  }

  Future<void> _hydrate(int epoch) async {
    await Future<void>.value();
    try {
      final raw = await ref.read(themePreferenceStoreProvider).read();
      final value = themeModeFromStorage(raw);
      if (!_mounted || epoch != _epoch) return;
      state = PersistedPreferenceState(value: value);
    } catch (_) {
      if (!_mounted || epoch != _epoch) return;
      state = PersistedPreferenceState(
        value: state.value,
        failure: PreferenceFailure.load,
      );
    }
  }

  Future<void> retryLoad() async {
    if (state.isSaving) return;
    final epoch = ++_epoch;
    state = PersistedPreferenceState(value: state.value, isLoading: true);
    await _hydrate(epoch);
  }

  Future<void> setMode(ThemeMode mode) {
    final epoch = ++_epoch;
    final previous = state.value;
    state = PersistedPreferenceState(
      value: previous,
      isSaving: true,
      pendingValue: mode,
    );
    final operation = _writeTail.then<void>(
      (_) => _save(epoch, mode, previous),
      onError: (_, __) => _save(epoch, mode, previous),
    );
    _writeTail = operation.then<void>((_) {}, onError: (_, __) {});
    return operation;
  }

  Future<void> _save(int epoch, ThemeMode mode, ThemeMode previous) async {
    try {
      await ref
          .read(themePreferenceStoreProvider)
          .write(themeModeToStorage(mode));
      if (!_mounted || epoch != _epoch) return;
      state = PersistedPreferenceState(value: mode);
    } catch (_) {
      if (_mounted && epoch == _epoch) {
        state = PersistedPreferenceState(
          value: previous,
          pendingValue: mode,
          failure: PreferenceFailure.save,
        );
      }
      rethrow;
    }
  }
}
