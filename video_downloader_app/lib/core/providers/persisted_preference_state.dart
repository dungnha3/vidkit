import 'package:flutter/material.dart';

enum PreferenceFailure { load, save }

class PersistedPreferenceState<T> {
  const PersistedPreferenceState({
    required this.value,
    this.isLoading = false,
    this.isSaving = false,
    this.pendingValue,
    this.failure,
  });

  final T value;
  final bool isLoading;
  final bool isSaving;
  final T? pendingValue;
  final PreferenceFailure? failure;
}

abstract interface class ThemePreferenceStore {
  Future<String> read();
  Future<void> write(String value);
}

abstract interface class LocalePreferenceStore {
  Future<String?> read();
  Future<void> write(String value);
}

String themeModeToStorage(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'system',
  ThemeMode.light => 'light',
  ThemeMode.dark => 'dark',
};

ThemeMode themeModeFromStorage(String value) => switch (value.trim()) {
  'system' => ThemeMode.system,
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => throw FormatException('Unsupported theme mode'),
};

const supportedPreferenceLocales = <String>{'vi', 'en', 'es', 'zh', 'hi'};

Locale localeFromStorage(String value) {
  final normalized = value.trim().replaceAll('_', '-');
  final parts = normalized.split('-');
  if (parts.length > 2 || parts.first.isEmpty) {
    throw FormatException('Unsupported locale');
  }
  final languageCode = parts.first.toLowerCase();
  if (!supportedPreferenceLocales.contains(languageCode)) {
    throw FormatException('Unsupported locale');
  }
  return parts.length == 1
      ? Locale(languageCode)
      : Locale(languageCode, parts[1].toUpperCase());
}
