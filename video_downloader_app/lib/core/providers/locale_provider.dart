import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  static const _localeKey = 'app_locale';

  @override
  Locale build() {
    bool isMounted = true;
    ref.onDispose(() => isMounted = false);

    // Initial default
    const initialLocale = Locale('vi');
    Intl.defaultLocale = initialLocale.toLanguageTag();

    // Load asynchronously after first build
    Future(() async {
      final prefs = await SharedPreferences.getInstance();
      final savedLocale = prefs.getString(_localeKey);
      if (savedLocale != null && isMounted) {
        final parts = savedLocale.split('-');
        final loadedLocale = parts.length > 1 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
        Intl.defaultLocale = loadedLocale.toLanguageTag();
        state = loadedLocale;
      }
    });

    return initialLocale;
  }

  Future<void> setLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.toLanguageTag());
    Intl.defaultLocale = locale.toLanguageTag();
    state = locale;
  }
}
