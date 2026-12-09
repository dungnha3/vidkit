import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/notification_service.dart';

class _Connectivity extends ConnectivityPlatform {
  final _stream = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      [ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _stream.stream;

  Future<void> close() => _stream.close();
}

class _Dao extends DownloadDao {
  @override
  Future<List<DownloadTask>> getAll() async => [];

  @override
  Future<void> insert(DownloadTask task) async {}

  @override
  Future<void> update(
    String id,
    double progress,
    String status, {
    String? filePath,
    String? errorMessage,
  }) async {}

  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {}

  @override
  Future<void> delete(String id) async {}
}

class _Notifications implements NotificationService {
  List<String>? activeDownloads;
  int cancelCalls = 0;

  @override
  Future<void> showPersistentNotification({
    required List<String> activeDownloads,
  }) async {
    this.activeDownloads = List.of(activeDownloads);
  }

  @override
  Future<void> cancelPersistentNotification() async => cancelCalls++;

  @override
  Future<void> showCompletionNotification(String title, String body) async {}

  @override
  Future<bool> areNotificationsAllowed() async => true;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _WifiOnlyDisabled extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;
}

class _FreeSubscription extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _NotificationsEnabled extends PersistentNotificationNotifier {
  @override
  bool build() => true;
}

class _NotificationsDisabled extends PersistentNotificationNotifier {
  @override
  bool build() => false;
}

ProviderContainer _container(
  _Notifications notifications, {
  bool enabled = true,
}) =>
    ProviderContainer(
      overrides: [
        downloadDaoProvider.overrideWithValue(_Dao()),
        notificationServiceProvider.overrideWithValue(notifications),
        wifiOnlyDownloadProvider.overrideWith(_WifiOnlyDisabled.new),
        subscriptionProvider.overrideWith(_FreeSubscription.new),
        persistentNotificationEnabledProvider.overrideWith(
          enabled ? _NotificationsEnabled.new : _NotificationsDisabled.new,
        ),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Connectivity connectivity;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    connectivity = _Connectivity();
    ConnectivityPlatform.instance = connectivity;
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_foreground_task/methods'),
          null,
        );
    await connectivity.close();
  });

  test('persistent notification describes active task truthfully', () async {
    final notifications = _Notifications();
    final container = _container(notifications);
    addTearDown(container.dispose);
    final running = DownloadTask(
      id: 'episode-7',
      url: 'https://example.com/episode',
      title: 'Episode 7',
      status: DownloadStatus.running,
      progress: 42.4,
    );
    final processing = DownloadTask(
      id: 'podcast',
      url: 'https://example.com/podcast',
      title: 'Podcast',
      status: DownloadStatus.converting,
    );
    final starting = DownloadTask(
      id: 'starting',
      url: 'https://example.com/starting',
      title: 'Starting',
      status: DownloadStatus.starting,
      progress: -5,
    );
    final completed = DownloadTask(
      id: 'completed',
      url: 'https://example.com/completed',
      title: 'Completed',
      status: DownloadStatus.completed,
    );
    final paused = DownloadTask(
      id: 'paused',
      url: 'https://example.com/paused',
      title: 'Paused',
      status: DownloadStatus.paused,
    );
    final failed = DownloadTask(
      id: 'failed',
      url: 'https://example.com/failed',
      title: 'Failed',
      status: DownloadStatus.failed,
    );
    final notifier = container.read(downloadsListProvider.notifier);
    // ignore: invalid_use_of_protected_member
    notifier.state = [running, processing, starting, completed, paused, failed];

    notifier.updateNotificationForTesting();
    await Future<void>.delayed(Duration.zero);

    final items = notifications.activeDownloads!;
    expect(items, contains('Episode 7 (42%)'));
    expect(items, contains('Podcast (Đang xử lý)'));
    expect(items, contains('Starting (0%)'));
    expect(items, isNot(contains('Completed')));
    expect(items, isNot(contains('Paused')));
    expect(items, isNot(contains('Failed')));
    expect(items, isNot(contains(' (%)')));
  });

  test('disabled persistent notifications cancel instead of rendering tasks', () async {
    final notifications = _Notifications();
    final container = _container(notifications, enabled: false);
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    // ignore: invalid_use_of_protected_member
    notifier.state = [
      DownloadTask(
        id: 'active',
        url: 'https://example.com/active',
        title: 'Active',
        status: DownloadStatus.running,
      ),
    ];
    notifier.updateNotificationForTesting();
    await Future<void>.delayed(Duration.zero);
    expect(notifications.activeDownloads, isNull);
    expect(notifications.cancelCalls, 1);
  });

  test('stops foreground service when active downloads drop to zero', () async {
    var running = true;
    var stopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_foreground_task/methods'),
          (call) async {
            switch (call.method) {
              case 'isRunningService':
                return running;
              case 'stopService':
                stopCalls++;
                running = false;
                return true;
              default:
                return null;
            }
          },
        );

    final notifications = _Notifications();
    final container = _container(notifications);
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.whenRestored;

    final task = DownloadTask(
      id: 'active-1',
      url: 'https://example.com/a.mp4',
      title: 'A',
      status: DownloadStatus.running,
    );
    // ignore: invalid_use_of_protected_member
    notifier.state = [task];
    notifier.markComplete('active-1');
    await notifier.whenForegroundSynced;

    expect(stopCalls, 1);
    expect(running, isFalse);
  });

  test('skips foreground stop if a new active task starts concurrently', () async {
    final isRunningGate = Completer<bool>();
    var stopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_foreground_task/methods'),
          (call) async {
            switch (call.method) {
              case 'isRunningService':
                return isRunningGate.future;
              case 'stopService':
                stopCalls++;
                return true;
              default:
                return null;
            }
          },
        );

    final notifications = _Notifications();
    final container = _container(notifications);
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.whenRestored;

    // Trigger stop check while state is idle.
    notifier.updateNotificationForTesting();
    await Future<void>.delayed(Duration.zero);

    // Concurrently inject a newly running task before isRunningService settles.
    // ignore: invalid_use_of_protected_member
    notifier.state = [
      DownloadTask(
        id: 'concurrent-1',
        url: 'https://example.com/c.mp4',
        title: 'Concurrent',
        status: DownloadStatus.running,
      ),
    ];
    isRunningGate.complete(true);
    await notifier.whenForegroundSynced;

    expect(stopCalls, 0);
  });

  test('MyTaskHandler timeout stops service and pauses active tasks cleanly', () async {
    var running = true;
    var stopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_foreground_task/methods'),
          (call) async {
            switch (call.method) {
              case 'isRunningService':
                return running;
              case 'stopService':
                stopCalls++;
                running = false;
                return true;
              default:
                return null;
            }
          },
        );

    final handler = MyTaskHandler();
    await handler.onDestroy(DateTime.now(), true);
    expect(stopCalls, 1);

    final notifications = _Notifications();
    final container = _container(notifications);
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.whenRestored;

    final task = DownloadTask(
      id: 'timeout-1',
      url: 'https://example.com/t.mp4',
      title: 'Long Download',
      status: DownloadStatus.running,
    );
    // ignore: invalid_use_of_protected_member
    notifier.state = [task];

    await notifier.handleForegroundTaskDataForTesting({
      'type': 'foreground_timeout',
    });

    expect(task.status.value, DownloadStatus.paused);
  });
}
