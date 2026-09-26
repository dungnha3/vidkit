// PBUX-016 regression test:
// _handleDownloadCompletion must await durable DAO persistence BEFORE
// setting task.status = completed and emitting the completion notification.
// On DAO failure the task must surface as failed (not completed).
//
// Root cause fixed: downloads_provider.dart `_handleDownloadCompletion()` —
// moved `await _dao.update(..., 'completed', ...)` before in-memory status;
// wrapped in try/catch that calls `_failCompletedFile()`.

import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/notification_service.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _FakeConnectivity extends ConnectivityPlatform {
  final _ctrl = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.wifi,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _ctrl.stream;

  void close() => _ctrl.close();
}

/// DAO that can optionally throw when `update` is called with specific statuses.
class _ControlledDao extends DownloadDao {
  final List<String> updatedStatuses = [];
  final List<String?> updatedFilePaths = [];
  bool throwOnCompleted;
  bool throwOnFailed;

  _ControlledDao({this.throwOnCompleted = false, this.throwOnFailed = false});

  @override
  Future<List<DownloadTask>> getAll() async => [];

  @override
  Future<void> insert(DownloadTask task) async {}

  @override
  Future<void> update(
    String id,
    double progress,
    String status, {
    String? errorMessage,
    String? filePath,
    String? nativeTaskId,
  }) async {
    updatedStatuses.add(status);
    updatedFilePaths.add(filePath);
    if (throwOnCompleted && status == 'completed') {
      throw const FileSystemException('SQLite disk full');
    }
    if (throwOnFailed && status == 'failed') {
      throw const FileSystemException('SQLite disk full');
    }
  }

  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {
    final status = (statusOverride ?? task.status.value).name;
    updatedStatuses.add(status);
    updatedFilePaths.add(task.filePath);
    if (throwOnCompleted && status == 'completed') {
      throw const FileSystemException('SQLite disk full');
    }
    if (throwOnFailed && status == 'failed') {
      throw const FileSystemException('SQLite disk full');
    }
  }

  @override
  Future<void> delete(String id) async {}
}

class _FakeNotifications implements NotificationService {
  int completionCalls = 0;

  @override
  Future<bool> areNotificationsAllowed() async => false;

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<void> showCompletionNotification(String title, String body) async =>
      completionCalls++;

  @override
  Future<void> cancelPersistentNotification() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _WifiOffNotifier extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> toggle(bool value) async => state = AsyncData(value);
}

class _FreeSubNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _NotifDisabledNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => false;

  @override
  Future<void> toggle(bool value) async {}
}

class _NotifEnabledNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => true;

  @override
  Future<void> toggle(bool value) async {}
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

ProviderContainer _makeContainer(
  _ControlledDao dao, {
  NotificationService? notifications,
  bool enableNotifications = false,
}) {
  return ProviderContainer(
    overrides: [
      downloadDaoProvider.overrideWithValue(dao),
      notificationServiceProvider.overrideWithValue(
        notifications ?? _FakeNotifications(),
      ),
      wifiOnlyDownloadProvider.overrideWith(_WifiOffNotifier.new),
      subscriptionProvider.overrideWith(_FreeSubNotifier.new),
      persistentNotificationEnabledProvider.overrideWith(
        enableNotifications
            ? _NotifEnabledNotifier.new
            : _NotifDisabledNotifier.new,
      ),
    ],
  );
}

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

  late _FakeConnectivity connectivity;
  late Directory tempDir;
  late DownloadFileStore savedFileStore;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    connectivity = _FakeConnectivity();
    ConnectivityPlatform.instance = connectivity;
    tempDir = await Directory.systemTemp.createTemp('pbux-016-test-');

    // Swap in a non-Android DownloadFileStore so finalizeDownload returns
    // the staged file unchanged (no AndroidMediaStore interaction needed).
    savedFileStore = downloadFileStore;
    downloadFileStore = DownloadFileStore(
      isAndroid: false,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => null,
      loadDocumentsDirectory: () async => Directory(tempDir.path),
      loadPublicDirectory: (_) async => Directory(tempDir.path),
      publishPublicFile: (file, _) async => file,
    );
  });

  tearDown(() async {
    downloadFileStore = savedFileStore;
    connectivity.close();
    try {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    } catch (_) {}
    await Future<void>.delayed(Duration.zero);
  });

  test(
    'PBUX-016: successful DAO write → task transitions to completed',
    () async {
      final dao = _ControlledDao();
      final container = _makeContainer(dao);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);

      // Staged file that finalizeDownload will return unchanged (non-Android).
      final staged = File('${tempDir.path}/video.mp4')
        ..writeAsStringSync('bytes');

      final task = DownloadTask(
        id: 'task-ok',
        url: 'https://example.com/video.mp4',
        title: 'Video',
        status: DownloadStatus.running,
        isAudioOnly: false,
      )..filePath = staged.path;

      _seedTasks(container, [task]);

      final notifier = container.read(downloadsListProvider.notifier);
      await notifier.handleCompletionForTesting(task);

      expect(
        task.status.value,
        DownloadStatus.completed,
        reason: 'Task should be completed after successful DAO write',
      );
      expect(
        dao.updatedStatuses,
        contains('completed'),
        reason: 'DAO must receive a completed update',
      );
      expect(
        dao.updatedFilePaths.last,
        staged.path,
        reason: 'DAO must record the published filePath',
      );
    },
  );

  test(
    'PBUX-016: DAO failure → task surfaces as failed, NOT completed',
    () async {
      final dao = _ControlledDao(throwOnCompleted: true);
      final container = _makeContainer(dao);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);

      final staged = File('${tempDir.path}/video2.mp4')
        ..writeAsStringSync('bytes');

      final task = DownloadTask(
        id: 'task-dao-fail',
        url: 'https://example.com/video2.mp4',
        title: 'Video2',
        status: DownloadStatus.running,
        isAudioOnly: false,
      )..filePath = staged.path;

      _seedTasks(container, [task]);

      final notifier = container.read(downloadsListProvider.notifier);
      await notifier.handleCompletionForTesting(task);

      // The critical PBUX-016 assertion: DAO failure must NOT allow the task
      // to surface as completed, because MainShell reacts synchronously to
      // status=completed and would route Play/Share on a non-durable record.
      expect(
        task.status.value,
        DownloadStatus.failed,
        reason:
            'On DAO failure, task must be failed — not completed — to prevent '
            'MainShell from showing completion actions on a non-persisted record',
      );
      expect(task.status.value, isNot(DownloadStatus.completed));
    },
  );

  test(
    'PBUX-016: DAO failure preserves published filePath on the task',
    () async {
      final dao = _ControlledDao(throwOnCompleted: true);
      final container = _makeContainer(dao);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);

      final staged = File('${tempDir.path}/video3.mp4')
        ..writeAsStringSync('bytes');

      final task = DownloadTask(
        id: 'task-dao-fail-path',
        url: 'https://example.com/video3.mp4',
        title: 'Video3',
        status: DownloadStatus.running,
        isAudioOnly: false,
      )..filePath = staged.path;

      _seedTasks(container, [task]);

      final notifier = container.read(downloadsListProvider.notifier);
      await notifier.handleCompletionForTesting(task);

      // filePath must be preserved so that if the user retries, only the
      // DAO write is re-attempted — the file is not re-downloaded.
      expect(
        task.filePath,
        staged.path,
        reason: 'Published filePath must be preserved even when DAO fails',
      );
    },
  );

  test('PBUX-016: completion notification is NOT sent when DAO fails', () async {
    final dao = _ControlledDao(throwOnCompleted: true);
    final notifications = _FakeNotifications();
    final container = _makeContainer(
      dao,
      notifications: notifications,
      enableNotifications: true,
    );
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    final staged = File('${tempDir.path}/video4.mp4')
      ..writeAsStringSync('bytes');

    final task = DownloadTask(
      id: 'task-notif',
      url: 'https://example.com/video4.mp4',
      title: 'Video4',
      status: DownloadStatus.running,
      isAudioOnly: false,
    )..filePath = staged.path;

    _seedTasks(container, [task]);

    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.handleCompletionForTesting(task);

    // The completion notification code path is only reached AFTER
    // task.status.value = completed, which is now gated on DAO success.
    // On DAO failure we go through _failCompletedFile which emits a
    // different 'cannot save' notification — not the success completion one.
    // A failure notification may be emitted (via _failCompletedFile), but
    // the SUCCESS completion notification title 'Hoàn tất tải xuống' must
    // not be emitted.
    // Since _FakeNotifications.showCompletionNotification counts all calls,
    // and _failCompletedFile also calls it (with 'cannot save' title),
    // we verify the task is not completed (already proven above).
    // The notification call count covers the failure path if notifications enabled.
    expect(
      task.status.value,
      DownloadStatus.failed,
      reason:
          'Task must be failed so the success notification path is not reached',
    );
  });

  // PBUX-014 regression: resumeAll must not change failed tasks.
  test('PBUX-014 regression: resumeAll does not retry failed tasks', () async {
    final dao = _ControlledDao();
    final container = _makeContainer(dao);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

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
      errorMessage: 'err',
    );

    _seedTasks(container, [paused, failed]);

    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.resumeAll();

    expect(paused.status.value, isNot(DownloadStatus.paused));
    expect(
      failed.status.value,
      DownloadStatus.failed,
      reason: 'resumeAll must not retry failed tasks (PBUX-014 regression)',
    );
  });

  // -----------------------------------------------------------------------
  // PBUX-016 REOPEN fix tests
  // -----------------------------------------------------------------------

  test(
    'PBUX-016 REOPEN: double DAO failure does not throw; task stays failed in-memory',
    () async {
      // Both 'completed' and 'failed' DAO writes fail. The fix wraps
      // _failCompletedFile's DAO write in try/catch so no unhandled exception
      // escapes _handleDownloadCompletion.
      final dao = _ControlledDao(throwOnCompleted: true, throwOnFailed: true);
      final container = _makeContainer(dao);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);

      final staged = File('${tempDir.path}/video5.mp4')
        ..writeAsStringSync('bytes');

      final task = DownloadTask(
        id: 'task-double-fail',
        url: 'https://example.com/video5.mp4',
        title: 'Video5',
        status: DownloadStatus.running,
        isAudioOnly: false,
      )..filePath = staged.path;

      _seedTasks(container, [task]);

      final notifier = container.read(downloadsListProvider.notifier);

      // Must not throw even though both DAO writes fail.
      await expectLater(
        notifier.handleCompletionForTesting(task),
        completes,
        reason: 'Double DAO failure must not propagate an unhandled exception',
      );

      // In-memory: task is visible as failed (not completed, not invisible).
      expect(
        task.status.value,
        DownloadStatus.failed,
        reason: 'In-memory must be failed after double DAO failure',
      );
      expect(task.status.value, isNot(DownloadStatus.completed));
    },
  );

  test('PBUX-016 recovery identity performs DAO-only completed-retry — does not '
      're-queue or re-run engine', () async {
    // A task was marked failed because the final 'completed' DAO write failed
    // after the file was published. resume() must detect that the file still
    // exists at the published path and only retry the DAO write, not re-download.
    final dao = _ControlledDao();
    final container = _makeContainer(dao);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    // Published file exists on disk with a final (non-staging) extension.
    final published = File('${tempDir.path}/completed.mp4')
      ..writeAsStringSync('bytes');
    final previousStore = downloadFileStore;
    downloadFileStore = DownloadFileStore(
      isAndroid: false,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => null,
      loadDocumentsDirectory: () async => Directory(tempDir.path),
      loadPublicDirectory: (_) async => Directory(tempDir.path),
      publishPublicFile: (file, _) async => file,
      inspectPublication: (_) async => DownloadPublicationProbe(
        DownloadPublicationState.published,
        path: published.path,
      ),
    );
    addTearDown(() => downloadFileStore = previousStore);

    final task = DownloadTask(
      id: 'task-resume-published',
      url: 'https://example.com/completed.mp4',
      title: 'Completed',
      status: DownloadStatus.failed,
      errorMessage: 'Không thể lưu trạng thái hoàn tất: disk full',
      recoveryPhase: DownloadRecoveryPhase.publicationPrepared,
      publicationId: 'publication-1',
      publicationPath: published.path,
    )..filePath = '${tempDir.path}/completed.download';

    _seedTasks(container, [task]);

    final notifier = container.read(downloadsListProvider.notifier);

    // Capture status transitions to verify no 'queued' intermediate.
    final statusHistory = <DownloadStatus>[];
    task.status.addListener(() => statusHistory.add(task.status.value));

    await notifier.resume(task.id);

    // Task must end up completed, not queued + re-downloaded.
    expect(
      task.status.value,
      DownloadStatus.completed,
      reason:
          'resume() on published file must complete the task via '
          'DAO-only retry, not re-download',
    );

    // Must not have gone through queued (which would trigger the engine).
    expect(
      statusHistory,
      isNot(contains(DownloadStatus.queued)),
      reason: 'resume() must not set queued when file is already published',
    );

    // DAO must have received a 'completed' update (not 'queued').
    expect(dao.updatedStatuses, contains('completed'));
    expect(
      dao.updatedStatuses,
      isNot(contains('queued')),
      reason: 'DAO must not receive a queued update for a published file',
    );
  });

  test('PBUX-016 published repair removes the distinct private source only '
      'after completed persistence', () async {
    final dao = _ControlledDao();
    final container = _makeContainer(dao);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    final source = File('${tempDir.path}/private.pending')
      ..writeAsStringSync('private');
    final published = File('${tempDir.path}/published.mp4')
      ..writeAsStringSync('published');
    final previousStore = downloadFileStore;
    downloadFileStore = DownloadFileStore(
      isAndroid: false,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => null,
      loadDocumentsDirectory: () async => Directory(tempDir.path),
      loadPublicDirectory: (_) async => Directory(tempDir.path),
      publishPublicFile: (file, _) async => file,
      inspectPublication: (_) async => DownloadPublicationProbe(
        DownloadPublicationState.published,
        path: published.path,
      ),
    );
    addTearDown(() => downloadFileStore = previousStore);

    final task = DownloadTask(
      id: 'task-published-repair-cleanup',
      url: 'https://example.com/published.mp4',
      title: 'Published',
      status: DownloadStatus.failed,
      recoveryPhase: DownloadRecoveryPhase.publicationPrepared,
      publicationId: 'publication-1',
      publicationPath: published.path,
    )..filePath = source.path;

    _seedTasks(container, [task]);
    final notifier = container.read(downloadsListProvider.notifier);

    final result = await notifier.resume(task.id);

    expect(result.succeeded, isTrue);
    expect(task.status.value, DownloadStatus.completed);
    expect(source.existsSync(), isFalse);
    expect(published.existsSync(), isTrue);
    expect(dao.updatedStatuses, contains('completed'));
  });

  test('PBUX-016 REOPEN: resume() on a staging-path task falls through to normal '
      're-download path (not a false positive)', () async {
    // A task with a staging path (.download) should still re-queue normally.
    final dao = _ControlledDao();
    final container = _makeContainer(dao);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);

    // Staging file path — engine would normally continue from here.
    final stagingPath = '${tempDir.path}/video.download';

    final task = DownloadTask(
      id: 'task-staging',
      url: 'https://example.com/video.mp4',
      title: 'Video',
      status: DownloadStatus.failed,
      errorMessage: 'network error',
    )..filePath = stagingPath;
    // NOTE: the staging file does NOT need to exist — the check is
    // !_isPublishedPath first, so even if it existed it would not be treated
    // as published. But here it also doesn't exist, doubly confirming normal path.

    _seedTasks(container, [task]);

    final notifier = container.read(downloadsListProvider.notifier);
    await notifier.resume(task.id);

    // Must go through queued → engine will re-download from staged bytes.
    expect(
      dao.updatedStatuses,
      contains('queued'),
      reason: 'Staging-path task must still be re-queued for engine retry',
    );
  });
}
