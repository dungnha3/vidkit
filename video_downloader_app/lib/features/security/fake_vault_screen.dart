import 'package:flutter/material.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';

/// A decoy vault screen shown when the user enters the fake PIN.
/// Displays plausible-but-innocuous files to maintain the illusion.
class FakeVaultScreen extends StatelessWidget {
  const FakeVaultScreen({super.key});

  static final _fakeFiles = [
    const _FakeFile(
      'Học Flutter cơ bản', 
      'flutter_intro.mp4', 
      '2.3 MB',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4'
    ),
    const _FakeFile(
      'Nấu ăn cơ bản', 
      'pasta_recipe.mp4', 
      '4.1 MB',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4'
    ),
    const _FakeFile(
      'Bài tập thể dục sáng', 
      'morning_exercise.mp4', 
      '3.7 MB',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final onSurfaceColor = Theme.of(context).colorScheme.onSurface;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Video của tôi', 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: onSurfaceColor)
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
        elevation: 0.5,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _fakeFiles.length,
        itemBuilder: (_, i) {
          final file = _fakeFiles[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: isLight ? Colors.white : const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLight ? const Color(0xFFE5E7EB) : const Color(0xFF293244),
              ),
            ),
            child: ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isLight ? const Color(0xFFF3F4F6) : const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.play_circle_fill, color: Theme.of(context).colorScheme.primary, size: 28),
              ),
              title: Text(file.title,
                  style: TextStyle(color: onSurfaceColor, fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${file.filename} • ${file.size}',
                  style: TextStyle(color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF), fontSize: 12),
                ),
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PlayerScreen(
                      filePath: file.videoUrl,
                      title: file.title,
                    ),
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

class _FakeFile {
  const _FakeFile(this.title, this.filename, this.size, this.videoUrl);
  final String title;
  final String filename;
  final String size;
  final String videoUrl;
}