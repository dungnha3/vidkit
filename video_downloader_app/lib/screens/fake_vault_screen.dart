import 'package:flutter/material.dart';

/// A decoy vault screen shown when the user enters the fake PIN.
/// Displays plausible-but-innocuous files to maintain the illusion.
class FakeVaultScreen extends StatelessWidget {
  const FakeVaultScreen({super.key});

  static final _fakeFiles = [
    _FakeFile('How to Learn Flutter', 'flutter_intro.mp4', '2.3 MB'),
    _FakeFile('Cooking Basics', 'pasta_recipe.mp4', '4.1 MB'),
    _FakeFile('Workout Routine', 'morning_exercise.mp4', '3.7 MB'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('My Videos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF151B2C),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _fakeFiles.length,
        separatorBuilder: (_, _) => const Divider(color: Color(0xFF293244), height: 1),
        itemBuilder: (_, i) {
          final file = _fakeFiles[i];
          return ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.play_circle_fill, color: Color(0xFF06B6D4), size: 24),
            ),
            title: Text(file.title,
                style: const TextStyle(color: Color(0xFFF9FAFB), fontSize: 14)),
            subtitle: Text(
              '${file.filename} • ${file.size}',
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
            ),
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
  const _FakeFile(this.title, this.filename, this.size);
}
