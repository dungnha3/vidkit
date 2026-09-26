import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';

import '../../helpers/pump_app.dart';

class _FixedPlaylistsNotifier extends PlaylistNotifier {
  _FixedPlaylistsNotifier(this.playlists);

  final List<Playlist> playlists;

  @override
  PlaylistCollectionState build() => PlaylistCollectionState.ready(playlists);

  @override
  Future<void> addFileToPlaylist(String playlistId, String filePath) async {
    state = PlaylistCollectionState.ready(
      state.playlists.map((p) {
        if (p.id == playlistId && !p.filePaths.contains(filePath)) {
          return p.copyWith(filePaths: [...p.filePaths, filePath]);
        }
        return p;
      }).toList(),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('PBUX-030 Add Files to Playlist', () {
    test('PlaylistNotifier adds file and avoids duplicates', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(playlistsProvider.notifier);
      final playlist = await notifier.addPlaylist('Rock Favorites');
      expect(playlist.name, 'Rock Favorites');
      expect(playlist.filePaths, isEmpty);

      await notifier.addFileToPlaylist(playlist.id, '/storage/song1.mp3');
      var updated = container
          .read(playlistsProvider)
          .playlists
          .firstWhere((p) => p.id == playlist.id);
      expect(updated.filePaths, ['/storage/song1.mp3']);

      // Adding duplicate should not duplicate
      await notifier.addFileToPlaylist(playlist.id, '/storage/song1.mp3');
      updated = container
          .read(playlistsProvider)
          .playlists
          .firstWhere((p) => p.id == playlist.id);
      expect(updated.filePaths, ['/storage/song1.mp3']);

      // Adding second file
      await notifier.addFileToPlaylist(playlist.id, '/storage/song2.mp3');
      updated = container
          .read(playlistsProvider)
          .playlists
          .firstWhere((p) => p.id == playlist.id);
      expect(updated.filePaths, ['/storage/song1.mp3', '/storage/song2.mp3']);
    });

    testWidgets(
      'PlaylistDetailScreen empty state has Add Files action and opens file selection',
      (tester) async {
        final playlist = Playlist(
          id: 'test-playlist-id',
          name: 'Workout Mix',
          filePaths: const [],
        );

        final notifier = _FixedPlaylistsNotifier([playlist]);

        await tester.pumpApp(
          PlaylistDetailScreen(
            playlistId: playlist.id,
            loadMediaFiles: () async => [File('/storage/track1.mp3')],
          ),
          locale: const Locale('en'),
          overrides: [playlistsProvider.overrideWith(() => notifier)],
        );
        await tester.pumpAndSettle();

        expect(find.text('This playlist is empty'), findsOneWidget);
        expect(
          find.text('Add files from the Library to start listening.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('add-files-empty-button')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.play_arrow), findsNothing);

        // Tap Add files button
        await tester.tap(find.byKey(const ValueKey('add-files-empty-button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const ValueKey('close-add-files-sheet')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('add-file-tile-track1.mp3')),
          findsOneWidget,
        );

        // Tap track1 to add it
        await tester.tap(
          find.byKey(const ValueKey('add-file-tile-track1.mp3')),
        );
        await tester.pump();

        // Close sheet
        await tester.tap(find.byKey(const ValueKey('close-add-files-sheet')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Now playlist has track1.mp3 and is not empty
        expect(find.text('track1.mp3'), findsOneWidget);
        expect(find.text('This playlist is empty'), findsNothing);
        expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      },
    );
  });
}
