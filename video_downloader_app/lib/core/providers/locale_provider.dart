import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/core/providers/persisted_preference_state.dart';

class SharedPreferencesLocalePreferenceStore implements LocalePreferenceStore {
  SharedPreferencesLocalePreferenceStore(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<String?> read() async => _preferences.getString(_localeKey);

  @override
  Future<void> write(String value) async {
    if (!await _preferences.setString(_localeKey, value)) {
      throw StateError('Could not persist locale preference');
    }
  }
}

const _localeKey = 'app_locale';

final localePreferenceStoreProvider = Provider<LocalePreferenceStore>(
  (_) => _AsyncSharedPreferencesLocaleStore(),
);

class _AsyncSharedPreferencesLocaleStore implements LocalePreferenceStore {
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<String?> read() async => (await _prefs).getString(_localeKey);

  @override
  Future<void> write(String value) async {
    if (!await (await _prefs).setString(_localeKey, value)) {
      throw StateError('Could not persist locale preference');
    }
  }
}

final localePreferenceProvider = NotifierProvider<LocalePreferenceNotifier,
    PersistedPreferenceState<Locale>>(LocalePreferenceNotifier.new);

/// Compatibility projection retained for existing consumers and test fakes.
final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => ref.watch(localePreferenceProvider).value;

  Future<void> setLocale(Locale locale) =>
      ref.read(localePreferenceProvider.notifier).setLocale(locale);
}

class LocalePreferenceNotifier
    extends Notifier<PersistedPreferenceState<Locale>> {
  var _mounted = true;
  var _epoch = 0;
  Future<void> _writeTail = Future<void>.value();

  @override
  PersistedPreferenceState<Locale> build() {
    ref.onDispose(() => _mounted = false);
    const initialLocale = Locale('vi');
    Intl.defaultLocale = initialLocale.toLanguageTag();
    final initial = const PersistedPreferenceState<Locale>(
      value: initialLocale,
      isLoading: true,
    );
    unawaited(_hydrate(_epoch));
    return initial;
  }

  Future<void> _hydrate(int epoch) async {
    await Future<void>.value();
    try {
      final raw = await ref.read(localePreferenceStoreProvider).read();
      final value = raw == null || raw.trim().isEmpty
          ? const Locale('vi')
          : localeFromStorage(raw);
      if (!_mounted || epoch != _epoch) return;
      Intl.defaultLocale = value.toLanguageTag();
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

  Future<void> setLocale(Locale locale) {
    if (!supportedPreferenceLocales.contains(locale.languageCode) ||
        locale.countryCode != null) {
      return Future.error(ArgumentError('Unsupported locale'));
    }
    final epoch = ++_epoch;
    final previous = state.value;
    state = PersistedPreferenceState(
      value: previous,
      isSaving: true,
      pendingValue: locale,
    );
    final operation = _writeTail.then<void>(
      (_) => _save(epoch, locale, previous),
      onError: (_, __) => _save(epoch, locale, previous),
    );
    _writeTail = operation.then<void>((_) {}, onError: (_, __) {});
    return operation;
  }

  Future<void> _save(int epoch, Locale locale, Locale previous) async {
    try {
      await ref
          .read(localePreferenceStoreProvider)
          .write(locale.toLanguageTag());
      if (!_mounted || epoch != _epoch) return;
      Intl.defaultLocale = locale.toLanguageTag();
      state = PersistedPreferenceState(value: locale);
    } catch (_) {
      if (_mounted && epoch == _epoch) {
        state = PersistedPreferenceState(
          value: previous,
          pendingValue: locale,
          failure: PreferenceFailure.save,
        );
      }
      rethrow;
    }
  }
}
