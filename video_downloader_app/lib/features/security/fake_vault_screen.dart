import 'package:flutter/material.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

/// A decoy vault screen shown when the user enters the fake PIN.
/// Displays plausible-but-innocuous files to maintain the illusion.
class FakeVaultScreen extends StatelessWidget {
  const FakeVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fakeFiles = [
      _FakeFile(
        l10n.fakeVaultFlutterIntro,
        'flutter_intro.mp4',
        '2.3 MB',
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
      ),
      _FakeFile(
        l10n.fakeVaultCookingBasics,
        'pasta_recipe.mp4',
        '4.1 MB',
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
      ),
      _FakeFile(
        l10n.fakeVaultMorningExercise,
        'morning_exercise.mp4',
        '3.7 MB',
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fakeVaultTitle)),
      body: ListView.builder(
        padding: const EdgeInsets.all(UiSpacing.standard),
        itemCount: fakeFiles.length,
        itemBuilder: (_, i) {
          final file = fakeFiles[i];
          return Card(
            key: ValueKey('fake-vault-file-$i'),
            margin: const EdgeInsets.only(bottom: UiSpacing.related),
            child: ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(UiRadius.control),
                ),
                child: Icon(Icons.play_circle_fill, color: colors.primary),
              ),
              title: Text(
                file.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${file.filename} • ${file.size}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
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
