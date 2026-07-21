import 'package:sqflite/sqflite.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';

/// DAO for storing download tasks in SQLite.
/// Schema v2 adds: native_task_id, file_path, error_message for resume support.
class DownloadDao {
  static const _dbName = 'downloads.db';
  static const _table = 'downloads';
  Database? _db;

  Future<Database> get _database async {
    _db ??= await openDatabase(
      _dbName,
      version: 2, // bumped for migration
      onCreate: (db, version) => _createV2(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Add new columns introduced in v2
          await db.execute('ALTER TABLE $_table ADD COLUMN native_task_id TEXT');
          await db.execute('ALTER TABLE $_table ADD COLUMN file_path TEXT');
          await db.execute('ALTER TABLE $_table ADD COLUMN error_message TEXT');
        }
      },
    );
    return _db!;
  }

  static Future<void> _createV2(Database db) async {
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

  Future<void> insert(DownloadTask task) async {
    final db = await _database;
    await db.insert(
      _table,
      {
        'id': task.id,
        'url': task.url,
        'title': task.title,
        'progress': task.progress.value,
        'status': task.status.value.name,
        'native_task_id': task.nativeTaskId,
        'file_path': task.filePath,
        'error_message': task.errorMessage,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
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
    final values = <String, Object?>{
      'progress': progress,
      'status': status,
    };
    if (nativeTaskId != null) values['native_task_id'] = nativeTaskId;
    if (filePath != null) values['file_path'] = filePath;
    if (errorMessage != null) values['error_message'] = errorMessage;
    await db.update(_table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<DownloadTask>> getAll() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'created_at DESC');
    return rows.map((r) {
      final statusString = r['status'] as String? ?? 'queued';
      final status = DownloadStatus.values.firstWhere(
        (e) => e.name == statusString,
        orElse: () => DownloadStatus.failed,
      );
      return DownloadTask(
        id: r['id']! as String,
        url: r['url']! as String,
        title: r['title']! as String,
        progress: (r['progress']! as num).toDouble(),
        status: status,
        nativeTaskId: r['native_task_id'] as String?,
        filePath: r['file_path'] as String?,
        errorMessage: r['error_message'] as String?,
      );
    }).toList();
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
    final r = rows.first;
    final statusString = r['status'] as String? ?? 'queued';
    final status = DownloadStatus.values.firstWhere(
      (e) => e.name == statusString,
      orElse: () => DownloadStatus.failed,
    );
    return DownloadTask(
      id: r['id']! as String,
      url: r['url']! as String,
      title: r['title']! as String,
      progress: (r['progress']! as num).toDouble(),
      status: status,
      nativeTaskId: r['native_task_id'] as String?,
      filePath: r['file_path'] as String?,
      errorMessage: r['error_message'] as String?,
    );
  }
}
