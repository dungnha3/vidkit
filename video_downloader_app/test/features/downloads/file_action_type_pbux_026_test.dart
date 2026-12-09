import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/media_file_type.dart';

import '../../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('shared classifier covers video, audio, image and unsupported extensions', () {
    expect(
      MediaFileClassifier.classifyPath('/library/clip.MP4'),
      MediaFileType.video,
    );
    expect(
      MediaFileClassifier.classifyPath(r'C:\library\track.M4A'),
      MediaFileType.audio,
    );
    expect(
      MediaFileClassifier.classifyPath('/library/cover.jpg'),
      MediaFileType.image,
    );
    expect(
      MediaFileClassifier.classifyPath('/library/notes.pdf'),
      MediaFileType.unsupported,
    );
  });

  test('audio extraction rejects a same-path output before platform work', () async {
    final result = await AudioExtractor.extract('/library/track.m4a');
    expect(result, isNull);
  });

  testWidgets('Files action sheet only exposes media operations for its type', (
    tester,
  ) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('file-actions-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));
    final video = File('${directory.path}${Platform.pathSeparator}clip.mp4');
    final audio = File('${directory.path}${Platform.pathSeparator}track.m4a');
    final image = File('${directory.path}${Platform.pathSeparator}cover.jpg');
    await tester.runAsync(() async {
      await video.writeAsBytes([1]);
      await audio.writeAsBytes([1]);
      await image.writeAsBytes([1]);
    });

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [directory],
        thumbnailPathFor: (_) async => null,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options for track.m4a'));
    await tester.pumpAndSettle();
    expect(find.text('Play audio'), findsOneWidget);
    expect(find.text('Extract audio (M4A)'), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options for cover.jpg'));
    await tester.pumpAndSettle();
    expect(find.text('Play video'), findsNothing);
    expect(find.text('Play audio'), findsNothing);
    expect(find.text('Extract audio (M4A)'), findsNothing);
  });
}
