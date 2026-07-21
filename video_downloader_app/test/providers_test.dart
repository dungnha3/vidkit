// ignore_for_file: prefer_const_constructors

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';

/// Fake DAO — tránh SQLite/IO thật, mô phỏng no-op storage
class _FakeDao extends DownloadDao {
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
  }) async {}
  @override
  Future<void> delete(String id) async {}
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

ProviderContainer _makeContainer() {
  return ProviderContainer(
    overrides: [downloadDaoProvider.overrideWith((_) => _FakeDao())],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Stub native MethodChannels để tránh MissingPluginException
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.example.video_downloader_app/download'),
      (_) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.example.video_downloader_app/progress'),
      (_) async => null,
    );
  });

  group('DownloadsListNotifier', () {
    // ──────────────────────────────────────
    // add()
    // ──────────────────────────────────────
    group('add()', () {
      test('appends task to empty list', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        container.read(downloadsListProvider.notifier).add(_makeTask('1'));

        expect(container.read(downloadsListProvider), hasLength(1));
        expect(container.read(downloadsListProvider).first.id, '1');
      });

      test('preserves insertion order', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        notifier.add(_makeTask('a'));
        notifier.add(_makeTask('b'));
        notifier.add(_makeTask('c'));

        final ids = container.read(downloadsListProvider).map((t) => t.id).toList();
        expect(ids, ['a', 'b', 'c']);
      });

      test('new task starts with starting status (queue is empty)', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        container.read(downloadsListProvider.notifier).add(_makeTask('1'));

        // add() calls _processQueue() which upgrades queued → starting
        final task = container.read(downloadsListProvider).first;
        expect(task.status.value, DownloadStatus.starting);
      });
    });

    // ──────────────────────────────────────
    // updateProgress()
    // ──────────────────────────────────────
    group('updateProgress()', () {
      test('updates progress and status of the correct task', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        notifier.add(_makeTask('x'));
        notifier.add(_makeTask('y'));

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
          () => container.read(downloadsListProvider.notifier).updateProgress('ghost', 50),
          returnsNormally,
        );
      });
    });

    // ──────────────────────────────────────
    // markComplete()
    // ──────────────────────────────────────
    group('markComplete()', () {
      test('sets progress to 100 and status to completed', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        notifier.add(_makeTask('1'));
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
      test('sets status to failed and stores error message', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        notifier.add(_makeTask('1'));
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
        notifier.add(_makeTask('keep'));
        notifier.add(_makeTask('del'));

        await notifier.remove('del');

        final ids = container.read(downloadsListProvider).map((t) => t.id).toList();
        expect(ids, ['keep']);
        expect(ids, isNot(contains('del')));
      });

      test('is a no-op when removing non-existent id', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        expect(
          () async => container.read(downloadsListProvider.notifier).remove('ghost'),
          returnsNormally,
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
        notifier.add(_makeTask('r1'));
        notifier.add(_makeTask('r2'));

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
      test('re-queues all paused and failed tasks', () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        notifier.add(_makeTask('p1'));
        notifier.add(_makeTask('f1'));

        notifier.updateProgress('p1', 30);
        await notifier.pauseAll(); // both paused
        notifier.markFailed('f1', 'err');

        await notifier.resumeAll();

        final list = container.read(downloadsListProvider);
        // After resumeAll + _processQueue(), paused/failed → queued → starting
        for (final t in list) {
          final s = t.status.value;
          expect(
            s == DownloadStatus.queued || s == DownloadStatus.starting,
            isTrue,
            reason: 'Task ${t.id} should be queued or starting, got $s',
          );
        }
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
        notifier.add(_makeTask('ok'));
        notifier.add(_makeTask('bad'));

        notifier.markComplete('ok');
        notifier.markFailed('bad', 'timeout');

        await notifier.retryAllFailed();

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
        notifier.add(_makeTask('done'));
        notifier.add(_makeTask('active'));
        notifier.markComplete('done');

        await notifier.clearCompleted();

        final ids = container.read(downloadsListProvider).map((t) => t.id).toList();
        expect(ids, isNot(contains('done')));
        expect(ids, contains('active'));
      });
    });

    // ──────────────────────────────────────
    // Queue concurrency cap
    // ──────────────────────────────────────
    group('Queue concurrency', () {
      test('at most 3 tasks start simultaneously', () {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final notifier = container.read(downloadsListProvider.notifier);
        // Add 5 tasks — only 3 should auto-start, 2 stay queued
        for (var i = 1; i <= 5; i++) {
          notifier.add(_makeTask('t$i'));
        }

        final list = container.read(downloadsListProvider);
        final starting = list.where((t) => t.status.value == DownloadStatus.starting).length;
        final queued = list.where((t) => t.status.value == DownloadStatus.queued).length;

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

      container.read(downloadProvider.notifier).update(75, DownloadStatus.running);

      final state = container.read(downloadProvider);
      expect(state.progress, 75.0);
      expect(state.status, DownloadStatus.running);
    });

    test('reset() restores to initial state', () {
      final container = _makeContainer();
      addTearDown(container.dispose);

      container.read(downloadProvider.notifier).update(100, DownloadStatus.completed);
      container.read(downloadProvider.notifier).reset();

      final state = container.read(downloadProvider);
      expect(state.progress, 0.0);
      expect(state.status, DownloadStatus.ready);
    });
  });
}
