import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/services/download_engine.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/notification_service.dart';

class _Connectivity extends ConnectivityPlatform {
  final _stream = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.wifi,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _stream.stream;

  Future<void> close() => _stream.close();
}

class _Dao extends DownloadDao {
  _Dao({this.failDeletingPersist = false, this.failCompletedPersist = false});

  final bool failDeletingPersist;
  final bool failCompletedPersist;
  final persistStatuses = <DownloadStatus>[];
  final deleted = <String>[];

  @override
  Future<List<DownloadTask>> getAll() async => [];

  @override
  Future<void> insert(DownloadTask task) async {}

  @override
  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {
    final status = statusOverride ?? task.status.value;
    persistStatuses.add(status);
    if (failDeletingPersist &&
        task.recoveryPhase == DownloadRecoveryPhase.deleting) {
      throw StateError('storage unavailable');
    }
    if (failCompletedPersist && status == DownloadStatus.completed) {
      throw StateError('completed storage unavailable');
    }
  }

  @override
  Future<void> delete(String id) async => deleted.add(id);
}

class _Engine extends MultiThreadDownloadEngine {
  _Engine() : super();

  int cancelCalls = 0;
  int discardCalls = 0;

  @override
  void cancel(String taskId) => cancelCalls++;

  @override
  Future<void> cancelAndDiscard(String taskId, String targetPath) async {
    discardCalls++;
    await super.cancelAndDiscard(taskId, targetPath);
  }
}

class _Notifications implements NotificationService {
  @override
  Future<bool> areNotificationsAllowed() async => false;

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<void> cancelPersistentNotification() async {}

  @override
  Future<void> showPersistentNotification({
    required List<String> activeDownloads,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _WifiOff extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => false;
}

class _FreeSubscription extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _NotificationsOff extends PersistentNotificationNotifier {
  @override
  bool build() => false;
}

ProviderContainer _container(_Dao dao, _Engine engine) => ProviderContainer(
  overrides: [
    downloadDaoProvider.overrideWithValue(dao),
    downloadEngineProvider.overrideWithValue(engine),
    notificationServiceProvider.overrideWithValue(_Notifications()),
    wifiOnlyDownloadProvider.overrideWith(_WifiOff.new),
    subscriptionProvider.overrideWith(_FreeSubscription.new),
    persistentNotificationEnabledProvider.overrideWith(_NotificationsOff.new),
  ],
);

void _seed(ProviderContainer container, DownloadTask task) {
  final notifier = container.read(downloadsListProvider.notifier);
  // ignore: invalid_use_of_protected_member
  notifier.state = [task];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Connectivity connectivity;
  late Directory root;
  late DownloadFileStore previousStore;

  setUp(() async {
    connectivity = _Connectivity();
    ConnectivityPlatform.instance = connectivity;
    root = await Directory.systemTemp.createTemp('pbux-012-');
    previousStore = downloadFileStore;
    downloadFileStore = DownloadFileStore(
      isAndroid: false,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => null,
      loadDocumentsDirectory: () async => root,
      loadPublicDirectory: (_) async => root,
      publishPublicFile: (File file, _) async => file,
    );
  });

  tearDown(() async {
    downloadFileStore = previousStore;
    await connectivity.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test(
    'failed deleting persistence does not cancel or clean anything',
    () async {
      final dao = _Dao(failDeletingPersist: true);
      final engine = _Engine();
      final container = _container(dao, engine);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);
      final task = DownloadTask(
        id: 'discard-fail',
        url: 'https://example.com/clip.mp4',
        title: 'Clip',
        status: DownloadStatus.running,
      );
      final file = File('${root.path}${Platform.pathSeparator}clip.mp4')
        ..writeAsStringSync('partial');
      task.filePath = file.path;
      _seed(container, task);

      final result = await container
          .read(downloadsListProvider.notifier)
          .prepareDiscard(task.id);

      expect(result.succeeded, isFalse);
      expect(engine.cancelCalls, 0);
      expect(engine.discardCalls, 0);
      expect(file.existsSync(), isTrue);
      expect(task.status.value, DownloadStatus.failed);
    },
  );

  test(
    'discard cleans owned staged artifacts and preserves unrelated files',
    () async {
      final dao = _Dao();
      final engine = _Engine();
      final container = _container(dao, engine);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);
      final pending = Directory('${root.path}${Platform.pathSeparator}.pending')
        ..createSync();
      final target = File('${pending.path}${Platform.pathSeparator}clip.mp4')
        ..writeAsStringSync('partial');
      File('${target.path}.download').writeAsStringSync('partial');
      File('${target.path}.merging').writeAsStringSync('partial');
      File('${target.path}.part0').writeAsStringSync('partial');
      final output = File('${pending.path}${Platform.pathSeparator}clip.mp3')
        ..writeAsStringSync('converted');
      final unrelated = File('${root.path}${Platform.pathSeparator}keep.mp4')
        ..writeAsStringSync('keep');
      final task = DownloadTask(
        id: 'discard-owned',
        url: 'https://example.com/clip.mp4',
        title: 'Clip',
        status: DownloadStatus.paused,
        pendingOutputPath: output.path,
      )..filePath = target.path;
      _seed(container, task);

      final notifier = container.read(downloadsListProvider.notifier);
      final result = await notifier.prepareDiscard(task.id);

      expect(result.succeeded, isTrue);
      expect(engine.cancelCalls, 1);
      expect(engine.discardCalls, 1);
      expect(target.existsSync(), isFalse);
      expect(File('${target.path}.download').existsSync(), isFalse);
      expect(File('${target.path}.merging').existsSync(), isFalse);
      expect(File('${target.path}.part0').existsSync(), isFalse);
      expect(output.existsSync(), isFalse);
      expect(unrelated.existsSync(), isTrue);
      expect(dao.deleted, ['discard-owned']);
      notifier.commitDiscardInMemory(task.id);
      expect(container.read(downloadsListProvider), isEmpty);
    },
  );

  test(
    'completed record cleanup never deletes the published media file',
    () async {
      final dao = _Dao();
      final engine = _Engine();
      final container = _container(dao, engine);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);
      final published = File('${root.path}${Platform.pathSeparator}clip.mp4')
        ..writeAsStringSync('published');
      final task = DownloadTask(
        id: 'completed-record',
        url: 'https://example.com/clip.mp4',
        title: 'Clip',
        status: DownloadStatus.completed,
      )..filePath = published.path;
      _seed(container, task);

      final result = await container
          .read(downloadsListProvider.notifier)
          .prepareDiscard(task.id);

      expect(result.succeeded, isTrue);
      expect(published.existsSync(), isTrue);
      expect(engine.cancelCalls, 0);
      expect(dao.deleted, ['completed-record']);
    },
  );

  test(
    'queue processing continues after a terminal completed-persistence failure frees capacity',
    () async {
      final dao = _Dao(failCompletedPersist: true);
      final engine = _Engine();
      final container = _container(dao, engine);
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);

      final taskA = DownloadTask(
        id: 'task-a',
        url: 'https://example.com/clip-a.mp4',
        title: 'Clip A',
        status: DownloadStatus.running,
      )..filePath = "${root.path}${Platform.pathSeparator}clip-a.mp4";
      File(taskA.filePath!).writeAsStringSync('dummy');

      final taskB = DownloadTask(
        id: 'task-b',
        url: 'https://example.com/clip-b.mp4',
        title: 'Clip B',
        status: DownloadStatus.queued,
      )..filePath = "${root.path}${Platform.pathSeparator}clip-b.mp4";

      final notifier = container.read(downloadsListProvider.notifier);
      // ignore: invalid_use_of_protected_member
      notifier.state = [taskA, taskB];

      // Simulate task A completing its download phase and entering publication phase
      await notifier.handleCompletionForTesting(taskA);
      await Future<void>.delayed(
        const Duration(milliseconds: 100),
      ); // allow microtasks

      // Task A should have failed due to failCompletedPersist
      expect(taskA.status.value, DownloadStatus.failed);

      // Task B should have automatically started (and likely failed due to network error in mock)
      // The key is it is no longer queued
      expect(taskB.status.value, isNot(DownloadStatus.queued));
    },
  );
}
