// ignore_for_file: prefer_const_constructors

import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/notification_service.dart';

/// Fake DAO — tránh SQLite/IO thật, mô phỏng no-op storage
class _FakeDao extends DownloadDao {
  _FakeDao([
    this.tasks = const [],
    this.failingUpdateIds = const {},
    this.failingDeleteIds = const {},
  ]);

  final List<DownloadTask> tasks;
  final Set<String> failingUpdateIds;
  final Set<String> failingDeleteIds;
  final updates = <({String id, double progress, String status})>[];
  final deletedIds = <String>[];

  @override
  Future<List<DownloadTask>> getAll() async => tasks;
  @override
  Future<void> insert(DownloadTask task) async {}
  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {
    final status = statusOverride ?? task.status.value;
    await update(
      task.id,
      task.progress.value,
      status.name,
      errorMessage: task.errorMessage,
      filePath: task.filePath,
    );
  }

  @override
  Future<void> update(
    String id,
    double progress,
    String status, {
    String? errorMessage,
    String? filePath,
  }) async {
    if (status == 'queued' && failingUpdateIds.contains(id)) {
      throw StateError('Storage unavailable for $id');
    }
    updates.add((id: id, progress: progress, status: status));
  }

  @override
  Future<void> delete(String id) async {
    if (failingDeleteIds.contains(id)) {
      throw StateError('Storage unavailable for $id');
    }
    deletedIds.add(id);
  }
}

class _FreeSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _NotificationsDisabledNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => false;
}

class _NotificationsEnabledNotifier extends PersistentNotificationNotifier {
  @override
  bool build() => true;
}

class _WifiOnlyEnabledNotifier extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => true;

  @override
  Future<void> toggle(bool value) async => state = AsyncData(value);
}

class _WifiOnlyDisabledNotifier extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> toggle(bool value) async => state = AsyncData(value);
}

class _FakeConnectivityPlatform extends ConnectivityPlatform {
  _FakeConnectivityPlatform(this.current);

  List<ConnectivityResult> current;
  final controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;

  void emit(List<ConnectivityResult> value) {
    current = value;
    controller.add(value);
  }

  Future<void> dispose() => controller.close();
}

class _FakeLocalNotificationsPlatform
    extends FlutterLocalNotificationsPlatform {
  final cancelledIds = <int>[];

  @override
  Future<void> cancel(int id) async => cancelledIds.add(id);
}

class _FakeNotificationService implements NotificationService {
  var cancelPersistentCalls = 0;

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
  Future<void> cancelPersistentNotification() async {
    cancelPersistentCalls++;
  }
}

DownloadTask _makeTask(
  String id, {
  DownloadStatus status = DownloadStatus.queued,
  double progress = 0,
}) {
  return DownloadTask(
    id: id,
    url: 'https://example.com/$id.mp4',
    title: 'Video $id',
    status: status,
    progress: progress,
  );
}

ProviderContainer _makeContainer({
  bool wifiOnly = false,
  bool notificationsEnabled = false,
  List<DownloadTask> restoredTasks = const [],
  _FakeDao? dao,
  _FakeNotificationService? notificationService,
}) {
  return ProviderContainer(
    overrides: [
      downloadDaoProvider.overrideWith((_) => dao ?? _FakeDao(restoredTasks)),
      subscriptionProvider.overrideWith(_FreeSubscriptionNotifier.new),
      notificationServiceProvider.overrideWithValue(
        notificationService ?? _FakeNotificationService(),
      ),
      persistentNotificationEnabledProvider.overrideWith(
        notificationsEnabled
            ? _NotificationsEnabledNotifier.new
            : _NotificationsDisabledNotifier.new,
      ),
      wifiOnlyDownloadProvider.overrideWith(
        wifiOnly ? _WifiOnlyEnabledNotifier.new : _WifiOnlyDisabledNotifier.new,
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeConnectivityPlatform connectivity;
  late _FakeLocalNotificationsPlatform notifications;
  late Directory settingsDirectory;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    connectivity = _FakeConnectivityPlatform([ConnectivityResult.mobile]);
    ConnectivityPlatform.instance = connectivity;
    addTearDown(connectivity.dispose);
    notifications = _FakeLocalNotificationsPlatform();
    FlutterLocalNotificationsPlatform.instance = notifications;
    settingsDirectory = await Directory.systemTemp.createTemp(
      'vidkit-provider-settings-',
    );
    addTearDown(() async {
      if (await settingsDirectory.exists()) {
        await settingsDirectory.delete(recursive: true);
      }
    });

    // Stub native MethodChannel để tránh MissingPluginException
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => settingsDirectory.path,
        );
  });

  group('DownloadsListNotifier', () {
    test(
      'turning notifications off cancels the persistent notification',
      () async {
        final notificationService = _FakeNotificationService();
        final container = _makeContainer(
          notificationsEnabled: true,
          notificationService: notificationService,
        );
        addTearDown(container.dispose);
        container.read(downloadsListProvider);

        await container
            .read(persistentNotificationEnabledProvider.notifier)
            .toggle(false);

        expect(notificationService.cancelPersistentCalls, 1);
      },
    );

    test('requeues an interrupted running task on startup', () async {
      final restored = _makeTask(
        'interrupted',
        status: DownloadStatus.running,
        progress: 37,
      );
      final container = _makeContainer(restoredTasks: [restored]);
      addTearDown(container.dispose);

      final notifier = container.read(downloadsListProvider.notifier);
      await container.read(wifiOnlyDownloadProvider.future);
      await notifier.whenRestored;

      final task = container.read(downloadsListProvider).single;
      expect(task.status.value, DownloadStatus.starting);
      expect(task.progress.value, 37);
      expect(task.errorMessage, isNull);
    });

    // ──────────────────────────────────────
    // add()
    // ──────────────────────────────────────
    group('add()', () {
      test('keeps a Wi-Fi-only task queued on mobile data', () async {
        final container = _makeContainer(wifiOnly: true);
        addTearDown(container.dispose);
        await container.read(wifiOnlyDownloadProvider.future);
        await Future<void>.delayed(Duration.zero);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('wifi-only'));
        await Future<void>.delayed(Duration.zero);

        final task = container.read(downloadsListProvider).single;
        expect(task.status.value, DownloadStatus.queued);
        expect(task.isWaitingForWifi, isTrue);
        expect(task.speed.value, 'Chờ Wi‑Fi');
      });

      test('starts a waiting Wi-Fi-only task when Wi-Fi returns', () async {
        final container = _makeContainer(wifiOnly: true);
        addTearDown(container.dispose);
        await container.read(wifiOnlyDownloadProvider.future);
        await Future<void>.delayed(Duration.zero);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('wifi-returns'));
        final task = container.read(downloadsListProvider).single;
        expect(task.status.value, DownloadStatus.queued);

        connectivity.emit([ConnectivityResult.wifi]);
        await Future<void>.delayed(Duration.zero);

        expect(task.status.value, DownloadStatus.starting);
        expect(task.speed.value, '0 KB/s');
      });

      test(
        'returns an active Wi-Fi-only task to the queue on Wi-Fi loss',
        () async {
          connectivity.current = [ConnectivityResult.wifi];
          final container = _makeContainer(wifiOnly: true);
          addTearDown(container.dispose);
          await container.read(wifiOnlyDownloadProvider.future);
          await Future<void>.delayed(Duration.zero);

          final notifier = container.read(downloadsListProvider.notifier);
          await notifier.add(_makeTask('wifi-lost'));
          notifier.updateProgress('wifi-lost', 25);
          final task = container.read(downloadsListProvider).single;
          expect(task.status.value, DownloadStatus.running);

          connectivity.emit([ConnectivityResult.mobile]);
          await Future<void>.delayed(Duration.zero);

          expect(task.status.value, DownloadStatus.queued);
          expect(task.isWaitingForWifi, isTrue);
          expect(task.speed.value, 'Chờ Wi‑Fi');
        },
      );

      test('rechecks Wi-Fi when the app resumes', () async {
        final container = _makeContainer(wifiOnly: true);
        addTearDown(container.dispose);
        await container.read(wifiOnlyDownloadProvider.future);
        await Future<void>.delayed(Duration.zero);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('resume-check'));
        final task = container.read(downloadsListProvider).single;
        expect(task.status.value, DownloadStatus.queued);

        connectivity.current = [ConnectivityResult.wifi];
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await Future<void>.delayed(Duration.zero);

        expect(task.status.value, DownloadStatus.starting);
      });

      test('starts a waiting task when Wi-Fi-only is turned off', () async {
        final container = _makeContainer(wifiOnly: true);
        addTearDown(container.dispose);
        await container.read(wifiOnlyDownloadProvider.future);
        await Future<void>.delayed(Duration.zero);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('policy-disabled'));
        final task = container.read(downloadsListProvider).single;
        expect(task.status.value, DownloadStatus.queued);

        await container.read(wifiOnlyDownloadProvider.notifier).toggle(false);
        await Future<void>.delayed(Duration.zero);

        expect(task.status.value, DownloadStatus.starting);
      });

      test('appends task to empty list', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('1'));

        expect(container.read(downloadsListProvider), hasLength(1));
        expect(container.read(downloadsListProvider).first.id, '1');
      });

      test('preserves insertion order', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('a'));
        await notifier.add(_makeTask('b'));
        await notifier.add(_makeTask('c'));

        final ids = container
            .read(downloadsListProvider)
            .map((t) => t.id)
            .toList();
        expect(ids, ['a', 'b', 'c']);
      });

      test('new task starts with starting status (queue is empty)', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('1'));

        // add() calls _processQueue() which upgrades queued → starting
        final task = container.read(downloadsListProvider).first;
        expect(task.status.value, DownloadStatus.starting);
      });
    });

    // ──────────────────────────────────────
    // updateProgress()
    // ──────────────────────────────────────
    group('updateProgress()', () {
      test('updates progress and status of the correct task', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('x'));
        await notifier.add(_makeTask('y'));

        notifier.updateProgress('x', 42.5);

        final list = container.read(downloadsListProvider);
        final taskX = list.firstWhere((t) => t.id == 'x');
        final taskY = list.firstWhere((t) => t.id == 'y');

        expect(taskX.progress.value, 42.5);
        expect(taskX.status.value, DownloadStatus.running);
        expect(taskY.progress.value, 0.0); // untouched
      });

      test('is a no-op when task id does not exist', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        // Should not throw
        expect(
          () => container
              .read(downloadsListProvider.notifier)
              .updateProgress('ghost', 50),
          returnsNormally,
        );
      });
    });

    // ──────────────────────────────────────
    // markComplete()
    // ──────────────────────────────────────
    group('markComplete()', () {
      test('sets progress to 100 and status to completed', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('1'));
        notifier.updateProgress('1', 60);
        notifier.markComplete('1');

        final task = container.read(downloadsListProvider).first;
        expect(task.progress.value, 100.0);
        expect(task.status.value, DownloadStatus.completed);
        expect(task.speed.value, '0 KB/s');
      });
    });

    // ──────────────────────────────────────
    // markFailed()
    // ──────────────────────────────────────
    group('markFailed()', () {
      test('sets status to failed and stores error message', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('1'));
        notifier.markFailed('1', 'Network error');

        final task = container.read(downloadsListProvider).first;
        expect(task.status.value, DownloadStatus.failed);
        expect(task.errorMessage, 'Network error');
        expect(task.progress.value, 0.0);
      });
    });

    // ──────────────────────────────────────
    // remove()
    // ──────────────────────────────────────
    group('remove()', () {
      test('removes the task from the list', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('keep'));
        await notifier.add(_makeTask('del'));

        await notifier.remove('del');

        final ids = container
            .read(downloadsListProvider)
            .map((t) => t.id)
            .toList();
        expect(ids, ['keep']);
        expect(ids, isNot(contains('del')));
      });

      test('is a no-op when removing non-existent id', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        await expectLater(
          container.read(downloadsListProvider.notifier).remove('ghost'),
          completes,
        );
      });
    });

    // ──────────────────────────────────────
    // pause() / resume()
    // ──────────────────────────────────────
    group('pause() / resume()', () {
      test('preserves progress and persists the resumed queue state', () async {
        final dao = _FakeDao();
        final container = _makeContainer(dao: dao);
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('resume-one'));
        notifier.updateProgress('resume-one', 42);
        await notifier.pause('resume-one');

        dao.updates.clear();
        await notifier.resume('resume-one');

        final task = container.read(downloadsListProvider).single;
        expect(task.progress.value, 42);
        expect(
          dao.updates,
          contains((id: 'resume-one', progress: 42, status: 'queued')),
        );
      });
    });

    // ──────────────────────────────────────
    // pauseAll()
    // ──────────────────────────────────────
    group('pauseAll()', () {
      test('pauses all running and queued tasks', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('r1'));
        await notifier.add(_makeTask('r2'));

        // Simulate running state
        notifier.updateProgress('r1', 30);
        notifier.updateProgress('r2', 50);

        await notifier.pauseAll();

        final list = container.read(downloadsListProvider);
        for (final t in list) {
          expect(t.status.value, DownloadStatus.paused);
        }
      });
    });

    // ──────────────────────────────────────
    // resumeAll()
    // ──────────────────────────────────────
    group('resumeAll()', () {
      test('re-queues paused tasks while leaving failed tasks unchanged', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('p1'));
        await notifier.add(_makeTask('f1'));

        notifier.updateProgress('p1', 30);
        await notifier.pauseAll(); // both paused
        notifier.markFailed('f1', 'err');

        await notifier.resumeAll();

        final list = container.read(downloadsListProvider);
        final p1 = list.firstWhere((t) => t.id == 'p1');
        final f1 = list.firstWhere((t) => t.id == 'f1');
        // After resumeAll + _processQueue(), paused → queued → starting
        expect(
          p1.status.value == DownloadStatus.queued ||
              p1.status.value == DownloadStatus.starting,
          isTrue,
          reason: 'Paused task p1 should be queued or starting, got ${p1.status.value}',
        );
        // PBUX-014: failed tasks must remain failed until explicit retry.
        expect(f1.status.value, DownloadStatus.failed);
        expect(f1.errorMessage, 'err');
      });
    });

    // ──────────────────────────────────────
    // retryAllFailed()
    // ──────────────────────────────────────
    group('retryAllFailed()', () {
      test('re-queues only failed tasks, ignores others', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('ok'));
        await notifier.add(_makeTask('bad'));

        notifier.markComplete('ok');
        notifier.markFailed('bad', 'timeout');

        final result = await notifier.retryAllFailed();

        final list = container.read(downloadsListProvider);
        final ok = list.firstWhere((t) => t.id == 'ok');
        final bad = list.firstWhere((t) => t.id == 'bad');

        // Completed should stay completed
        expect(ok.status.value, DownloadStatus.completed);
        // Failed should be re-queued or starting
        expect(
          bad.status.value == DownloadStatus.queued ||
              bad.status.value == DownloadStatus.starting,
          isTrue,
        );
        expect(result.retriedCount, 1);
        expect(result.failedCount, 0);
      });

      test('reports no work when there are no failed tasks', () async {
        final dao = _FakeDao();
        final container = _makeContainer(dao: dao);
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('queued'));

        final result = await notifier.retryAllFailed();

        expect(result.retriedCount, 0);
        expect(result.failedCount, 0);
        expect(
          dao.updates.where((update) => update.status == 'queued'),
          isEmpty,
        );
      });

      test('keeps a task failed when queue persistence is rejected', () async {
        final dao = _FakeDao(const [], {'bad'});
        final container = _makeContainer(dao: dao);
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('good'));
        await notifier.add(_makeTask('bad'));
        notifier.markFailed('good', 'temporary');
        notifier.markFailed('bad', 'storage failure');

        final result = await notifier.retryAllFailed();
        final tasks = container.read(downloadsListProvider);
        final good = tasks.firstWhere((task) => task.id == 'good');
        final bad = tasks.firstWhere((task) => task.id == 'bad');

        expect(result.retriedCount, 1);
        expect(result.failedCount, 1);
        expect(
          good.status.value == DownloadStatus.queued ||
              good.status.value == DownloadStatus.starting,
          isTrue,
        );
        expect(bad.status.value, DownloadStatus.failed);
        expect(bad.errorMessage, 'storage failure');
      });
    });

    // ──────────────────────────────────────
    // clearCompleted()
    // ──────────────────────────────────────
    group('clearCompleted()', () {
      test('removes only completed tasks', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('done'));
        await notifier.add(_makeTask('active'));
        notifier.markComplete('done');

        final result = await notifier.clearCompleted();

        final ids = container
            .read(downloadsListProvider)
            .map((t) => t.id)
            .toList();
        expect(ids, isNot(contains('done')));
        expect(ids, contains('active'));
        expect(result.clearedCount, 1);
        expect(result.failedCount, 0);
      });

      test('reports no work when there are no completed tasks', () async {
        final dao = _FakeDao();
        final container = _makeContainer(dao: dao);
        addTearDown(container.dispose);

        await container
            .read(downloadsListProvider.notifier)
            .add(_makeTask('active'));

        final result = await container
            .read(downloadsListProvider.notifier)
            .clearCompleted();

        expect(result.clearedCount, 0);
        expect(result.failedCount, 0);
        expect(dao.deletedIds, isEmpty);
      });

      test('retains records whose storage deletion fails', () async {
        final dao = _FakeDao(const [], const {}, {'blocked'});
        final container = _makeContainer(dao: dao);
        addTearDown(container.dispose);
        final notifier = container.read(downloadsListProvider.notifier);
        await notifier.add(_makeTask('cleared'));
        await notifier.add(_makeTask('blocked'));
        notifier.markComplete('cleared');
        notifier.markComplete('blocked');

        final result = await notifier.clearCompleted();
        final ids = container
            .read(downloadsListProvider)
            .map((task) => task.id)
            .toList();

        expect(result.clearedCount, 1);
        expect(result.failedCount, 1);
        expect(ids, isNot(contains('cleared')));
        expect(ids, contains('blocked'));
        expect(dao.deletedIds, ['cleared']);
      });
    });

    // ──────────────────────────────────────
    // Queue concurrency cap
    // ──────────────────────────────────────
    group('Queue concurrency', () {
      test('at most 3 tasks start simultaneously', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        // Add 5 tasks — only 3 should auto-start, 2 stay queued
        for (var i = 1; i <= 5; i++) {
          await notifier.add(_makeTask('t$i'));
        }

        final list = container.read(downloadsListProvider);
        final starting = list
            .where((t) => t.status.value == DownloadStatus.starting)
            .length;
        final queued = list
            .where((t) => t.status.value == DownloadStatus.queued)
            .length;

        expect(starting, 3);
        expect(queued, 2);
      });
    });
  });

  // ──────────────────────────────────────────────────
  // DownloadProgressNotifier (single-task legacy provider)
  // ──────────────────────────────────────────────────
  group('DownloadProgressNotifier', () {
    test('initial state has progress 0 and status ready', () {
      final container = _makeContainer();
      addTearDown(container.dispose);

      final state = container.read(downloadProvider);
      expect(state.progress, 0.0);
      expect(state.status, DownloadStatus.ready);
    });

    test('update() reflects new progress and status', () {
      final container = _makeContainer();
      addTearDown(container.dispose);

      container
          .read(downloadProvider.notifier)
          .update(75, DownloadStatus.running);

      final state = container.read(downloadProvider);
      expect(state.progress, 75.0);
      expect(state.status, DownloadStatus.running);
    });

    test('reset() restores to initial state', () {
      final container = _makeContainer();
      addTearDown(container.dispose);

      container
          .read(downloadProvider.notifier)
          .update(100, DownloadStatus.completed);
      container.read(downloadProvider.notifier).reset();

      final state = container.read(downloadProvider);
      expect(state.progress, 0.0);
      expect(state.status, DownloadStatus.ready);
    });
  });
}
