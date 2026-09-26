import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import '../helpers/file_mutation_journal_fake.dart';

class _Dao extends DownloadDao {
  final events = <String>[];
  bool failUpdate = false;
  bool failAbsent = false;

  @override
  Future<int> updateFilePath(String oldPath, String newPath) async {
    events.add('dao:update:$oldPath->$newPath');
    if (failUpdate) throw StateError('task persistence failed');
    return 1;
  }

  @override
  Future<int> markFileAbsent(String path) async {
    events.add('dao:absent:$path');
    if (failAbsent) throw StateError('task persistence failed');
    return 1;
  }
}

void main() {
  late _Dao dao;
  late List<String> events;
  late DefaultFileMutationCoordinator coordinator;

  setUp(() {
    dao = _Dao();
    events = [];
    coordinator = DefaultFileMutationCoordinator(
      dao: dao,
      journal: MemoryFileMutationJournal(),
      updatePlaylists: (oldPath, newPath) async {
        events.add('playlist:$oldPath->$newPath');
      },
      renameOperation: (source, target) async {
        events.add('fs:rename');
      },
      deleteOperation: (source) async {
        events.add('fs:delete');
      },
      moveToVaultOperation: (source) async {
        events.add('fs:move');
        return File('/vault/${source.uri.pathSegments.last}.enc');
      },
      restoreFromVaultOperation: (source) async {
        events.add('fs:restore');
        return File('/library/restored.mp4');
      },
    );
  });

  test('rename propagates canonical path only after filesystem mutation', () async {
    final result = await coordinator.rename(File('/library/old.mp4'), 'new.mp4');

    expect(result.oldPath, '/library/old.mp4');
    expect(result.newPath, '/library${Platform.pathSeparator}new.mp4');
    expect(events, ['fs:rename', 'playlist:/library/old.mp4->/library${Platform.pathSeparator}new.mp4']);
    expect(dao.events, ['dao:update:/library/old.mp4->/library${Platform.pathSeparator}new.mp4']);
  });

  test('delete marks task absent and removes playlist reference', () async {
    final result = await coordinator.delete(File('/library/video.mp4'));

    expect(result.newPath, isNull);
    expect(dao.events, ['dao:absent:/library/video.mp4']);
    expect(events, ['fs:delete', 'playlist:/library/video.mp4->null']);
  });

  test('move to Vault propagates absence without exposing Vault path', () async {
    final result = await coordinator.moveToVault(File('/library/video.mp4'));

    expect(result.newPath, isNull);
    expect(dao.events, ['dao:absent:/library/video.mp4']);
    expect(events, ['fs:move', 'playlist:/library/video.mp4->null']);
  });

  test('restore propagates the restored public path', () async {
    final result = await coordinator.restoreFromVault(File('/vault/video.mp4.enc'));

    expect(result.oldPath, '/vault/video.mp4.enc');
    expect(result.newPath, '/library/restored.mp4');
    expect(dao.events, ['dao:update:/vault/video.mp4.enc->/library/restored.mp4']);
    expect(events, ['fs:restore', 'playlist:/vault/video.mp4.enc->/library/restored.mp4']);
  });

  test('filesystem collision prevents all dependent writes', () async {
    coordinator = DefaultFileMutationCoordinator(
      dao: dao,
      journal: MemoryFileMutationJournal(),
      updatePlaylists: (_, _) async => events.add('playlist'),
      renameOperation: (_, _) async => throw const FileSystemException('Destination exists'),
    );

    await expectLater(
      coordinator.rename(File('/library/old.mp4'), 'existing.mp4'),
      throwsA(isA<FileSystemException>()),
    );
    expect(dao.events, isEmpty);
    expect(events, isEmpty);
  });

  test('dependent persistence failure is surfaced and no success result is returned', () async {
    dao.failUpdate = true;

    await expectLater(
      coordinator.rename(File('/library/old.mp4'), 'new.mp4'),
      throwsA(isA<StateError>()),
    );
    expect(events, ['fs:rename']);
  });

  test('playlist persistence failure is surfaced after task persistence', () async {
    coordinator = DefaultFileMutationCoordinator(
      dao: dao,
      journal: MemoryFileMutationJournal(),
      updatePlaylists: (_, _) async => throw StateError('playlist failed'),
      deleteOperation: (_) async => events.add('fs:delete'),
    );

    await expectLater(
      coordinator.delete(File('/library/video.mp4')),
      throwsA(isA<StateError>()),
    );
    expect(dao.events, ['dao:absent:/library/video.mp4']);
    expect(events, ['fs:delete']);
  });

  test('invalid rename name is rejected before filesystem work', () async {
    await expectLater(
      coordinator.rename(File('/library/video.mp4'), '../other.mp4'),
      throwsA(isA<ArgumentError>()),
    );
    expect(events, isEmpty);
    expect(dao.events, isEmpty);
  });
}
