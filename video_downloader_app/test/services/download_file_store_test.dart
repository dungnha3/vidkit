import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

void main() {
  group('DownloadFileStore', () {
    test('uses and creates the configured custom directory', () async {
      final root = await Directory.systemTemp.createTemp(
        'download-file-store-custom-',
      );
      addTearDown(() => root.delete(recursive: true));
      final customPath = '${root.path}${Platform.pathSeparator}chosen';
      var externalDirectoryWasRead = false;
      final store = DownloadFileStore(
        isAndroid: true,
        loadCustomDirectory: () async => customPath,
        loadExternalDirectory: () async {
          externalDirectoryWasRead = true;
          return root;
        },
        loadDocumentsDirectory: () async => root,
        loadPublicDirectory: (_) async => root,
        publishPublicFile: (_, _) async => throw StateError('not expected'),
      );

      final directory = await store.directory();

      expect(directory.path, customPath);
      expect(await directory.exists(), isTrue);
      expect(externalDirectoryWasRead, isFalse);
    });

    test('stages Android downloads privately before publishing', () async {
      final root = await Directory.systemTemp.createTemp(
        'download-file-store-android-',
      );
      addTearDown(() => root.delete(recursive: true));
      final store = DownloadFileStore(
        isAndroid: true,
        loadCustomDirectory: () async => null,
        loadExternalDirectory: () async => root,
        loadDocumentsDirectory: () async =>
            throw StateError('documents fallback should not be used'),
        loadPublicDirectory: (_) async =>
            throw StateError('public directory should not be used to stage'),
        publishPublicFile: (_, _) async =>
            throw StateError('publish should not run yet'),
      );

      final destination = await store.destinationFor(
        title: 'Clip',
        sourceUrl: 'https://example.com/clip.mp4',
      );

      expect(
        destination.parent.path,
        '${root.path}${Platform.pathSeparator}.pending',
      );
      expect(await destination.parent.exists(), isTrue);
    });

    test('publishes default Android video and audio to their public folders', () async {
      final root = await Directory.systemTemp.createTemp(
        'download-file-store-public-',
      );
      addTearDown(() => root.delete(recursive: true));
      final publishedKinds = <bool>[];
      final store = DownloadFileStore(
        isAndroid: true,
        loadCustomDirectory: () async => null,
        loadExternalDirectory: () async => root,
        loadDocumentsDirectory: () async => root,
        loadPublicDirectory: (bool isAudioOnly) async => Directory(
          '${root.path}${Platform.pathSeparator}${isAudioOnly ? 'Music' : 'Movies'}${Platform.pathSeparator}VidKit',
        ),
        publishPublicFile: (File file, bool isAudioOnly) async {
          publishedKinds.add(isAudioOnly);
          return File(
            '${root.path}${Platform.pathSeparator}${isAudioOnly ? 'Music' : 'Movies'}${Platform.pathSeparator}VidKit${Platform.pathSeparator}${file.uri.pathSegments.last}',
          );
        },
      );
      final stagedVideo = File('${root.path}${Platform.pathSeparator}clip.mp4');
      final stagedAudio = File('${root.path}${Platform.pathSeparator}song.mp3');

      final video = await store.finalizeDownload(
        stagedVideo,
        isAudioOnly: false,
      );
      final audio = await store.finalizeDownload(
        stagedAudio,
        isAudioOnly: true,
      );
      final directories = await store.directories();

      expect(publishedKinds, [false, true]);
      expect(
        video.path,
        contains(
          '${Platform.pathSeparator}Movies${Platform.pathSeparator}VidKit',
        ),
      );
      expect(
        audio.path,
        contains(
          '${Platform.pathSeparator}Music${Platform.pathSeparator}VidKit',
        ),
      );
      expect(directories.map((directory) => directory.path), [
        '${root.path}${Platform.pathSeparator}Movies${Platform.pathSeparator}VidKit',
        '${root.path}${Platform.pathSeparator}Music${Platform.pathSeparator}VidKit',
      ]);
    });

    test('keeps a chosen custom directory as the final destination', () async {
      final root = await Directory.systemTemp.createTemp(
        'download-file-store-custom-final-',
      );
      addTearDown(() => root.delete(recursive: true));
      var publishWasCalled = false;
      final store = DownloadFileStore(
        isAndroid: true,
        loadCustomDirectory: () async => root.path,
        loadExternalDirectory: () async => root,
        loadDocumentsDirectory: () async => root,
        loadPublicDirectory: (_) async => root,
        publishPublicFile: (File file, _) async {
          publishWasCalled = true;
          return file;
        },
      );
      final file = File('${root.path}${Platform.pathSeparator}clip.mp4');

      final finalized = await store.finalizeDownload(file);

      expect(finalized.path, file.path);
      expect(publishWasCalled, isFalse);
      expect((await store.directories()).single.path, root.path);
    });

    test(
      'custom Android publication reserves identity and never replaces a competitor',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'download-file-store-custom-publication-',
        );
        addTearDown(() => root.delete(recursive: true));
        final source = File('${root.path}${Platform.pathSeparator}clip.mp4')
          ..writeAsStringSync('source');
        final store = DownloadFileStore(
          isAndroid: true,
          loadCustomDirectory: () async => root.path,
          loadExternalDirectory: () async => root,
          loadDocumentsDirectory: () async => root,
          loadPublicDirectory: (_) async => root,
          publishPublicFile: (File file, _) async => file,
        );

        final prepared = await store.preparePublication(
          source,
          isAudioOnly: false,
        );
        expect(prepared.id, startsWith('custom:'));
        expect(
          (await store.inspectPublication(prepared)).state,
          DownloadPublicationState.prepared,
        );
        File(prepared.path).writeAsStringSync('competitor');

        await expectLater(
          store.commitPublication(source, prepared),
          throwsA(isA<DownloadPublicationCollision>()),
        );
        expect(await File(prepared.path).readAsString(), 'competitor');
        expect(source.existsSync(), isTrue);
        await store.abandonPublication(prepared);
        expect(
          (await store.inspectPublication(prepared)).state,
          DownloadPublicationState.missing,
        );
      },
    );

    test(
      'custom publication journal failure keeps source and published identity recoverable',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'download-file-store-journal-failure-',
        );
        addTearDown(() => root.delete(recursive: true));
        final source = File('${root.path}${Platform.pathSeparator}clip.mp4')
          ..writeAsStringSync('source');
        final store = DownloadFileStore(
          isAndroid: true,
          loadCustomDirectory: () async => root.path,
          loadExternalDirectory: () async => root,
          loadDocumentsDirectory: () async => root,
          loadPublicDirectory: (_) async => root,
          publishPublicFile: (File file, _) async => file,
          publicationStateWriter: (reservation, state) async {
            if (state == 'published') {
              throw const FileSystemException('journal full');
            }
            await reservation.writeAsString(state, flush: true);
          },
        );

        final prepared = await store.preparePublication(
          source,
          isAudioOnly: false,
        );

        await expectLater(
          store.commitPublication(source, prepared),
          throwsA(isA<FileSystemException>()),
        );
        expect(source.existsSync(), isTrue);
        expect(await File(prepared.path).readAsString(), 'source');
        final probe = await store.inspectPublication(prepared);
        expect(probe.state, DownloadPublicationState.published);
      },
    );

    test('adds the source media extension when the title has none', () {
      expect(
        DownloadFileStore.fileNameFor(
          title: 'A sample: video?',
          sourceUrl: 'https://cdn.example/media/clip.webm?token=abc',
        ),
        'A sample_ video_.webm',
      );
    });

    test('falls back to mp4 for a video URL without a media extension', () {
      expect(
        DownloadFileStore.fileNameFor(
          title: 'Untitled download',
          sourceUrl: 'https://cdn.example/play?id=42',
        ),
        'Untitled download.mp4',
      );
    });

    test('uses an intermediate suffix for audio conversion input', () {
      expect(
        DownloadFileStore.fileNameFor(
          title: 'Podcast',
          sourceUrl: 'https://cdn.example/audio.mp3',
          isAudioOnly: true,
        ),
        'Podcast.source',
      );
    });

    test('preserves a recognized direct-audio extension', () {
      expect(
        DownloadFileStore.fileNameFor(
          title: 'Podcast.mp3',
          sourceUrl: 'https://cdn.example/audio.mp3',
          mediaType: DownloadMediaType.audio,
        ),
        'Podcast.mp3',
      );
    });

    test(
      'uses the recorded completed path instead of reconstructing it',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'download-file-store-recorded-',
        );
        addTearDown(() => root.delete(recursive: true));
        final recordedPath =
            '${root.path}${Platform.pathSeparator}converted-audio.mp3';
        final store = DownloadFileStore(
          isAndroid: false,
          loadCustomDirectory: () async => null,
          loadExternalDirectory: () async => null,
          loadDocumentsDirectory: () async => root,
          loadPublicDirectory: (_) async => root,
          publishPublicFile: (_, _) async => throw StateError('not expected'),
        );

        final file = await store.fileFor(
          recordedPath: recordedPath,
          title: 'Original title',
          sourceUrl: 'https://example.com/video.mp4',
        );

        expect(file.path, recordedPath);
      },
    );

    test('typed image publication selects Pictures and jpg fallback', () async {
      final root = await Directory.systemTemp.createTemp(
        'download-file-store-image-',
      );
      addTearDown(() => root.delete(recursive: true));
      final pictures = Directory(
        '${root.path}${Platform.pathSeparator}Pictures',
      );
      final source = File('${root.path}${Platform.pathSeparator}image.bin')
        ..writeAsStringSync('image');
      final store = DownloadFileStore(
        isAndroid: true,
        loadCustomDirectory: () async => null,
        loadExternalDirectory: () async => root,
        loadDocumentsDirectory: () async => root,
        loadPublicDirectory: (DownloadMediaType type) async {
          if (type == DownloadMediaType.image) return pictures;
          return Directory('${root.path}${Platform.pathSeparator}${type.name}');
        },
        publishPublicFile: (File file, DownloadMediaType type) async => file,
      );

      expect(
        (await store.directory(mediaType: DownloadMediaType.image)).path,
        pictures.path,
      );
      expect(
        DownloadFileStore.fileNameFor(
          title: 'image',
          sourceUrl: 'https://example.com/resource',
          mediaType: DownloadMediaType.image,
        ),
        'image.jpg',
      );
      expect(
        (await store.finalizeDownload(
          source,
          mediaType: DownloadMediaType.image,
        )).path,
        source.path,
      );
    });
  });
}
