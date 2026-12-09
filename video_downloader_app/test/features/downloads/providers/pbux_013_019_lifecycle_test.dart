import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/services/download_engine.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/services/notification_service.dart';

class _Connectivity extends ConnectivityPlatform {
  final _stream = StreamController<List<ConnectivityResult>>.broadcast(
    sync: true,
  );

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      [ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _stream.stream;

  void emit(List<ConnectivityResult> value) => _stream.add(value);

  Future<void> close() => _stream.close();
}

class _Dao extends DownloadDao {
  _Dao({this.failStatuses = const {}, this.failIds = const {}});

  final Set<DownloadStatus> failStatuses;
  final Set<String> failIds;
  final updates = <({String id, DownloadStatus status})>[];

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
    if (failStatuses.contains(status) || failIds.contains(task.id)) {
      throw StateError('storage unavailable');
    }
    updates.add((id: task.id, status: status));
  }

  @override
  Future<void> delete(String id) async {}
}

class _Engine extends MultiThreadDownloadEngine {
  _Engine() : super();

  final started = Completer<void>();
  final startSettled = Completer<void>();
  final progressCallbacks = <void Function(DownloadEngineStatus)>[];
  int startCalls = 0;
  int cancelCalls = 0;

  @override
  Future<void> startDownload({
    required String taskId,
    required String url,
    required String savePath,
    required int maxThreads,
    Map<String, String>? headers,
    required void Function(DownloadEngineStatus) onProgress,
  }) async {
    startCalls++;
    progressCallbacks.add(onProgress);
    if (!started.isCompleted) started.complete();
    await startSettled.future;
  }

  @override
  void cancel(String taskId) => cancelCalls++;

  @override
  Future<void> waitForSettlement(String taskId) async {}

  void emitProgress(DownloadEngineStatus status) {
    for (final callback in List.of(progressCallbacks)) {
      callback(status);
    }
  }
}

class _Store extends DownloadFileStore {
  _Store(this.root, {this.blockDestination = false})
    : super(
        isAndroid: false,
        loadCustomDirectory: () async => null,
        loadExternalDirectory: () async => null,
        loadDocumentsDirectory: () async => root,
        loadPublicDirectory: (_) async => root,
        publishPublicFile: (File file, _) async => file,
      );

  final Directory root;
  final bool blockDestination;
  final destinationRequested = Completer<void>();
  final destinationReleased = Completer<void>();

  @override
  Future<File> destinationFor({
    required String title,
    required String sourceUrl,
    bool? isAudioOnly,
    DownloadMediaType? mediaType,
  }) async {
    if (!destinationRequested.isCompleted) destinationRequested.complete();
    if (blockDestination) {
      await destinationReleased.future;
    }
    return File('${root.path}${Platform.pathSeparator}$title.mp4');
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

class _WifiOnly extends WifiOnlyDownloadNotifier {
  @override
  Future<bool> build() async => true;
}

class _WifiOnlyDisabled extends WifiOnlyDownloadNotifier {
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

ProviderContainer _container(
  _Dao dao,
  _Engine engine, {
  bool wifiOnly = false,
}) => ProviderContainer(
  overrides: [
    downloadDaoProvider.overrideWithValue(dao),
    downloadEngineProvider.overrideWithValue(engine),
    notificationServiceProvider.overrideWithValue(_Notifications()),
    wifiOnlyDownloadProvider.overrideWith(
      wifiOnly ? _WifiOnly.new : _WifiOnlyDisabled.new,
    ),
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
    root = await Directory.systemTemp.createTemp('pbux-013-019-');
    previousStore = downloadFileStore;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_foreground_task/methods'),
          (call) async => call.method == 'isRunningService' ? false : null,
        );
  });

  tearDown(() async {
    downloadFileStore = previousStore;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_foreground_task/methods'),
          null,
        );
    await connectivity.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test('pause persistence failure leaves engine and visible state unchanged', () async {
    downloadFileStore = _Store(root);
    final task = DownloadTask(
      id: 'pause-fail',
      url: 'https://example.com/pause.mp4',
      title: 'Pause',
      status: DownloadStatus.running,
    );
    final dao = _Dao(failStatuses: {DownloadStatus.paused});
    final engine = _Engine();
    final container = _container(dao, engine);
    addTearDown(() {
      if (!engine.startSettled.isCompleted) engine.startSettled.complete();
      container.dispose();
    });
    await Future<void>.delayed(Duration.zero);
    _seed(container, task);

    final result = await container
        .read(downloadsListProvider.notifier)
        .pause(task.id);

    expect(result.succeeded, isFalse);
    expect(task.status.value, DownloadStatus.running);
    expect(engine.cancelCalls, 0);
  });

  test('successful pause persists before cancelling and settles once', () async {
    downloadFileStore = _Store(root);
    final task = DownloadTask(
      id: 'pause-ok',
      url: 'https://example.com/pause.mp4',
      title: 'Pause',
      status: DownloadStatus.running,
    );
    final dao = _Dao(failIds: {'bad'});
    final engine = _Engine();
    final container = _container(dao, engine);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);
    _seed(container, task);

    final result = await container
        .read(downloadsListProvider.notifier)
        .pause(task.id);

    expect(result.succeeded, isTrue);
    expect(task.status.value, DownloadStatus.paused);
    expect(dao.updates.map((item) => item.status), contains(DownloadStatus.paused));
    expect(engine.cancelCalls, 1);
  });

  test('failed resume never publishes queued or starts the engine', () async {
    downloadFileStore = _Store(root);
    final task = DownloadTask(
      id: 'resume-fail',
      url: 'https://example.com/resume.mp4',
      title: 'Resume',
      status: DownloadStatus.paused,
    );
    final dao = _Dao(failStatuses: {DownloadStatus.queued});
    final engine = _Engine();
    final container = _container(dao, engine);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);
    _seed(container, task);

    final result = await container
        .read(downloadsListProvider.notifier)
        .resume(task.id);

    expect(result.succeeded, isFalse);
    expect(task.status.value, DownloadStatus.paused);
    expect(engine.startCalls, 0);
  });

  test('bulk pause continues after an individual persistence failure', () async {
    downloadFileStore = _Store(root);
    final good = DownloadTask(
      id: 'good',
      url: 'https://example.com/good.mp4',
      title: 'Good',
      status: DownloadStatus.running,
    );
    final bad = DownloadTask(
      id: 'bad',
      url: 'https://example.com/bad.mp4',
      title: 'Bad',
      status: DownloadStatus.running,
    );
    final dao = _Dao();
    final engine = _Engine();
    final container = _container(dao, engine);
    addTearDown(container.dispose);
    await Future<void>.delayed(Duration.zero);
    _seed(container, good);
    // Replace state with both tasks after provider initialization.
    final notifier = container.read(downloadsListProvider.notifier);
    // ignore: invalid_use_of_protected_member
    notifier.state = [good, bad];
    dao.updates.clear();
    final result = await notifier.pauseAll();

    expect(result.succeededCount, 1);
    expect(result.failedCount, 1);
    expect(good.status.value, DownloadStatus.paused);
    expect(bad.status.value, DownloadStatus.running);
  });

  test('Wi-Fi loss while destination preparation is pending prevents engine start', () async {
    final store = _Store(root, blockDestination: true);
    downloadFileStore = store;
    final task = DownloadTask(
      id: 'wifi-pending',
      url: 'https://example.com/wifi.mp4',
      title: 'Wifi',
      status: DownloadStatus.queued,
    );
    final dao = _Dao();
    final engine = _Engine();
    final container = _container(dao, engine, wifiOnly: true);
    addTearDown(() {
      if (!engine.startSettled.isCompleted) engine.startSettled.complete();
      container.dispose();
    });
    await Future<void>.delayed(Duration.zero);
    final notifier = container.read(downloadsListProvider.notifier);
    await container.read(wifiOnlyDownloadProvider.future);
    await notifier.add(task);
    await store.destinationRequested.future;

    notifier.handleConnectivityForTesting([ConnectivityResult.none]);
    store.destinationReleased.complete();

    // Releasing the explicit destination gate lets the guarded startup finish.
    await Future<void>.delayed(Duration.zero);
    expect(engine.startCalls, 0);
    expect(task.status.value, DownloadStatus.queued);
  });

  test('Wi-Fi loss after engine registration cancels and rejects stale progress', () async {
    downloadFileStore = _Store(root);
    final task = DownloadTask(
      id: 'wifi-running',
      url: 'https://example.com/wifi.mp4',
      title: 'Wifi',
      status: DownloadStatus.queued,
    );
    final dao = _Dao();
    final engine = _Engine();
    final container = _container(dao, engine, wifiOnly: true);
    addTearDown(() {
      if (!engine.startSettled.isCompleted) engine.startSettled.complete();
      container.dispose();
    });
    await Future<void>.delayed(Duration.zero);
    final notifier = container.read(downloadsListProvider.notifier);
    await container.read(wifiOnlyDownloadProvider.future);
    await notifier.add(task);
    await engine.started.future;

    notifier.handleConnectivityForTesting([ConnectivityResult.none]);
    engine.emitProgress(
      DownloadEngineStatus(
        progress: 50,
        baseSpeed: '1 MB/s',
        boostSpeed: '',
      ),
    );

    expect(engine.cancelCalls, 1);
    expect(task.status.value, DownloadStatus.queued);
  });

  test('Wi-Fi return starts an eligible queued task once', () async {
    downloadFileStore = _Store(root);
    final task = DownloadTask(
      id: 'wifi-return',
      url: 'https://example.com/wifi.mp4',
      title: 'Wifi',
      status: DownloadStatus.queued,
    );
    final dao = _Dao();
    final engine = _Engine();
    final container = _container(dao, engine, wifiOnly: true);
    addTearDown(() {
      if (!engine.startSettled.isCompleted) engine.startSettled.complete();
      container.dispose();
    });
    final notifier = container.read(downloadsListProvider.notifier);
    await container.read(wifiOnlyDownloadProvider.future);
    await notifier.add(task);
    await engine.started.future;
    notifier.handleConnectivityForTesting([ConnectivityResult.none]);
    engine.startSettled.complete();
    expect(task.status.value, DownloadStatus.queued);
    notifier.handleConnectivityForTesting([ConnectivityResult.wifi]);
    await Future<void>.delayed(Duration.zero);

    expect(engine.startCalls, 2);
  });
}
