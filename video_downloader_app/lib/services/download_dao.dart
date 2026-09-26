import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

class DownloadTaskRecordCodec {
  const DownloadTaskRecordCodec._();

  static Map<String, Object?> toRecord(
    DownloadTask task, {
    required int createdAt,
  }) {
    return {
      'id': task.id,
      'url': task.url,
      'title': task.title,
      'progress': task.progress.value,
      'status': task.status.value.name,
      'native_task_id': task.nativeTaskId,
      'file_path': task.filePath,
      'error_message': task.errorMessage,
      'http_headers': task.httpHeaders == null
          ? null
          : jsonEncode(task.httpHeaders),
      'is_audio_only': task.isAudioOnly ? 1 : 0,
      'media_type': task.mediaType.name,
      'audio_bitrate': task.audioBitrate,
      'one_video_pro_access': task.hasOneVideoProAccess ? 1 : 0,
      'recovery_phase': task.recoveryPhase.name,
      'pending_output_path': task.pendingOutputPath,
      'publication_id': task.publicationId,
      'publication_path': task.publicationPath,
      'created_at': createdAt,
    };
  }

  static DownloadTask fromRecord(Map<String, Object?> record) {
    final statusString = record['status'] as String? ?? 'queued';
    final status = DownloadStatus.values.firstWhere(
      (value) => value.name == statusString,
      orElse: () => DownloadStatus.failed,
    );
    final recoveryString = record['recovery_phase'] as String? ?? 'none';
    final recoveryPhase = DownloadRecoveryPhase.values.firstWhere(
      (value) => value.name == recoveryString,
      orElse: () => DownloadRecoveryPhase.none,
    );
    final mediaType = _decodeMediaType(record);
    return DownloadTask(
      id: record['id']! as String,
      url: record['url']! as String,
      title: record['title']! as String,
      progress: (record['progress']! as num).toDouble(),
      status: status,
      nativeTaskId: record['native_task_id'] as String?,
      filePath: record['file_path'] as String?,
      errorMessage: record['error_message'] as String?,
      httpHeaders: _decodeHeaders(record['http_headers'] as String?),
      mediaType: mediaType,
      audioBitrate: record['audio_bitrate'] as String? ?? '128k',
      hasOneVideoProAccess: (record['one_video_pro_access'] as int? ?? 0) == 1,
      recoveryPhase: recoveryPhase,
      pendingOutputPath: record['pending_output_path'] as String?,
      publicationId: record['publication_id'] as String?,
      publicationPath: record['publication_path'] as String?,
    );
  }

  static DownloadMediaType _decodeMediaType(Map<String, Object?> record) {
    final encoded = record['media_type'];
    if (encoded is String) {
      for (final value in DownloadMediaType.values) {
        if (value.name == encoded) return value;
      }
      // Unknown values are never guessed as audio/image. Video is the
      // conservative legacy-compatible recovery type.
      return DownloadMediaType.video;
    }
    return (record['is_audio_only'] as int? ?? 0) == 1
        ? DownloadMediaType.audio
        : DownloadMediaType.video;
  }

  static Map<String, String>? _decodeHeaders(String? encoded) {
    if (encoded == null || encoded.isEmpty) return null;
    final decoded = jsonDecode(encoded) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, value.toString()));
  }
}

/// DAO for storing download tasks in SQLite.
/// Schema v6 persists task-scoped access, explicit recovery state and media
/// type while retaining the legacy audio bit for old readers.
class DownloadDao {
  static const _dbName = 'downloads.db';
  static const _table = 'downloads';
  DownloadDao({DatabaseFactory? databaseFactoryOverride, String? databasePath})
    : _databaseFactoryOverride = databaseFactoryOverride,
      _databasePath = databasePath ?? _dbName;

  final DatabaseFactory? _databaseFactoryOverride;
  final String _databasePath;
  Database? _db;

  Future<Database> get _database async {
    final factory = _databaseFactoryOverride ?? databaseFactory;
    _db ??= await factory.openDatabase(
      _databasePath,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, version) => _createV6(db),
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            // Add new columns introduced in v2
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN native_task_id TEXT',
            );
            await db.execute('ALTER TABLE $_table ADD COLUMN file_path TEXT');
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN error_message TEXT',
            );
          }
          if (oldVersion < 3) {
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN '
              'one_video_pro_access INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (oldVersion < 4) {
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN http_headers TEXT',
            );
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN '
              'is_audio_only INTEGER NOT NULL DEFAULT 0',
            );
            await db.execute(
              "ALTER TABLE $_table ADD COLUMN "
              "audio_bitrate TEXT NOT NULL DEFAULT '128k'",
            );
          }
          if (oldVersion < 5) {
            await db.execute(
              "ALTER TABLE $_table ADD COLUMN recovery_phase TEXT NOT NULL DEFAULT 'none'",
            );
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN pending_output_path TEXT',
            );
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN publication_id TEXT',
            );
            await db.execute(
              'ALTER TABLE $_table ADD COLUMN publication_path TEXT',
            );
          }
          if (oldVersion < 6) {
            await db.execute(
              "ALTER TABLE $_table ADD COLUMN media_type TEXT NOT NULL DEFAULT 'video'",
            );
            await db.execute(
              "UPDATE $_table SET media_type = 'audio' WHERE is_audio_only = 1",
            );
          }
        },
      ),
    );
    return _db!;
  }

  static Future<void> _createV6(Database db) async {
    await db.execute('''
      CREATE TABLE $_table (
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
        media_type TEXT NOT NULL DEFAULT 'video',
        audio_bitrate TEXT NOT NULL DEFAULT '128k',
        one_video_pro_access INTEGER NOT NULL DEFAULT 0,
        recovery_phase TEXT NOT NULL DEFAULT 'none',
        pending_output_path TEXT,
        publication_id TEXT,
        publication_path TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_downloads_created_at ON $_table (created_at)',
    );
    await db.execute(
      'CREATE INDEX idx_downloads_native_id ON $_table (native_task_id)',
    );
  }

  Future<void> persistTaskLifecycle(
    DownloadTask task, {
    DownloadStatus? statusOverride,
  }) async {
    final db = await _database;
    final updated = await db.update(
      _table,
      {
        'progress': task.progress.value,
        'status': (statusOverride ?? task.status.value).name,
        'native_task_id': task.nativeTaskId,
        'file_path': task.filePath,
        'error_message': task.errorMessage,
        'recovery_phase': task.recoveryPhase.name,
        'pending_output_path': task.pendingOutputPath,
        'publication_id': task.publicationId,
        'publication_path': task.publicationPath,
        'is_audio_only': task.isAudioOnly ? 1 : 0,
        'media_type': task.mediaType.name,
      },
      where: 'id = ?',
      whereArgs: [task.id],
    );
    if (updated != 1) {
      throw StateError('Download task ${task.id} was not persisted');
    }
  }

  Future<void> insert(DownloadTask task) async {
    final db = await _database;
    await db.insert(
      _table,
      DownloadTaskRecordCodec.toRecord(
        task,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> update(
    String id,
    double progress,
    String status, {
    String? nativeTaskId,
    String? filePath,
    String? errorMessage,
  }) async {
    final db = await _database;
    final values = <String, Object?>{'progress': progress, 'status': status};
    if (nativeTaskId != null) values['native_task_id'] = nativeTaskId;
    if (filePath != null) values['file_path'] = filePath;
    if (errorMessage != null) values['error_message'] = errorMessage;
    await db.update(_table, values, where: 'id = ?', whereArgs: [id]);
  }

  /// Updates every task that points at a file whose canonical path changed.
  /// A zero-row update is valid: not every library file originates from a
  /// download task.
  Future<int> updateFilePath(String oldPath, String newPath) async {
    final db = await _database;
    return db.update(
      _table,
      {'file_path': newPath, 'error_message': null},
      where: 'file_path = ?',
      whereArgs: [oldPath],
    );
  }

  /// Marks task references absent without deleting their history.
  Future<int> markFileAbsent(String path) async {
    final db = await _database;
    return db.update(
      _table,
      {
        'file_path': null,
        'error_message': 'File is no longer available in the library',
      },
      where: 'file_path = ?',
      whereArgs: [path],
    );
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<DownloadTask>> getAll() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'created_at DESC');
    return rows.map(DownloadTaskRecordCodec.fromRecord).toList();
  }

  /// Find task by its flutter_downloader native task ID.
  Future<DownloadTask?> getByNativeTaskId(String nativeTaskId) async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'native_task_id = ?',
      whereArgs: [nativeTaskId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DownloadTaskRecordCodec.fromRecord(rows.first);
  }
}
