import 'package:video_downloader_app/services/file_mutation_journal.dart';

class MemoryFileMutationJournal implements FileMutationJournal {
  final records = <String, FileMutationRecord>{};
  bool failPut = false;
  bool failRemove = false;
  @override
  Future<List<FileMutationRecord>> readAll() async => records.values.toList();
  @override
  Future<void> put(FileMutationRecord record) async {
    if (failPut) throw StateError('Journal unavailable');
    records[record.oldPath] = record;
  }

  @override
  Future<void> remove(String oldPath) async {
    if (failRemove) throw StateError('Journal clear rejected');
    records.remove(oldPath);
  }
}
