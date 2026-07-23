import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';

class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});

  void _showCreatePlaylistDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Tạo Danh Sách Phát', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Tên danh sách phát',
            hintStyle: TextStyle(color: Colors.white54),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                ref.read(playlistsProvider.notifier).addPlaylist(text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Tạo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Danh Sách Phát'),
        backgroundColor: const Color(0xFF151B2C),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).colorScheme.primary,
        onPressed: () => _showCreatePlaylistDialog(context, ref),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: playlists.isEmpty
          ? const Center(
              child: Text(
                'Chưa có danh sách phát nào.\nHãy tạo mới ngay!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                return Card(
                  color: const Color(0xFF1E293B),
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.queue_music, color: Theme.of(context).colorScheme.primary),
                    ),
                    title: Text(
                      playlist.name,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${playlist.filePaths.length} mục',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white54),
                      color: const Color(0xFF0B0F19),
                      onSelected: (val) {
                        if (val == 'delete') {
                          ref.read(playlistsProvider.notifier).deletePlaylist(playlist.id);
                        } else if (val == 'rename') {
                          // Rename dialog
                        }
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'rename',
                          child: Text('Đổi tên', style: TextStyle(color: Colors.white)),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Xóa', style: TextStyle(color: Colors.redAccent)),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

class PlaylistDetailScreen extends ConsumerWidget {
  final String playlistId;
  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    final playlist = playlists.firstWhere(
      (p) => p.id == playlistId,
      orElse: () => Playlist(id: '', name: 'Lỗi'),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: Text(playlist.name),
        backgroundColor: const Color(0xFF151B2C),
        foregroundColor: Colors.white,
        actions: [
          if (playlist.filePaths.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.play_arrow),
              onPressed: () {
                // Pass playlist to PlayerScreen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlayerScreen(
                      playlistPaths: playlist.filePaths,
                      title: playlist.name,
                    ),
                  ),
                );
              },
            )
        ],
      ),
      body: playlist.filePaths.isEmpty
          ? const Center(
              child: Text(
                'Danh sách phát trống.\nHãy thêm tệp tin từ thư viện.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: playlist.filePaths.length,
              itemBuilder: (context, index) {
                final path = playlist.filePaths[index];
                final name = path.split('/').last;
                final file = File(path);
                final exists = file.existsSync();

                return ListTile(
                  leading: Icon(
                    exists ? Icons.music_note : Icons.error_outline,
                    color: exists ? Theme.of(context).colorScheme.primary : Colors.red,
                  ),
                  title: Text(
                    name,
                    style: TextStyle(
                      color: exists ? Colors.white : Colors.white38,
                      decoration: exists ? null : TextDecoration.lineThrough,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.white38),
                    onPressed: () {
                      ref.read(playlistsProvider.notifier).removeFileFromPlaylist(playlist.id, path);
                    },
                  ),
                  onTap: () {
                    if (exists) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlayerScreen(
                            playlistPaths: playlist.filePaths,
                            initialIndex: index,
                            title: playlist.name,
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            ),
    );
  }
}