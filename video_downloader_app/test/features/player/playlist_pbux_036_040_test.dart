import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/features/player/services/playlist_persistence.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

class _FakePlaylistPersistence implements PlaylistPersistence {
  _FakePlaylistPersistence({
    List<Playlist> initial = const [],
    List<Object?> loadOutcomes = const [],
    this.saveError,
  }) : _initial = List<Playlist>.of(initial),
       _loadOutcomes = List<Object?>.of(loadOutcomes);

  final List<Playlist> _initial;
  final List<Object?> _loadOutcomes;
  Object? saveError;
  final List<List<Playlist>> savedSnapshots = [];
  Completer<List<Playlist>>? pendingLoad;
  Completer<void>? pendingSave;
  Completer<void>? saveStarted;
  Completer<void>? readBarrier;

  @override
  Future<List<Playlist>> load() async {
    final pending = pendingLoad;
    if (pending != null) return pending.future;
    if (_loadOutcomes.isNotEmpty) {
      final outcome = _loadOutcomes.removeAt(0);
      if (outcome != null) throw outcome;
    }
    final snapshot = List<Playlist>.of(_initial);
    await readBarrier?.future;
    return snapshot;
  }

  @override
  Future<void> save(List<Playlist> playlists) async {
    if (saveStarted != null && !saveStarted!.isCompleted) saveStarted!.complete();
    await pendingSave?.future;
    savedSnapshots.add(List<Playlist>.of(playlists));
    final error = saveError;
    if (error != null) throw error;
    _initial..clear()..addAll(playlists);
  }
}

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

ProviderContainer _makeContainer(_FakePlaylistPersistence persistence) {
  final container = ProviderContainer(
    overrides: [playlistPersistenceProvider.overrideWithValue(persistence)],
  );
  addTearDown(container.dispose);
  return container;
}

Future<ProviderContainer> _makeReadyContainer(
  _FakePlaylistPersistence persistence,
) async {
  final container = _makeContainer(persistence);
  await container.read(playlistsProvider.notifier).whenHydratedForTesting;
  return container;
}

Future<ProviderContainer> _pumpPlaylistApp(
  WidgetTester tester, {
  required _FakePlaylistPersistence persistence,
  required Widget home,
}) async {
  final container = _makeContainer(persistence);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  return container;
}

void main() {
  test('reload cannot replace a newer committed playlist mutation', () async {
    final persistence = _FakePlaylistPersistence(initial: [Playlist(id: 'p1', name: 'Old')]);
    final container = await _makeReadyContainer(persistence);
    final notifier = container.read(playlistsProvider.notifier);
    persistence.pendingSave = Completer<void>();
    persistence.saveStarted = Completer<void>();
    final rename = notifier.renamePlaylist('p1', 'New');
    await persistence.saveStarted!.future;
    persistence.readBarrier = Completer<void>();
    final reload = notifier.retryLoad();
    persistence.pendingSave!.complete();
    await rename;
    persistence.readBarrier!.complete();
    await reload;
    expect(container.read(playlistsProvider).playlists.single.name, 'New');
  });
  test('PBUX-036: load exposes loading then ready, not false empty', () async {
    final load = Completer<List<Playlist>>();
    final persistence = _FakePlaylistPersistence()..pendingLoad = load;
    final container = _makeContainer(persistence);
    final notifier = container.read(playlistsProvider.notifier);

    expect(container.read(playlistsProvider).phase, PlaylistLoadPhase.loading);
    load.complete([Playlist(id: 'p1', name: 'Saved')]);
    await notifier.whenHydratedForTesting;

    expect(container.read(playlistsProvider).phase, PlaylistLoadPhase.ready);
    expect(container.read(playlistsProvider).playlists.single.name, 'Saved');
  });

  test(
    'PBUX-036: load failure is distinct and retry reloads storage',
    () async {
      final persistence = _FakePlaylistPersistence(
        loadOutcomes: [StateError('disk'), null],
      );
      final container = _makeContainer(persistence);
      final notifier = container.read(playlistsProvider.notifier);

      await notifier.whenHydratedForTesting;
      expect(container.read(playlistsProvider).phase, PlaylistLoadPhase.error);

      // The second outcome is consumed as a successful empty reload.
      await notifier.retryLoad();
      expect(container.read(playlistsProvider).phase, PlaylistLoadPhase.ready);
    },
  );

  test(
    'PBUX-036: mutation admitted during hydration survives old snapshot',
    () async {
      final load = Completer<List<Playlist>>();
      final persistence = _FakePlaylistPersistence()..pendingLoad = load;
      final container = _makeContainer(persistence);
      final notifier = container.read(playlistsProvider.notifier);
      final addFuture = notifier.addPlaylist('New');

      load.complete([Playlist(id: 'old', name: 'Old')]);
      await addFuture;

      expect(
        container.read(playlistsProvider).playlists.map((p) => p.name),
        containsAll(<String>['Old', 'New']),
      );
      expect(
        persistence.savedSnapshots.single.map((p) => p.name),
        containsAll(<String>['Old', 'New']),
      );
    },
  );

  test('PBUX-037: save failure leaves state unchanged and rethrows', () async {
    final persistence = _FakePlaylistPersistence(
      initial: [Playlist(id: 'p1', name: 'Old')],
      saveError: StateError('read-only'),
    );
    final container = await _makeReadyContainer(persistence);
    final notifier = container.read(playlistsProvider.notifier);

    await expectLater(notifier.renamePlaylist('p1', 'New'), throwsStateError);
    expect(container.read(playlistsProvider).playlists.single.name, 'Old');
  });

  test('PBUX-037: concurrent mutations serialize from latest state', () async {
    final persistence = _FakePlaylistPersistence();
    final container = await _makeReadyContainer(persistence);
    final notifier = container.read(playlistsProvider.notifier);

    await Future.wait([notifier.addPlaylist('A'), notifier.addPlaylist('B')]);

    expect(
      container.read(playlistsProvider).playlists.map((p) => p.name),
      containsAll(<String>['A', 'B']),
    );
    expect(persistence.savedSnapshots, hasLength(2));
    expect(persistence.savedSnapshots.last, hasLength(2));
  });

  test(
    'PBUX-040: create with file persists collection and membership atomically',
    () async {
      final persistence = _FakePlaylistPersistence();
      final container = await _makeReadyContainer(persistence);
      final playlist = await container
          .read(playlistsProvider.notifier)
          .createPlaylist(
            name: 'Saved media',
            initialFilePath: r'C:\media\song.mp4',
          );

      expect(playlist.filePaths, [r'C:\media\song.mp4']);
      expect(persistence.savedSnapshots, hasLength(1));
      expect(persistence.savedSnapshots.single.single.filePaths, [
        r'C:\media\song.mp4',
      ]);
    },
  );

  testWidgets('PBUX-036: overview distinguishes loading from ready-empty', (
    tester,
  ) async {
    final load = Completer<List<Playlist>>();
    final persistence = _FakePlaylistPersistence()..pendingLoad = load;
    await _pumpPlaylistApp(
      tester,
      persistence: persistence,
      home: const PlaylistScreen(),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    load.complete(const []);
    await tester.pump();
    expect(find.text('No playlists yet'), findsOneWidget);
  });

  testWidgets('PBUX-036: load error offers retry without false empty copy', (
    tester,
  ) async {
    final persistence = _FakePlaylistPersistence(
      loadOutcomes: [StateError('disk'), null],
      initial: [Playlist(id: 'recovered', name: 'Recovered')],
    );
    final container = await _pumpPlaylistApp(
      tester,
      persistence: persistence,
      home: const PlaylistScreen(),
    );
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pump();

    expect(find.text('Could not load playlists'), findsOneWidget);
    expect(find.text('No playlists yet'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pump();
    expect(find.text('Recovered'), findsOneWidget);
  });

  testWidgets('PBUX-040: blank create keeps dialog open with inline error', (
    tester,
  ) async {
    final persistence = _FakePlaylistPersistence();
    final container = await _pumpPlaylistApp(
      tester,
      persistence: persistence,
      home: const PlaylistScreen(),
    );
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pump();

    await tester.tap(find.byTooltip('Create playlist'));
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('A playlist name is required.'), findsOneWidget);
  });

  testWidgets('PBUX-038: rename action persists and updates the card', (
    tester,
  ) async {
    final persistence = _FakePlaylistPersistence(
      initial: [Playlist(id: 'p1', name: 'Old')],
    );
    final container = await _pumpPlaylistApp(
      tester,
      persistence: persistence,
      home: const PlaylistScreen(),
    );
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pump();

    await tester.tap(find.byTooltip('Options for Old'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'New');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('New'), findsOneWidget);
    expect(find.text('Old'), findsNothing);
  });

  testWidgets('PBUX-039: delete confirmation retains the media file', (
    tester,
  ) async {
    late Directory directory;
    late File file;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('playlist-039-');
      file = File('${directory.path}${Platform.pathSeparator}song.mp3');
      await file.writeAsBytes([1]);
    });
    addTearDown(() => directory.delete(recursive: true));
    final persistence = _FakePlaylistPersistence(
      initial: [
        Playlist(id: 'p1', name: 'Mix', filePaths: [file.path]),
      ],
    );
    final container = await _pumpPlaylistApp(
      tester,
      persistence: persistence,
      home: const PlaylistScreen(),
    );
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pump();

    await tester.tap(find.byTooltip('Options for Mix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    expect(
      find.text('The media files will remain on this device.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Delete playlist'));
    await tester.pump();

    expect(find.text('Mix'), findsNothing);
    expect(file.existsSync(), isTrue);
  });

  testWidgets('PBUX-039: remove confirmation retains the media file', (
    tester,
  ) async {
    late Directory directory;
    late File file;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('playlist-039-');
      file = File('${directory.path}${Platform.pathSeparator}song.mp3');
      await file.writeAsBytes([1]);
    });
    addTearDown(() => directory.delete(recursive: true));
    final playlist = Playlist(id: 'p1', name: 'Mix', filePaths: [file.path]);
    final persistence = _FakePlaylistPersistence(initial: [playlist]);
    final container = await _pumpPlaylistApp(
      tester,
      persistence: persistence,
      home: PlaylistDetailScreen(playlistId: playlist.id),
    );
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pump();

    await tester.tap(find.byTooltip('Remove song.mp3 from playlist'));
    await tester.pump();
    expect(
      find.text('The media file will remain on this device.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Remove'));
    await tester.pump();

    expect(find.text('song.mp3'), findsNothing);
    expect(file.existsSync(), isTrue);
  });

  testWidgets('PBUX-037: Files selector distinguishes pending playlist load', (
    tester,
  ) async {
    late Directory directory;
    late File file;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('playlist-files-');
      file = File('${directory.path}${Platform.pathSeparator}song.mp4');
      await file.writeAsBytes([1]);
    });
    addTearDown(() => directory.delete(recursive: true));
    FlutterSecureStorage.setMockInitialValues({});

    final load = Completer<List<Playlist>>();
    final persistence = _FakePlaylistPersistence()..pendingLoad = load;
    final container = ProviderContainer(
      overrides: [
        playlistPersistenceProvider.overrideWithValue(persistence),
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: FilesScreen(
            loadDirectories: () async => [directory],
            thumbnailPathFor: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('song.mp4'), findsOneWidget);

    await tester.tap(find.byTooltip('Options for song.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to playlist'));
    await tester.pump();
    expect(find.text('Loading playlists'), findsOneWidget);

    load.complete([Playlist(id: 'p1', name: 'Saved')]);
    await container.read(playlistsProvider.notifier).whenHydratedForTesting;
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
  });
}
