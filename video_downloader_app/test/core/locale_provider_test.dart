// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';

// Tests cho LocaleNotifier.
// Logic quan trọng:
// - Mặc định là 'vi' (Tiếng Việt)
// - Sau khi setLocale(), state thay đổi ngay lập tức
// - Locale được lưu vào SharedPreferences và load lại khi khởi động
void main() {
  setUp(() {
    // Reset SharedPreferences trước mỗi test để không bị nhiễm từ test trước
    SharedPreferences.setMockInitialValues({});
  });

  group('LocaleNotifier', () {
    test('initial state defaults to Vietnamese ("vi")', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(localeProvider).languageCode, 'vi');
    });

    test('setLocale updates state immediately to English', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(localeProvider.notifier).setLocale(const Locale('en'));

      expect(container.read(localeProvider).languageCode, 'en');
    });

    test('setLocale updates state to Spanish', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(localeProvider.notifier).setLocale(const Locale('es'));

      expect(container.read(localeProvider).languageCode, 'es');
    });

    test('setLocale persists to SharedPreferences', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(localeProvider.notifier).setLocale(const Locale('zh'));

      // Verify it was saved
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_locale'), 'zh');
    });

    test('notifier loads persisted locale on creation', () async {
      // Arrange: pre-seed SharedPreferences với locale 'en'
      SharedPreferences.setMockInitialValues({'app_locale': 'en'});

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Read once to trigger build()
      container.read(localeProvider);

      // Allow async _loadLocale() to complete
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // After loading, state should be 'en', not default 'vi'
      expect(container.read(localeProvider).languageCode, 'en');
    });

    test('switching locale multiple times tracks final value', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(localeProvider.notifier).setLocale(const Locale('en'));
      await container.read(localeProvider.notifier).setLocale(const Locale('hi'));
      await container.read(localeProvider.notifier).setLocale(const Locale('vi'));

      expect(container.read(localeProvider).languageCode, 'vi');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_locale'), 'vi');
    });
  });
}
