import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/atomic_file_publisher.dart';
import 'package:video_downloader_app/services/download_file_store.dart';

void main() {
  test('publication protocol prepares without copying and commits complete bytes', () async {
    final root = await Directory.systemTemp.createTemp('publication-protocol-');
    addTearDown(() => root.delete(recursive: true));
    final source = File('${root.path}${Platform.pathSeparator}source.mp4')
      ..writeAsStringSync('payload');
    final destination = File('${root.path}${Platform.pathSeparator}public.mp4');
    var committed = false;
    var abandoned = false;
    final store = DownloadFileStore(
      isAndroid: true,
      loadCustomDirectory: () async => null,
      loadExternalDirectory: () async => root,
      loadDocumentsDirectory: () async => root,
      loadPublicDirectory: (_) async => root,
      publishPublicFile: (File file, _) async => file,
      preparePublication: (File file, _) async =>
          PreparedDownloadPublication(id: 'pub-1', path: destination.path),
      commitPublication: (File file, PreparedDownloadPublication prepared) async {
        committed = true;
        await file.copy(prepared.path);
        await file.delete();
        return File(prepared.path);
      },
      inspectPublication: (prepared) async => DownloadPublicationProbe(
        destination.existsSync()
            ? DownloadPublicationState.published
            : DownloadPublicationState.prepared,
        path: prepared.path,
      ),
      abandonPublication: (_) async => abandoned = true,
    );

    final prepared = await store.preparePublication(source, isAudioOnly: false);
    expect(prepared.id, 'pub-1');
    expect(source.existsSync(), isTrue);
    expect(destination.existsSync(), isFalse);

    final published = await store.commitPublication(source, prepared);
    expect(committed, isTrue);
    expect(await published.readAsString(), 'payload');
    expect(source.existsSync(), isFalse);
    expect((await store.inspectPublication(prepared)).state,
        DownloadPublicationState.published);

    await store.abandonPublication(prepared);
    expect(abandoned, isTrue);
    expect(destination.existsSync(), isTrue,
        reason: 'abandon must not delete an already published destination');
  });

  test('no-replace publisher preserves a competing destination', () async {
    final root = await Directory.systemTemp.createTemp('publication-collision-');
    addTearDown(() => root.delete(recursive: true));
    final source = File('${root.path}${Platform.pathSeparator}source.mp4')
      ..writeAsStringSync('new');
    final destination = File('${root.path}${Platform.pathSeparator}public.mp4')
      ..writeAsStringSync('competitor');

    expect(publishFileNoReplace(source, destination), isFalse);
    expect(await destination.readAsString(), 'competitor');
    expect(await source.readAsString(), 'new');
  });
}
