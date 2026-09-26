import 'package:sqflite/sqflite.dart';

enum FileMutationKind { rename, delete, moveToVault, restoreFromVault }

/// A prepared intent is not proof that its filesystem operation completed.
class FileMutationRecord {
  const FileMutationRecord({
    required this.oldPath,
    required this.kind,
    this.requestedPath,
    this.committed = false,
    this.newPath,
  });

  final String oldPath;
  final FileMutationKind kind;
  final String? requestedPath;
  final bool committed;
  final String? newPath;

  FileMutationRecord completed(String? path) => FileMutationRecord(
    oldPath: oldPath,
    kind: kind,
    requestedPath: requestedPath,
    committed: true,
    newPath: path,
  );

  Map<String, Object?> toRow() => {
    'old_path': oldPath,
    'kind': kind.name,
    'requested_path': requestedPath,
    'committed': committed ? 1 : 0,
    'new_path': newPath,
  };

  factory FileMutationRecord.fromRow(Map<String, Object?> row) {
    final committed = row['committed'];
    final oldPath = row['old_path'] as String;
    final kind = FileMutationKind.values.byName(row['kind'] as String);
    final newPath = row['new_path'] as String?;
    final requested = row['requested_path'] as String?;
    if (oldPath.isEmpty ||
        (committed != 0 && committed != 1) ||
        (committed == 0 && newPath != null) ||
        ((kind == FileMutationKind.delete ||
                kind == FileMutationKind.moveToVault) &&
            newPath != null) ||
        (kind == FileMutationKind.rename &&
            (requested == null ||
                requested.isEmpty ||
                (committed == 1 && newPath != requested))) ||
        (committed == 1 &&
            (kind == FileMutationKind.rename ||
                kind == FileMutationKind.restoreFromVault) &&
            (newPath == null || newPath.isEmpty))) {
      throw const FormatException('Invalid file recovery record');
    }
    return FileMutationRecord(
      oldPath: oldPath,
      kind: kind,
      requestedPath: requested,
      committed: committed == 1,
      newPath: newPath,
    );
  }
}

abstract interface class FileMutationJournal {
  Future<List<FileMutationRecord>> readAll();
  Future<void> put(FileMutationRecord record);
  Future<void> remove(String oldPath);
}

/// Separate private database: does not change the download schema/migrations.
class SqliteFileMutationJournal implements FileMutationJournal {
  SqliteFileMutationJournal({
    DatabaseFactory? factory,
    this.path = 'file_mutations.db',
  }) : _factory = factory;
  final DatabaseFactory? _factory;
  final String path;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= _open();
  Future<Database> _open() async {
    try {
      return await (_factory ?? databaseFactory).openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute('''CREATE TABLE mutations (
          old_path TEXT PRIMARY KEY NOT NULL,
          kind TEXT NOT NULL,
          requested_path TEXT,
          committed INTEGER NOT NULL CHECK (committed IN (0, 1)),
          new_path TEXT
        )'''),
        ),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  @override
  Future<List<FileMutationRecord>> readAll() async =>
      (await (await _database).query(
        'mutations',
        orderBy: 'rowid',
      )).map(FileMutationRecord.fromRow).toList();
  @override
  Future<void> put(FileMutationRecord record) async {
    await (await _database).insert(
      'mutations',
      record.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> remove(String oldPath) async {
    await (await _database).delete(
      'mutations',
      where: 'old_path = ?',
      whereArgs: [oldPath],
    );
  }

  Future<void> close() async {
    final opening = _opening;
    if (opening != null) await (await opening).close();
    _opening = null;
  }
}
