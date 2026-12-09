import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/thumbnail_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/services/file_mutation_journal.dart';

/// The durable result of a library-file mutation.
///
/// [newPath] is null when the original file is no longer present in the
/// public library (for example after delete or move-to-Vault).
class FileMutationResult {
  const FileMutationResult({required this.oldPath, this.newPath});

  final String oldPath;
  final String? newPath;
}

abstract interface class FileMutationCoordinator {
  ValueListenable<int> get pendingRecovery;
  Future<int> recoverPending();
  Future<FileMutationResult> rename(File source, String newName);

  Future<FileMutationResult> delete(File source);

  Future<FileMutationResult> moveToVault(File source);

  Future<FileMutationResult> restoreFromVault(File source);
}

typedef FileRenameOperation = Future<void> Function(File source, File target);
typedef FileDeleteOperation = Future<void> Function(File source);
typedef FileVaultOperation = Future<File> Function(File source);
typedef PlaylistPathMutation =
    Future<void> Function(String oldPath, String? newPath);
typedef DownloadPathMutation =
    FutureOr<void> Function(String oldPath, String? newPath);
typedef FileThumbnailCleanup = Future<void> Function(String path);

/// Coordinates a filesystem mutation with every persisted path reference.
///
/// Filesystem work is completed first, then task and playlist records are
/// updated before the caller is allowed to publish success. If a dependent
/// durable write fails, the operation throws so the UI can retain a retryable
/// failure state instead of claiming that the mutation fully succeeded.
class DefaultFileMutationCoordinator implements FileMutationCoordinator {
  DefaultFileMutationCoordinator({
    required this._dao,
    required this._updatePlaylists,
    FileMutationJournal? journal,
    this._updateDownloads,
    FileRenameOperation? renameOperation,
    FileDeleteOperation? deleteOperation,
    FileVaultOperation? moveToVaultOperation,
    FileVaultOperation? restoreFromVaultOperation,
    this._cleanupThumbnail,
  }) : _journal = journal ?? SqliteFileMutationJournal(),
       _renameOperation = renameOperation ?? _renameNoClobber,
       _deleteOperation = deleteOperation ?? _delete,
       _moveToVaultOperation =
           moveToVaultOperation ??
           ((source) => VaultService.moveToVault(source)),
       _restoreFromVaultOperation =
           restoreFromVaultOperation ??
           ((source) => VaultService.restoreToLibrary(source));

  final DownloadDao _dao;
  final PlaylistPathMutation _updatePlaylists;
  final DownloadPathMutation? _updateDownloads;
  final FileRenameOperation _renameOperation;
  final FileDeleteOperation _deleteOperation;
  final FileVaultOperation _moveToVaultOperation;
  final FileVaultOperation _restoreFromVaultOperation;
  final FileThumbnailCleanup? _cleanupThumbnail;
  final FileMutationJournal _journal;
  final Map<String, FileMutationRecord> _knownResults = {};
  final _pendingCount = ValueNotifier<int>(0);
  bool _busy = false;

  @override
  ValueListenable<int> get pendingRecovery => _pendingCount;

  Future<T> _exclusive<T>(Future<T> Function() action) async {
    if (_busy) throw StateError('File recovery or mutation is already running');
    _busy = true;
    try {
      return await action();
    } finally {
      _busy = false;
    }
  }

  Future<void> _finish(FileMutationRecord record) async {
    // Also retries an acknowledgement that failed after the filesystem commit.
    await _journal.put(record);
    await _propagate(
      FileMutationResult(oldPath: record.oldPath, newPath: record.newPath),
    );
    await _journal.remove(record.oldPath);
    _knownResults.remove(record.oldPath);
    if (_cleanupThumbnail != null && record.oldPath.isNotEmpty) {
      unawaited(_runThumbnailCleanup(record.oldPath));
    }
  }

  Future<void> _runThumbnailCleanup(String path) async {
    try {
      await _cleanupThumbnail?.call(path);
    } catch (_) {
      // Best-effort thumbnail cleanup must not fail committed mutations.
    }
  }

  Future<int> _recover() async {
    var remaining = 0;
    try {
      final records = await _journal.readAll();
      for (final stored in records) {
        final record = _knownResults[stored.oldPath] ?? stored;
        try {
          if (record.committed) {
            await _finish(record);
          } else if (await File(record.oldPath).exists()) {
            // No known completed outcome. Abandon only the intent, never files.
            await _journal.remove(record.oldPath);
          } else if (record.kind == FileMutationKind.delete) {
            await _finish(record.completed(null));
          } else {
            remaining++; // Missing source alone is not proof of the destination.
          }
        } catch (_) {
          remaining++;
        }
      }
    } catch (_) {
      remaining = 1; // An unreadable journal must not be mistaken for empty.
    }
    _pendingCount.value = remaining;
    return remaining;
  }

  @override
  Future<int> recoverPending() => _exclusive(_recover);

  Future<FileMutationResult> _run(
    FileMutationRecord intent,
    Future<String?> Function() mutate,
  ) => _exclusive(() async {
    final records = await _journal.readAll();
    final previous = records
        .where((r) => r.oldPath == intent.oldPath)
        .firstOrNull;
    final known = _knownResults[intent.oldPath] ?? previous;
    await _recover();
    final unresolved = await _journal.readAll();
    final affectedPaths = {
      intent.oldPath,
      if (intent.requestedPath != null) intent.requestedPath!,
    };
    if (unresolved.any(
      (r) =>
          affectedPaths.contains(r.oldPath) ||
          (r.newPath != null && affectedPaths.contains(r.newPath)) ||
          (r.requestedPath != null && affectedPaths.contains(r.requestedPath)),
    )) {
      throw StateError('File metadata recovery is still pending for this file');
    }
    if (known != null &&
        known.committed &&
        known.kind == intent.kind &&
        known.requestedPath == intent.requestedPath) {
      return FileMutationResult(oldPath: known.oldPath, newPath: known.newPath);
    }
    if (known != null &&
        known.kind == FileMutationKind.delete &&
        intent.kind == FileMutationKind.delete &&
        !await File(intent.oldPath).exists()) {
      return FileMutationResult(oldPath: intent.oldPath);
    }
    if (known?.committed == true) {
      throw StateError('Previous file change recovered; refresh the library');
    }
    await _journal.put(intent); // Fails before any filesystem mutation.
    _pendingCount.value = 1;
    try {
      final path = await mutate();
      final committed = intent.completed(path);
      _knownResults[intent.oldPath] = committed;
      await _finish(committed);
      _pendingCount.value = unresolved.length;
      return FileMutationResult(oldPath: intent.oldPath, newPath: path);
    } catch (_) {
      // Keep prepared/committed authority available for Retry and restart.
      rethrow;
    }
  });

  static Future<void> _renameNoClobber(File source, File target) async {
    VaultService.renameNoClobber(source, target);
  }

  static Future<void> _delete(File source) async {
    await source.delete();
  }

  @override
  Future<FileMutationResult> rename(File source, String newName) async {
    final trimmedName = newName.trim();
    if (trimmedName.isEmpty ||
        trimmedName == '.' ||
        trimmedName == '..' ||
        trimmedName.contains('/') ||
        trimmedName.contains('\\')) {
      throw ArgumentError('Invalid destination filename');
    }
    final target = File(
      '${source.parent.path}${Platform.pathSeparator}$trimmedName',
    );
    if (target.path == source.path) {
      return FileMutationResult(oldPath: source.path, newPath: source.path);
    }
    return _run(
      FileMutationRecord(
        oldPath: source.path,
        kind: FileMutationKind.rename,
        requestedPath: target.path,
      ),
      () async {
        await _renameOperation(source, target);
        return target.path;
      },
    );
  }

  @override
  Future<FileMutationResult> delete(File source) async {
    return _run(
      FileMutationRecord(oldPath: source.path, kind: FileMutationKind.delete),
      () async {
        await _deleteOperation(source);
        return null;
      },
    );
  }

  @override
  Future<FileMutationResult> moveToVault(File source) async {
    return _run(
      FileMutationRecord(
        oldPath: source.path,
        kind: FileMutationKind.moveToVault,
      ),
      () async {
        await _moveToVaultOperation(source);
        return null; // Never persist the protected destination as a public path.
      },
    );
  }

  @override
  Future<FileMutationResult> restoreFromVault(File source) async {
    return _run(
      FileMutationRecord(
        oldPath: source.path,
        kind: FileMutationKind.restoreFromVault,
      ),
      () async {
        return (await _restoreFromVaultOperation(source)).path;
      },
    );
  }

  Future<void> _propagate(FileMutationResult result) async {
    if (result.newPath == null) {
      await _dao.markFileAbsent(result.oldPath);
    } else {
      await _dao.updateFilePath(result.oldPath, result.newPath!);
    }
    await _updatePlaylists(result.oldPath, result.newPath);
    await _updateDownloads?.call(result.oldPath, result.newPath);
  }
}

final fileMutationCoordinatorProvider = Provider<FileMutationCoordinator>((
  ref,
) {
  return DefaultFileMutationCoordinator(
    dao: ref.read(downloadDaoProvider),
    updatePlaylists: (oldPath, newPath) {
      final playlists = ref.read(playlistsProvider.notifier);
      return newPath == null
          ? playlists.removeFilePath(oldPath)
          : playlists.replaceFilePath(oldPath, newPath);
    },
    updateDownloads: (oldPath, newPath) async {
      final downloads = ref.read(downloadsListProvider.notifier);
      await downloads.whenRestored;
      downloads.applyFileMutation(oldPath, newPath);
      ref.read(downloadLibraryRevisionProvider.notifier).markChanged();
    },
    cleanupThumbnail: ThumbnailService.deleteThumbnailFor,
  );
});
