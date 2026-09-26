import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/core/providers/persisted_preference_state.dart';
import 'package:video_downloader_app/core/providers/theme_provider.dart';

class _ThemeStore implements ThemePreferenceStore {
  _ThemeStore(this.readValue);

  String readValue;
  final writes = <String>[];
  Object? readError;
  Object? writeError;
  Completer<String>? pendingRead;
  Completer<void>? pendingWrite;

  @override
  Future<String> read() async {
    if (pendingRead case final completer?) return completer.future;
    if (readError case final error?) throw error;
    return readValue;
  }

  @override
  Future<void> write(String value) async {
    writes.add(value);
    if (pendingWrite case final completer?) return completer.future;
    if (writeError case final error?) throw error;
    readValue = value;
  }
}

class _LocaleStore implements LocalePreferenceStore {
  String? readValue;
  final writes = <String>[];
  Object? readError;
  Object? writeError;
  Completer<String?>? pendingRead;
  Completer<void>? pendingWrite;

  @override
  Future<String?> read() async {
    if (pendingRead case final completer?) return completer.future;
    if (readError case final error?) throw error;
    return readValue;
  }

  @override
  Future<void> write(String value) async {
    writes.add(value);
    if (pendingWrite case final completer?) return completer.future;
    if (writeError case final error?) throw error;
    readValue = value;
  }
}

void main() {
  test('theme hydration success and load failure are explicit', () async {
    final store = _ThemeStore('dark');
    final container = _container(themeStore: store);
    addTearDown(container.dispose);

    final initial = container.read(themePreferenceProvider);
    expect(initial.isLoading, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(themePreferenceProvider).value, ThemeMode.dark);

    store.readError = StateError('disk');
    await container.read(themePreferenceProvider.notifier).retryLoad();
    expect(
      container.read(themePreferenceProvider).failure,
      PreferenceFailure.load,
    );
  });

  test('failed theme save retains prior value and pending choice', () async {
    final store = _ThemeStore('system')..writeError = StateError('disk');
    final container = _container(themeStore: store);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    await expectLater(
      container.read(themePreferenceProvider.notifier).setMode(ThemeMode.dark),
      throwsA(isA<StateError>()),
    );
    final state = container.read(themePreferenceProvider);
    expect(state.value, ThemeMode.system);
    expect(state.pendingValue, ThemeMode.dark);
    expect(state.failure, PreferenceFailure.save);
    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test('explicit theme selection supersedes pending hydration', () async {
    final store = _ThemeStore('dark')
      ..pendingRead = Completer<String>();
    final container = _container(themeStore: store);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    await container.read(themePreferenceProvider.notifier).setMode(ThemeMode.light);
    store.pendingRead!.complete('dark');
    await Future<void>.delayed(Duration.zero);
    expect(container.read(themePreferenceProvider).value, ThemeMode.light);
  });

  test('theme writes are FIFO and a failed write does not poison the tail', () async {
    final store = _ThemeStore('system');
    final firstWrite = Completer<void>();
    store.pendingWrite = firstWrite;
    final container = _container(themeStore: store);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    final first = container.read(themePreferenceProvider.notifier).setMode(ThemeMode.light);
    final second = container.read(themePreferenceProvider.notifier).setMode(ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);
    expect(store.writes, ['light']);
    final firstExpectation = expectLater(first, throwsA(isA<StateError>()));
    firstWrite.completeError(StateError('first failed'));
    store.pendingWrite = null;
    await firstExpectation;
    await second;
    expect(store.writes, ['light', 'dark']);
    expect(container.read(themePreferenceProvider).value, ThemeMode.dark);
  });

  test('failed locale save leaves Intl and derived locale unchanged', () async {
    final store = _LocaleStore()..readValue = 'vi';
    final container = _container(localeStore: store);
    addTearDown(container.dispose);
    container.read(localePreferenceProvider);
    await Future<void>.delayed(Duration.zero);
    expect(Intl.defaultLocale, 'vi');
    store.writeError = StateError('disk');

    await expectLater(
      container
          .read(localePreferenceProvider.notifier)
          .setLocale(const Locale('en')),
      throwsA(isA<StateError>()),
    );
    final state = container.read(localePreferenceProvider);
    expect(state.value, const Locale('vi'));
    expect(state.pendingValue, const Locale('en'));
    expect(state.failure, PreferenceFailure.save);
    expect(container.read(localeProvider), const Locale('vi'));
    expect(Intl.defaultLocale, 'vi');
  });

  test('malformed locale load becomes an explicit load failure', () async {
    final store = _LocaleStore()..readValue = 'xx';
    final container = _container(localeStore: store);
    addTearDown(container.dispose);
    container.read(localePreferenceProvider);
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(localePreferenceProvider).failure,
      PreferenceFailure.load,
    );
    expect(container.read(localeProvider), const Locale('vi'));
  });
}

ProviderContainer _container({
  _ThemeStore? themeStore,
  _LocaleStore? localeStore,
}) {
  return ProviderContainer(
    overrides: [
      if (themeStore != null)
        themePreferenceStoreProvider.overrideWithValue(themeStore),
      if (localeStore != null)
        localePreferenceStoreProvider.overrideWithValue(localeStore),
    ],
  );
}
