import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:video_downloader_app/features/player/services/playlist_persistence.dart';

enum PlaylistLoadPhase { loading, ready, error }

class PlaylistCollectionState {
  PlaylistCollectionState({
    required this.phase,
    required List<Playlist> playlists,
    this.error,
  }) : playlists = List<Playlist>.unmodifiable(playlists);

  factory PlaylistCollectionState.loading({
    List<Playlist> playlists = const [],
  }) {
    return PlaylistCollectionState(
      phase: PlaylistLoadPhase.loading,
      playlists: playlists,
    );
  }

  factory PlaylistCollectionState.ready(List<Playlist> playlists) {
    return PlaylistCollectionState(
      phase: PlaylistLoadPhase.ready,
      playlists: playlists,
    );
  }

  factory PlaylistCollectionState.error(
    Object error, {
    List<Playlist> playlists = const [],
  }) {
    return PlaylistCollectionState(
      phase: PlaylistLoadPhase.error,
      playlists: playlists,
      error: error,
    );
  }

  final PlaylistLoadPhase phase;
  final List<Playlist> playlists;
  final Object? error;

  bool get isLoading => phase == PlaylistLoadPhase.loading;
  bool get isReady => phase == PlaylistLoadPhase.ready;
  bool get hasError => phase == PlaylistLoadPhase.error;
}

final playlistsProvider =
    NotifierProvider<PlaylistNotifier, PlaylistCollectionState>(() {
      return PlaylistNotifier();
    });

class PlaylistNotifier extends Notifier<PlaylistCollectionState> {
  static const _uuid = Uuid();

  Future<void>? _loadFuture;
  int _loadGeneration = 0;
  Future<void> _mutationTail = Future<void>.value();
  late PlaylistPersistence _persistence;

  @override
  PlaylistCollectionState build() {
    _persistence = ref.read(playlistPersistenceProvider);
    final generation = ++_loadGeneration;
    _loadFuture = _hydrate(generation);
    ref.onDispose(() => _loadGeneration++);
    return PlaylistCollectionState.loading();
  }

  @visibleForTesting
  Future<void> get whenHydratedForTesting =>
      _loadFuture ?? Future<void>.value();

  Future<void> _hydrate(int generation) async {
    try {
      final loaded = await _persistence.load();
      if (generation != _loadGeneration) return;
      state = PlaylistCollectionState.ready(loaded);
    } catch (error) {
      if (generation != _loadGeneration) return;
      state = PlaylistCollectionState.error(error, playlists: state.playlists);
    }
  }

  Future<void> retryLoad() => _serialize(() async {
    final generation = ++_loadGeneration;
    state = PlaylistCollectionState.loading(playlists: state.playlists);
    final future = _hydrate(generation);
    _loadFuture = future;
    await future;
  });

  Future<void> _waitUntilReady() async {
    await _loadFuture;
    if (!state.isReady) {
      throw StateError('Playlists are not available');
    }
  }

  Future<T> _serialize<T>(Future<T> Function() action) async {
    final previous = _mutationTail;
    final release = Completer<void>();
    _mutationTail = release.future;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }

  Future<Playlist> createPlaylist({
    required String name,
    String? initialFilePath,
  }) {
    return _serialize(() async {
      await _waitUntilReady();
      final filePaths = initialFilePath == null
          ? const <String>[]
          : [initialFilePath];
      final playlist = Playlist(
        id: _uuid.v4(),
        name: name,
        filePaths: filePaths,
      );
      final next = [...state.playlists, playlist];
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
      return playlist;
    });
  }

  Future<Playlist> addPlaylist(String name) {
    return createPlaylist(name: name);
  }

  Future<void> deletePlaylist(String id) {
    return _serialize(() async {
      await _waitUntilReady();
      final next = state.playlists
          .where((playlist) => playlist.id != id)
          .toList();
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
    });
  }

  Future<void> renamePlaylist(String id, String newName) {
    return _serialize(() async {
      await _waitUntilReady();
      final next = state.playlists
          .map(
            (playlist) =>
                playlist.id == id ? playlist.copyWith(name: newName) : playlist,
          )
          .toList();
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
    });
  }

  Future<void> addFileToPlaylist(String playlistId, String filePath) {
    return _serialize(() async {
      await _waitUntilReady();
      final next = state.playlists
          .map(
            (playlist) =>
                playlist.id == playlistId &&
                    !playlist.filePaths.contains(filePath)
                ? playlist.copyWith(
                    filePaths: [...playlist.filePaths, filePath],
                  )
                : playlist,
          )
          .toList();
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
    });
  }

  Future<void> removeFileFromPlaylist(String playlistId, String filePath) {
    return _serialize(() async {
      await _waitUntilReady();
      final next = state.playlists
          .map(
            (playlist) => playlist.id == playlistId
                ? playlist.copyWith(
                    filePaths: playlist.filePaths
                        .where((path) => path != filePath)
                        .toList(),
                  )
                : playlist,
          )
          .toList();
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
    });
  }

  /// Replaces a canonical file path in every playlist after durable storage
  /// succeeds. This remains idempotent for file-mutation propagation.
  Future<void> replaceFilePath(String oldPath, String newPath) {
    return _serialize(() async {
      await _waitUntilReady();
      final next = state.playlists
          .map(
            (playlist) => playlist.filePaths.contains(oldPath)
                ? playlist.copyWith(
                    filePaths: playlist.filePaths
                        .map((path) => path == oldPath ? newPath : path)
                        .toList(),
                  )
                : playlist,
          )
          .toList();
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
    });
  }

  /// Removes a canonical file path in every playlist after durable storage
  /// succeeds. This remains idempotent for file-mutation propagation.
  Future<void> removeFilePath(String path) {
    return _serialize(() async {
      await _waitUntilReady();
      final next = state.playlists
          .map(
            (playlist) => playlist.copyWith(
              filePaths: playlist.filePaths
                  .where((item) => item != path)
                  .toList(),
            ),
          )
          .toList();
      await _persistence.save(next);
      state = PlaylistCollectionState.ready(next);
    });
  }
}
