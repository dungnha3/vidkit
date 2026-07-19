import 'package:flutter/material.dart';
import 'player_screen.dart';

/// A decoy vault screen shown when the user enters the fake PIN.
/// Displays plausible-but-innocuous files to maintain the illusion.
class FakeVaultScreen extends StatelessWidget {
  const FakeVaultScreen({super.key});

  static final _fakeFiles = [
    _FakeFile(
      'How to Learn Flutter', 
      'flutter_intro.mp4', 
      '2.3 MB',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4'
    ),
    _FakeFile(
      'Cooking Basics', 
      'pasta_recipe.mp4', 
      '4.1 MB',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4'
    ),
    _FakeFile(
      'Workout Routine', 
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
          'My Videos', 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: onSurfaceColor)
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
        elevation: 0.5,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _fakeFiles.length,
        separatorBuilder: (_, _) => Divider(color: isLight ? Colors.grey[200] : const Color(0xFF293244), height: 1),
        itemBuilder: (_, i) {
          final file = _fakeFiles[i];
          return ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isLight ? const Color(0xFFE5E7EB) : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.play_circle_fill, color: Color(0xFF06B6D4), size: 24),
            ),
            title: Text(file.title,
                style: TextStyle(color: onSurfaceColor, fontSize: 14)),
            subtitle: Text(
              '${file.filename} • ${file.size}',
              style: TextStyle(color: isLight ? Colors.grey[600] : const Color(0xFF9CA3AF), fontSize: 12),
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
          );
        },
      ),
    );
  }
}

class _FakeFile {
  final String title;
  final String filename;
  final String size;
  final String videoUrl;
  const _FakeFile(this.title, this.filename, this.size, this.videoUrl);
}
