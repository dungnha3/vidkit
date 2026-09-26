import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('codec round-trips every recovery phase and nullable fields', () {
    for (final phase in DownloadRecoveryPhase.values) {
      final task = DownloadTask(
        id: 'task-${phase.name}',
        url: 'https://example.com/video.mp4',
        title: 'Video',
        recoveryPhase: phase,
        pendingOutputPath: 'private/output.mp3',
        publicationId: 'publication-id',
        publicationPath: 'public/video.mp4',
      );
      final restored = DownloadTaskRecordCodec.fromRecord(
        DownloadTaskRecordCodec.toRecord(task, createdAt: 1),
      );
      expect(restored.recoveryPhase, phase);
      expect(restored.pendingOutputPath, task.pendingOutputPath);
      expect(restored.publicationId, task.publicationId);
      expect(restored.publicationPath, task.publicationPath);
    }
  });

  test('v4 database migrates with safe recovery defaults', () async {
    final root = await Directory.systemTemp.createTemp('download-dao-v5-');
    addTearDown(() => root.delete(recursive: true));
    final path = '${root.path}${Platform.pathSeparator}legacy.db';
    final factory = databaseFactoryFfi;
    final legacy = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE downloads (
              id TEXT PRIMARY KEY,
              url TEXT NOT NULL,
              title TEXT NOT NULL,
              progress REAL NOT NULL DEFAULT 0,
              status TEXT NOT NULL,
              native_task_id TEXT,
              file_path TEXT,
              error_message TEXT,
              http_headers TEXT,
              is_audio_only INTEGER NOT NULL DEFAULT 0,
              audio_bitrate TEXT NOT NULL DEFAULT '128k',
              one_video_pro_access INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL
            )
          ''');
          await db.insert('downloads', {
            'id': 'legacy-task',
            'url': 'https://example.com/video.mp4',
            'title': 'Legacy',
            'progress': 25,
            'status': 'paused',
            'created_at': 1,
          });
        },
      ),
    );
    await legacy.close();

    final dao = DownloadDao(
      databaseFactoryOverride: factory,
      databasePath: path,
    );
    final tasks = await dao.getAll();
    expect(tasks.single.status.value, DownloadStatus.paused);
    expect(tasks.single.recoveryPhase, DownloadRecoveryPhase.none);
    expect(tasks.single.pendingOutputPath, isNull);
    expect(tasks.single.publicationId, isNull);
    expect(tasks.single.publicationPath, isNull);

    final db = await factory.openDatabase(path);
    final columns = await db.rawQuery('PRAGMA table_info(downloads)');
    await db.close();
    final names = columns.map((row) => row['name']).toSet();
    expect(
      names,
      containsAll([
        'recovery_phase',
        'pending_output_path',
        'publication_id',
        'publication_path',
        'media_type',
      ]),
    );
  });

  test('legacy audio bit migrates and unknown media values fail safe', () {
    final legacy = DownloadTaskRecordCodec.fromRecord({
      'id': 'legacy-audio',
      'url': 'https://example.com/file.mp3',
      'title': 'Legacy',
      'progress': 0,
      'status': 'queued',
      'is_audio_only': 1,
    });
    expect(legacy.mediaType, DownloadMediaType.audio);

    final unknown = DownloadTaskRecordCodec.fromRecord({
      'id': 'unknown',
      'url': 'https://example.com/file.bin',
      'title': 'Unknown',
      'progress': 0,
      'status': 'queued',
      'is_audio_only': 1,
      'media_type': 'future_kind',
    });
    expect(unknown.mediaType, DownloadMediaType.video);
  });
}
