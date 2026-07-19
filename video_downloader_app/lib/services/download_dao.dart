import 'package:sqflite/sqflite.dart';

import '../providers/app_providers.dart';

// FIXED: Comment translated to English
/// DAO for storing download history in SQLite.
class DownloadDao {
  static const _dbName = 'downloads.db';
  static const _table = 'downloads';

  Database? _db;

  Future<Database> get _database async {
    _db ??= await openDatabase(
      _dbName,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE  (
            id TEXT PRIMARY KEY,
            url TEXT NOT NULL,
            title TEXT NOT NULL,
            progress REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_downloads_created_at ON  (created_at)');
      },
    );
    return _db!;
  }

  Future<void> insert(DownloadTask task) async {
    final db = await _database;
    await db.insert(
      _table,
      {
        'id': task.id,
        'url': task.url,
        'title': task.title,
        'progress': task.progress,
        'status': task.status.name, // FIXED: Store enum name (string)
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> update(String id, double progress, String status) async {
    final db = await _database;
    await db.update(
      _table,
      {'progress': progress, 'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<DownloadTask>> getAll() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'created_at ASC');
    return rows
        .map((r) {
          // FIXED: Map string back to enum
          final statusString = r['status'] as String? ?? 'starting';
          final status = DownloadStatus.values.firstWhere(
            (e) => e.name == statusString,
            orElse: () => DownloadStatus.failed, // Fallback for unknown status
          );

          return DownloadTask(
            id: r['id'] as String,
            url: r['url'] as String,
            title: r['title'] as String,
            progress: (r['progress'] as num).toDouble(),
            status: status,
          );
        })
        .toList();
  }
}
