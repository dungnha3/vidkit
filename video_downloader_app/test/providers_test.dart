import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/providers/app_providers.dart';
import 'package:video_downloader_app/providers/tabs_provider.dart';
import 'package:video_downloader_app/models/tab_instance.dart';
import 'package:video_downloader_app/services/download_dao.dart';

/// A fake DAO that does nothing (no real SQLite dependency).
class FakeDownloadDao extends DownloadDao {
  @override
  Future<List<DownloadTask>> getAll() async => [];

  @override
  Future<void> insert(DownloadTask task) async {}

  @override
  Future<void> update(String id, double progress, String status, {String? errorMessage, String? filePath, String? nativeTaskId}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Mock the download MethodChannel
    const downloadChannel = MethodChannel('com.example.video_downloader_app/download');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(downloadChannel, (MethodCall methodCall) async {
      return null;
    });

    // Mock the progress EventChannel
    const progressChannel = MethodChannel('com.example.video_downloader_app/progress');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(progressChannel, (MethodCall methodCall) async {
      return null;
    });
  });
  group('DetectedMediaNotifier', () {
    test('should start with an empty list', () {
      final container = ProviderContainer();
      expect(container.read(detectedMediaProvider), isEmpty);
      container.dispose();
    });

    test('add() should add a new url to the state', () {
      final container = ProviderContainer();
      final notifier = container.read(detectedMediaProvider.notifier);

      notifier.add('https://example.com/video.mp4');

      expect(container.read(detectedMediaProvider), ['https://example.com/video.mp4']);
      container.dispose();
    });

    test('add() should not add a duplicate url', () {
      final container = ProviderContainer();
      final notifier = container.read(detectedMediaProvider.notifier);

      notifier.add('https://example.com/video.mp4');
      notifier.add('https://example.com/video.mp4');

      expect(container.read(detectedMediaProvider), hasLength(1));
      container.dispose();
    });

    test('clear() should reset the state to an empty list', () {
      final container = ProviderContainer();
      final notifier = container.read(detectedMediaProvider.notifier);
      notifier.add('https://example.com/video.mp4');

      notifier.clear();

      expect(container.read(detectedMediaProvider), isEmpty);
      container.dispose();
    });
  });

  group('DownloadProgressNotifier', () {
    test('should start with default state', () {
      final container = ProviderContainer();
      final state = container.read(downloadProvider);

      expect(state.progress, 0);
      expect(state.status, DownloadStatus.ready);
      container.dispose();
    });

    test('update() should change progress and status', () {
      final container = ProviderContainer();
      final notifier = container.read(downloadProvider.notifier);

      notifier.update(50, DownloadStatus.running);

      final state = container.read(downloadProvider);
      expect(state.progress, 50);
      expect(state.status, DownloadStatus.running);
      container.dispose();
    });

    test('reset() should restore default state', () {
      final container = ProviderContainer();
      final notifier = container.read(downloadProvider.notifier);
      notifier.update(100, DownloadStatus.completed);

      notifier.reset();

      final state = container.read(downloadProvider);
      expect(state.progress, 0);
      expect(state.status, DownloadStatus.ready);
      container.dispose();
    });
  });

  group('DownloadsListNotifier', () {
    test('should start with an empty list', () {
      final container = ProviderContainer(overrides: [
        downloadDaoProvider.overrideWith((ref) => FakeDownloadDao()),
      ]);
      expect(container.read(downloadsListProvider), isEmpty);
      container.dispose();
    });

    test('add() should insert a download task', () {
      final container = ProviderContainer(overrides: [
        downloadDaoProvider.overrideWith((ref) => FakeDownloadDao()),
      ]);
      final notifier = container.read(downloadsListProvider.notifier);

      notifier.add(DownloadTask(
        id: '1', url: 'https://example.com/v.mp4', title: 'Test Video',
      ));

      final list = container.read(downloadsListProvider);
      expect(list, hasLength(1));
      expect(list.first.title, 'Test Video');
      expect(list.first.status.value, DownloadStatus.starting);
      container.dispose();
    });

    test('updateProgress() should update the correct task', () {
      final container = ProviderContainer(overrides: [
        downloadDaoProvider.overrideWith((ref) => FakeDownloadDao()),
      ]);
      final notifier = container.read(downloadsListProvider.notifier);

      notifier.add(DownloadTask(id: '1', url: 'https://example.com/v.mp4', title: 'Video 1'));
      notifier.add(DownloadTask(id: '2', url: 'https://example.com/v2.mp4', title: 'Video 2'));

      notifier.updateProgress('1', 45);

      final list = container.read(downloadsListProvider);
      expect(list[0].progress.value, 45.0);
      expect(list[0].status.value, DownloadStatus.running);
      expect(list[1].progress.value, 0.0);
      container.dispose();
    });

    test('markComplete() should set status to completed and progress to 100', () {
      final container = ProviderContainer(overrides: [
        downloadDaoProvider.overrideWith((ref) => FakeDownloadDao()),
      ]);
      final notifier = container.read(downloadsListProvider.notifier);

      notifier.add(DownloadTask(id: '1', url: 'https://example.com/v.mp4', title: 'Test'));
      notifier.markComplete('1');

      final task = container.read(downloadsListProvider).first;
      expect(task.status.value, DownloadStatus.completed);
      expect(task.progress.value, 100.0);
      container.dispose();
    });
  });

  group('TabsNotifier Suspension & Restoration', () {
    test('addTab should add a new tab and set it active', () {
      final container = ProviderContainer();
      final notifier = container.read(tabsProvider.notifier);

      notifier.addTab('https://google.com');

      final tabs = container.read(tabsProvider);
      expect(tabs, hasLength(1));
      expect(tabs.first.url, 'https://google.com');
      expect(container.read(activeTabIdProvider), tabs.first.id);
      container.dispose();
    });

    test('suspendBackgroundTabs should suspend the oldest inactive tab and keep the active tab', () {
      final container = ProviderContainer();
      final notifier = container.read(tabsProvider.notifier);

      notifier.addTab('https://tab1.com'); // This sets tab1 active
      final id1 = container.read(activeTabIdProvider)!;

      notifier.addTab('https://tab2.com'); // This sets tab2 active
      final id2 = container.read(activeTabIdProvider)!;

      notifier.addTab('https://tab3.com'); // This sets tab3 active
      final id3 = container.read(activeTabIdProvider)!;

      // Currently tab3 is active. tab1 and tab2 are inactive.
      // tab1 was added first, so lastUsed for tab1 is oldest.
      notifier.suspendBackgroundTabs();

      final tabs = container.read(tabsProvider);
      final tab1 = tabs.firstWhere((t) => t.id == id1);
      final tab2 = tabs.firstWhere((t) => t.id == id2);
      final tab3 = tabs.firstWhere((t) => t.id == id3);

      expect(tab1.isSuspended, isTrue); // Oldest inactive suspended
      expect(tab2.isSuspended, isFalse);
      expect(tab3.isSuspended, isFalse); // Active tab NEVER suspended

      container.dispose();
    });

    test('setActiveTab should restore suspended tab and update lastUsed', () {
      final container = ProviderContainer();
      final notifier = container.read(tabsProvider.notifier);

      notifier.addTab('https://tab1.com');
      final id1 = container.read(activeTabIdProvider)!;

      notifier.addTab('https://tab2.com');
      final id2 = container.read(activeTabIdProvider)!;

      // Suspend tab1
      notifier.suspendBackgroundTabs();
      expect(container.read(tabsProvider).firstWhere((t) => t.id == id1).isSuspended, isTrue);

      // Activating tab1 should restore it
      notifier.setActiveTab(id1);

      final tab1 = container.read(tabsProvider).firstWhere((t) => t.id == id1);
      expect(tab1.isSuspended, isFalse);
      expect(container.read(activeTabIdProvider), id1);

      container.dispose();
    });
  });
}
