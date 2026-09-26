import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/widgets/download_notification_permission_prompt.dart';

class _MemoryNotificationSetting extends PersistentNotificationNotifier {
  _MemoryNotificationSetting(this.initialValue, {this.throwOnToggle = false});

  final bool initialValue;
  final bool throwOnToggle;

  @override
  bool build() => initialValue;

  @override
  Future<void> toggle(bool value) async {
    if (throwOnToggle) {
      throw const FileSystemException('Cannot write settings file');
    }
    state = value;
  }
}

class _FakeNotificationService implements NotificationService {
  _FakeNotificationService({
    required this.allowed,
    required this.requestResult,
    this.throwOnRequest = false,
  });

  bool allowed;
  final bool requestResult;
  final bool throwOnRequest;
  int permissionRequests = 0;

  @override
  Future<bool> areNotificationsAllowed() async => allowed;

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    if (throwOnRequest) throw StateError('Platform permission unavailable');
    allowed = requestResult;
    return requestResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<ProviderContainer> pumpHost(
    WidgetTester tester, {
    required _FakeNotificationService service,
    required bool notificationsEnabled,
    required VoidCallback onPrepared,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationServiceProvider.overrideWithValue(service),
          persistentNotificationEnabledProvider.overrideWith(
            () => _MemoryNotificationSetting(notificationsEnabled),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: Consumer(
                builder: (context, ref, child) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        await DownloadNotificationPermissionPrompt.prepareForDownload(
                          context,
                          ref,
                        );
                        onPrepared();
                      },
                      child: const Text('Start download'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final granted =
                            await DownloadNotificationPermissionPrompt.request(
                              context,
                              ref,
                            );
                        if (granted) {
                          await ref
                              .read(
                                persistentNotificationEnabledProvider.notifier,
                              )
                              .toggle(true);
                        }
                      },
                      child: const Text('Enable notifications'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return ProviderScope.containerOf(
      tester.element(find.text('Start download')),
    );
  }

  testWidgets(
    'declining the download rationale disables alerts without blocking download',
    (tester) async {
      final service = _FakeNotificationService(
        allowed: false,
        requestResult: true,
      );
      var prepared = 0;
      final container = await pumpHost(
        tester,
        service: service,
        notificationsEnabled: true,
        onPrepared: () => prepared++,
      );

      await tester.tap(find.text('Start download'));
      await tester.pumpAndSettle();

      expect(find.text('Stay updated on downloads'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(service.permissionRequests, 0);

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(prepared, 1);
      expect(container.read(persistentNotificationEnabledProvider), isFalse);
      expect(service.permissionRequests, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Settings enables alerts only after permission is granted', (
    tester,
  ) async {
    final service = _FakeNotificationService(
      allowed: false,
      requestResult: true,
    );
    final container = await pumpHost(
      tester,
      service: service,
      notificationsEnabled: false,
      onPrepared: () {},
    );

    await tester.tap(find.text('Enable notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(service.permissionRequests, 1);
    expect(container.read(persistentNotificationEnabledProvider), isTrue);
  });

  testWidgets('permission SDK failure never blocks the download', (
    tester,
  ) async {
    final service = _FakeNotificationService(
      allowed: false,
      requestResult: false,
      throwOnRequest: true,
    );
    var prepared = 0;
    final container = await pumpHost(
      tester,
      service: service,
      notificationsEnabled: true,
      onPrepared: () => prepared++,
    );

    await tester.tap(find.text('Start download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(prepared, 1);
    expect(container.read(persistentNotificationEnabledProvider), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'settings persistence failure when disabling alerts never blocks the download',
    (tester) async {
      final service = _FakeNotificationService(
        allowed: false,
        requestResult: false,
      );
      var prepared = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationServiceProvider.overrideWithValue(service),
            persistentNotificationEnabledProvider.overrideWith(
              () => _MemoryNotificationSetting(true, throwOnToggle: true),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, child) => ElevatedButton(
                  onPressed: () async {
                    await DownloadNotificationPermissionPrompt.prepareForDownload(
                      context,
                      ref,
                    );
                    prepared++;
                  },
                  child: const Text('Start download'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Start download'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(prepared, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
