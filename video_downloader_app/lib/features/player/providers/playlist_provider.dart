import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:uuid/uuid.dart';

final playlistsProvider = NotifierProvider<PlaylistNotifier, List<Playlist>>(() {
  return PlaylistNotifier();
});

class PlaylistNotifier extends Notifier<List<Playlist>> {
  @override
  List<Playlist> build() {
    _loadPlaylists();
    return [];
  }

  static const _key = 'user_playlists';
  final _uuid = const Uuid();

  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getStringList(_key);
      if (data != null) {
        state = data.map((e) => Playlist.fromJson(jsonDecode(e))).toList();
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _savePlaylists(List<Playlist> currentPlaylists) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = currentPlaylists.map((e) => jsonEncode(e.toJson())).toList();
      await prefs.setStringList(_key, data);
    } catch (e) {
      // Handle error
    }
  }

  Future<void> addPlaylist(String name) async {
    final newPlaylist = Playlist(id: _uuid.v4(), name: name);
    final newState = [...state, newPlaylist];
    state = newState;
    await _savePlaylists(newState);
  }

  Future<void> deletePlaylist(String id) async {
    final newState = state.where((p) => p.id != id).toList();
    state = newState;
    await _savePlaylists(newState);
  }

  Future<void> renamePlaylist(String id, String newName) async {
    final newState = state.map((p) {
      if (p.id == id) {
        return p.copyWith(name: newName);
      }
      return p;
    }).toList();
    state = newState;
    await _savePlaylists(newState);
  }

  Future<void> addFileToPlaylist(String playlistId, String filePath) async {
    final newState = state.map((p) {
      if (p.id == playlistId) {
        if (!p.filePaths.contains(filePath)) {
          return p.copyWith(filePaths: [...p.filePaths, filePath]);
        }
      }
      return p;
    }).toList();
    state = newState;
    await _savePlaylists(newState);
  }

  Future<void> removeFileFromPlaylist(String playlistId, String filePath) async {
    final newState = state.map((p) {
      if (p.id == playlistId) {
        final newPaths = p.filePaths.where((f) => f != filePath).toList();
        return p.copyWith(filePaths: newPaths);
      }
      return p;
    }).toList();
    state = newState;
    await _savePlaylists(newState);
  }
}
