import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/download_file_store.dart';

void main() {
  test('existingFileFor validates a recorded path at the action boundary', () async {
    final root = await Directory.systemTemp.createTemp('pbux-017-');
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}${Platform.pathSeparator}clip.mp4')
      ..writeAsStringSync('bytes');
    final store = DownloadFileStore(
      isAndroid: false,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => null,
      loadDocumentsDirectory: () async => root,
      loadPublicDirectory: (_) async => root,
      publishPublicFile: (File source, _) async => source,
    );

    expect(
      (await store.existingFileFor(
        recordedPath: file.path,
        title: 'Clip',
        sourceUrl: 'https://example.com/clip.mp4',
      ))?.path,
      file.path,
    );
    file.deleteSync();
    expect(
      await store.existingFileFor(
        recordedPath: file.path,
        title: 'Clip',
        sourceUrl: 'https://example.com/clip.mp4',
      ),
      isNull,
    );
  });

  test('existingFileFor uses the canonical fallback when path is absent', () async {
    final root = await Directory.systemTemp.createTemp('pbux-017-fallback-');
    addTearDown(() => root.delete(recursive: true));
    final expected = File('${root.path}${Platform.pathSeparator}Clip.mp4')
      ..writeAsStringSync('bytes');
    final store = DownloadFileStore(
      isAndroid: false,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => null,
      loadDocumentsDirectory: () async => root,
      loadPublicDirectory: (_) async => root,
      publishPublicFile: (File source, _) async => source,
    );

    expect(
      (await store.existingFileFor(
        recordedPath: null,
        title: 'Clip',
        sourceUrl: 'https://example.com/ignored',
      ))?.path,
      expected.path,
    );
  });
}
