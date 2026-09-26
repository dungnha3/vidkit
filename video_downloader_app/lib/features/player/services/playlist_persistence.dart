import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';

abstract interface class PlaylistPersistence {
  Future<List<Playlist>> load();

  Future<void> save(List<Playlist> playlists);
}

class SharedPreferencesPlaylistPersistence implements PlaylistPersistence {
  static const key = 'user_playlists';

  SharedPreferencesPlaylistPersistence(this._preferencesLoader);

  final Future<SharedPreferences> Function() _preferencesLoader;

  @override
  Future<List<Playlist>> load() async {
    final preferences = await _preferencesLoader();
    final encoded = preferences.getStringList(key);
    if (encoded == null) return const [];

    return encoded
        .map((entry) {
          final decoded = jsonDecode(entry);
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException('Playlist entry is not an object');
          }
          return Playlist.fromJson(decoded);
        })
        .toList(growable: false);
  }

  @override
  Future<void> save(List<Playlist> playlists) async {
    final preferences = await _preferencesLoader();
    final encoded = playlists.map((playlist) => jsonEncode(playlist.toJson()));
    final saved = await preferences.setStringList(key, encoded.toList());
    if (!saved) {
      throw StateError('Unable to persist playlists');
    }
  }
}

final playlistPersistenceProvider = Provider<PlaylistPersistence>((ref) {
  return SharedPreferencesPlaylistPersistence(SharedPreferences.getInstance);
});
