import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:video_downloader_app/services/file_mutation_journal.dart';
import '../helpers/file_mutation_journal_fake.dart';

class _Dao extends DownloadDao {
  bool fail = false;
  final paths = <String, String?>{};
  @override
  Future<int> updateFilePath(String oldPath, String newPath) async {
    if (fail) throw StateError('write rejected');
    paths[oldPath] = newPath;
    return 1;
  }

  @override
  Future<int> markFileAbsent(String path) async {
    if (fail) throw StateError('write rejected');
    paths[path] = null;
    return 1;
  }
}

class _Journal implements FileMutationJournal {
  final records = <String, FileMutationRecord>{};
  @override
  Future<List<FileMutationRecord>> readAll() async => records.values.toList();
  @override
  Future<void> put(FileMutationRecord record) async =>
      records[record.oldPath] = record;
  @override
  Future<void> remove(String oldPath) async => records.remove(oldPath);
}

void main() {
  setUpAll(sqfliteFfiInit);
  test(
    'corrupt deletion record cannot redirect references to an arbitrary path',
    () {
      expect(
        () => FileMutationRecord.fromRow({
          'old_path': 'original',
          'kind': 'delete',
          'requested_path': null,
          'committed': 1,
          'new_path': 'unrelated',
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'retry repairs metadata without renaming an already consumed source',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'file-mutation-retry-',
      );
      addTearDown(() => root.delete(recursive: true));
      final source = File('${root.path}/old.mp4')
        ..writeAsStringSync('original bytes');
      final dao = _Dao()..fail = true;
      final journal = _Journal();
      var renames = 0;
      final coordinator = DefaultFileMutationCoordinator(
        dao: dao,
        journal: journal,
        updatePlaylists: (_, _) async {},
        renameOperation: (source, target) async {
          renames++;
          await source.rename(target.path);
        },
      );
      await expectLater(
        coordinator.rename(source, 'new.mp4'),
        throwsStateError,
      );
      dao.fail = false;
      final restarted = DefaultFileMutationCoordinator(
        dao: dao,
        journal: journal,
        updatePlaylists: (_, _) async {},
        renameOperation: (source, target) async {
          renames++;
          await source.rename(target.path);
        },
      );
      final repaired = await restarted.rename(source, 'new.mp4');
      expect(renames, 1);
      expect(File(repaired.newPath!).readAsStringSync(), 'original bytes');
      expect(dao.paths[source.path], repaired.newPath);
    },
  );

  for (final kind in FileMutationKind.values) {
    test(
      'SQLite restart repairs ${kind.name} after playlist failure without repeating FS',
      () async {
        final root = await Directory.systemTemp.createTemp('mutation-durable-');
        final path = '${root.path}/journal.db';
        final firstJournal = SqliteFileMutationJournal(
          factory: databaseFactoryFfi,
          path: path,
        );
        final secondJournal = SqliteFileMutationJournal(
          factory: databaseFactoryFfi,
          path: path,
        );
        addTearDown(() async {
          await firstJournal.close();
          await secondJournal.close();
          await root.delete(recursive: true);
        });
        final source = File('${root.path}/source.mp4')
          ..writeAsStringSync('keep bytes');
        final destination = File(
          '${root.path}${Platform.pathSeparator}destination.mp4',
        );
        final dao = _Dao();
        var fsCalls = 0;
        var failPlaylist = true;
        final playlist = <String>[source.path];
        DefaultFileMutationCoordinator make(FileMutationJournal journal) =>
            DefaultFileMutationCoordinator(
              dao: dao,
              journal: journal,
              updatePlaylists: (old, next) async {
                if (failPlaylist) throw StateError('playlist write failed');
                final i = playlist.indexOf(old);
                if (i < 0) return;
                if (next == null) {
                  playlist.removeAt(i);
                } else {
                  playlist[i] = next;
                }
              },
              renameOperation: (old, next) async {
                fsCalls++;
                await old.rename(next.path);
              },
              deleteOperation: (old) async {
                fsCalls++;
                await old.delete();
              },
              moveToVaultOperation: (old) async {
                fsCalls++;
                return old.rename(destination.path);
              },
              restoreFromVaultOperation: (old) async {
                fsCalls++;
                return old.rename(destination.path);
              },
            );
        final first = make(firstJournal);
        Future<FileMutationResult> perform(DefaultFileMutationCoordinator c) =>
            switch (kind) {
              FileMutationKind.rename => c.rename(source, 'destination.mp4'),
              FileMutationKind.delete => c.delete(source),
              FileMutationKind.moveToVault => c.moveToVault(source),
              FileMutationKind.restoreFromVault => c.restoreFromVault(source),
            };
        await expectLater(perform(first), throwsStateError);
        expect(source.existsSync(), isFalse);
        expect((await firstJournal.readAll()).single.committed, isTrue);
        await firstJournal.close();
        failPlaylist = false;
        final second = make(secondJournal);
        expect(await second.recoverPending(), 0);
        expect(fsCalls, 1);
        expect(await secondJournal.readAll(), isEmpty);
        final absent =
            kind == FileMutationKind.delete ||
            kind == FileMutationKind.moveToVault;
        expect(playlist, absent ? isEmpty : [destination.path]);
        if (kind != FileMutationKind.delete) {
          expect(destination.readAsStringSync(), 'keep bytes');
        }
      },
    );
  }

  test('journal rejection leaves source untouched', () async {
    final root = await Directory.systemTemp.createTemp('mutation-reject-');
    addTearDown(() => root.delete(recursive: true));
    final source = File('${root.path}/a')..writeAsStringSync('safe');
    final journal = MemoryFileMutationJournal()..failPut = true;
    var calls = 0;
    final c = DefaultFileMutationCoordinator(
      dao: _Dao(),
      journal: journal,
      updatePlaylists: (_, _) async {},
      deleteOperation: (_) async {
        calls++;
      },
    );
    await expectLater(c.delete(source), throwsStateError);
    expect(calls, 0);
    expect(source.readAsStringSync(), 'safe');
  });

  test(
    'journal clear failure retries metadata only and duplicate submit is rejected',
    () async {
      final journal = MemoryFileMutationJournal()..failRemove = true;
      final started = Completer<void>();
      final finish = Completer<void>();
      var calls = 0;
      final c = DefaultFileMutationCoordinator(
        dao: _Dao(),
        journal: journal,
        updatePlaylists: (_, _) async {},
        deleteOperation: (_) async {
          calls++;
          started.complete();
          await finish.future;
        },
      );
      final first = c.delete(File('not-used'));
      final failure = expectLater(first, throwsStateError);
      await started.future;
      await expectLater(c.delete(File('not-used')), throwsStateError);
      finish.complete();
      await failure;
      journal.failRemove = false;
      expect(await c.recoverPending(), 0);
      expect(calls, 1);
    },
  );

  test(
    'uncertain missing source never authorizes a guessed destination or blocks unrelated files',
    () async {
      final root = await Directory.systemTemp.createTemp('mutation-uncertain-');
      addTearDown(() => root.delete(recursive: true));
      final old = File('${root.path}/missing');
      final guessed = File('${root.path}/competitor')
        ..writeAsStringSync('other owner');
      final unrelated = File('${root.path}/unrelated')
        ..writeAsStringSync('other');
      final journal = MemoryFileMutationJournal();
      await journal.put(
        FileMutationRecord(
          oldPath: old.path,
          kind: FileMutationKind.rename,
          requestedPath: guessed.path,
        ),
      );
      final dao = _Dao();
      final c = DefaultFileMutationCoordinator(
        dao: dao,
        journal: journal,
        updatePlaylists: (_, _) async {},
      );
      expect(await c.recoverPending(), 1);
      expect(dao.paths, isEmpty);
      await expectLater(c.rename(old, 'competitor'), throwsStateError);
      await c.delete(unrelated);
      expect(c.pendingRecovery.value, 1);
      expect(guessed.readAsStringSync(), 'other owner');
    },
  );

  test(
    'failed commit acknowledgement is retryable in-session but uncertain after restart',
    () async {
      final root = await Directory.systemTemp.createTemp('mutation-ack-');
      addTearDown(() => root.delete(recursive: true));
      final source = File('${root.path}/original')..writeAsStringSync('safe');
      final journal = MemoryFileMutationJournal();
      final dao = _Dao();
      var calls = 0;
      final c = DefaultFileMutationCoordinator(
        dao: dao,
        journal: journal,
        updatePlaylists: (_, _) async {},
        renameOperation: (s, t) async {
          calls++;
          await s.rename(t.path);
          journal.failPut = true;
        },
      );
      await expectLater(c.rename(source, 'renamed'), throwsStateError);
      journal.failPut = false;
      final restarted = DefaultFileMutationCoordinator(
        dao: dao,
        journal: journal,
        updatePlaylists: (_, _) async {},
      );
      expect(await restarted.recoverPending(), 1);
      expect(dao.paths, isEmpty);
      expect(await c.recoverPending(), 0);
      expect(calls, 1);
      expect(journal.records, isEmpty);
    },
  );
}
