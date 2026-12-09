// PBUX-014 regression test:
// resumeAll() must only transition paused tasks to queued.
// Failed tasks must remain failed until an explicit Retry action.
//
// Root cause fixed: downloads_provider.dart `resumeAll()` removed
// `|| s == DownloadStatus.failed` from the predicate.

import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/notification_service.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _FakeConnectivityPlatform extends ConnectivityPlatform {
  final _controller =
      StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      [ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;

  void close() => _controller.close();
}

class _NoOpDao extends DownloadDao {
  @override
  Future<List<DownloadTask>> getAll() async => [];

  @override
  Future<void> insert(DownloadTask task) async {}

  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {}

  @override
  Future<void> update(
    String id,
    double progress,
    String status, {
    String? errorMessage,
    String? filePath,
  }) async {}

  @override
  Future<void> delete(String id) async {}
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> areNotificationsAllowed() async => false;

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<void> showPersistentNotification({
    required List<String> activeDownloads,
  }) async {}

  @override
  Future<void> showCompletionNotification(String title, String body) async {}

  @override
  Future<void> cancelPersistentNotification() async {}
}

class _WifiOnlyDisabledNotifier extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> toggle(bool value) async => state = AsyncData(value);
}

class _FreeSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _StaticFalseNotificationNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => false;

  @override
  Future<void> toggle(bool value) async {}
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

ProviderContainer _makeContainer() {
  return ProviderContainer(
    overrides: [
      downloadDaoProvider.overrideWithValue(_NoOpDao()),
      notificationServiceProvider.overrideWithValue(_FakeNotificationService()),
      wifiOnlyDownloadProvider.overrideWith(_WifiOnlyDisabledNotifier.new),
      subscriptionProvider.overrideWith(_FreeSubscriptionNotifier.new),
      persistentNotificationEnabledProvider
          .overrideWith(_StaticFalseNotificationNotifier.new),
    ],
  );
}

/// Directly injects tasks into notifier state bypassing the engine / DAO.
void _seedTasks(ProviderContainer container, List<DownloadTask> tasks) {
  final notifier = container.read(downloadsListProvider.notifier);
  // ignore: invalid_use_of_protected_member
  notifier.state = tasks;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeConnectivityPlatform connectivity;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    connectivity = _FakeConnectivityPlatform();
    ConnectivityPlatform.instance = connectivity;
  });

  tearDown(() async {
    connectivity.close();
    await Future<void>.delayed(Duration.zero);
  });

  test('resumeAll leaves failed tasks unchanged', () async {
    final container = _makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.whenRestored;

    final paused = DownloadTask(
      id: 'paused-1',
      url: 'https://example.com/a.mp4',
      title: 'A',
      status: DownloadStatus.paused,
    );
    final failed = DownloadTask(
      id: 'failed-1',
      url: 'https://example.com/b.mp4',
      title: 'B',
      status: DownloadStatus.failed,
      errorMessage: 'Network error',
    );

    _seedTasks(container, [paused, failed]);

    await notifier.resumeAll();

    // The paused task must have left the paused state (queued or beyond).
    expect(paused.status.value, isNot(DownloadStatus.paused),
        reason: 'A paused task should no longer be paused after resumeAll');

    // The failed task must remain failed — not silently retried.
    expect(failed.status.value, DownloadStatus.failed,
        reason:
            'resumeAll must not change failed tasks; only explicit Retry does that');
    expect(failed.errorMessage, isNotNull,
        reason: 'Failed task errorMessage must be preserved');
  });

  test('resumeAll on a failed-only queue leaves all tasks unchanged', () async {
    final container = _makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.whenRestored;

    final failed1 = DownloadTask(
      id: 'failed-1',
      url: 'https://example.com/a.mp4',
      title: 'A',
      status: DownloadStatus.failed,
      errorMessage: 'Timeout',
    );
    final failed2 = DownloadTask(
      id: 'failed-2',
      url: 'https://example.com/b.mp4',
      title: 'B',
      status: DownloadStatus.failed,
      errorMessage: 'HTTP 403',
    );

    _seedTasks(container, [failed1, failed2]);

    await notifier.resumeAll();

    expect(failed1.status.value, DownloadStatus.failed,
        reason: 'First failed task must not be retried by resumeAll');
    expect(failed2.status.value, DownloadStatus.failed,
        reason: 'Second failed task must not be retried by resumeAll');
  });

  test('resumeAll does not change completed task status', () async {
    final container = _makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.whenRestored;

    final completed = DownloadTask(
      id: 'completed-1',
      url: 'https://example.com/a.mp4',
      title: 'A',
      status: DownloadStatus.completed,
    );
    final failed = DownloadTask(
      id: 'failed-1',
      url: 'https://example.com/b.mp4',
      title: 'B',
      status: DownloadStatus.failed,
      errorMessage: 'err',
    );

    _seedTasks(container, [completed, failed]);

    await notifier.resumeAll();

    expect(completed.status.value, DownloadStatus.completed,
        reason: 'Completed task must not be affected by resumeAll');
    expect(failed.status.value, DownloadStatus.failed,
        reason: 'Failed task must not be affected by resumeAll');
  });
}
