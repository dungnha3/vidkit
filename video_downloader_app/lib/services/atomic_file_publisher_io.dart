import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';

const _atCurrentWorkingDirectory = -100;
const _renameNoReplace = 1;
const _appleRenameExclusive = 4;

typedef _MoveFileExNative =
    ffi.Int32 Function(
      ffi.Pointer<Utf16> existingPath,
      ffi.Pointer<Utf16> newPath,
      ffi.Uint32 flags,
    );
typedef _MoveFileExDart =
    int Function(
      ffi.Pointer<Utf16> existingPath,
      ffi.Pointer<Utf16> newPath,
      int flags,
    );

typedef _RenameAt2Native =
    ffi.Int32 Function(
      ffi.Int32 oldDirectory,
      ffi.Pointer<Utf8> oldPath,
      ffi.Int32 newDirectory,
      ffi.Pointer<Utf8> newPath,
      ffi.Uint32 flags,
    );
typedef _RenameAt2Dart =
    int Function(
      int oldDirectory,
      ffi.Pointer<Utf8> oldPath,
      int newDirectory,
      ffi.Pointer<Utf8> newPath,
      int flags,
    );

typedef _RenameExclusiveNative =
    ffi.Int32 Function(
      ffi.Pointer<Utf8> oldPath,
      ffi.Pointer<Utf8> newPath,
      ffi.Uint32 flags,
    );
typedef _RenameExclusiveDart =
    int Function(
      ffi.Pointer<Utf8> oldPath,
      ffi.Pointer<Utf8> newPath,
      int flags,
    );

typedef _PosixLinkNative =
    ffi.Int32 Function(
      ffi.Pointer<Utf8> existingPath,
      ffi.Pointer<Utf8> newPath,
    );
typedef _PosixLinkDart =
    int Function(ffi.Pointer<Utf8> existingPath, ffi.Pointer<Utf8> newPath);

final _MoveFileExDart? _moveFileEx = Platform.isWindows
    ? ffi.DynamicLibrary.open(
        'kernel32.dll',
      ).lookupFunction<_MoveFileExNative, _MoveFileExDart>('MoveFileExW')
    : null;

final _RenameAt2Dart? _renameAt2 = _loadRenameAt2();
final _RenameExclusiveDart? _renameExclusive = _loadRenameExclusive();
final _PosixLinkDart? _posixLink = Platform.isWindows
    ? null
    : ffi.DynamicLibrary.process()
          .lookupFunction<_PosixLinkNative, _PosixLinkDart>('link');

_RenameAt2Dart? _loadRenameAt2() {
  if (!Platform.isLinux && !Platform.isAndroid) return null;
  try {
    return ffi.DynamicLibrary.process()
        .lookupFunction<_RenameAt2Native, _RenameAt2Dart>('renameat2');
  } on ArgumentError {
    return null;
  }
}

_RenameExclusiveDart? _loadRenameExclusive() {
  if (!Platform.isMacOS && !Platform.isIOS) return null;
  try {
    return ffi.DynamicLibrary.process()
        .lookupFunction<_RenameExclusiveNative, _RenameExclusiveDart>(
          'renamex_np',
        );
  } on ArgumentError {
    return null;
  }
}

bool publishFileNoReplace(File source, File destination) {
  if (!source.existsSync()) {
    throw FileSystemException('Source file does not exist', source.path);
  }

  if (Platform.isWindows) {
    final moved = _moveWindows(source.path, destination.path);
    if (moved) return true;
    return _collisionOrThrow(destination);
  }

  if (_renameAt2 != null) {
    final moved = _renameLinux(source.path, destination.path);
    if (moved) return true;
    if (destination.existsSync()) return false;
  } else if (_renameExclusive != null) {
    final moved = _renameApple(source.path, destination.path);
    if (moved) return true;
    if (destination.existsSync()) return false;
  }

  // Safe fallback for POSIX runtimes without an exclusive rename entry point:
  // link publishes the complete inode only when the destination is absent.
  // Removing the source link afterwards completes the move.
  final linked = _linkPosix(source.path, destination.path);
  if (!linked) return _collisionOrThrow(destination);
  source.deleteSync();
  return true;
}

bool _collisionOrThrow(File destination) {
  if (destination.existsSync()) return false;
  throw FileSystemException(
    'Atomic no-replace publication failed',
    destination.path,
  );
}

bool _moveWindows(String sourcePath, String destinationPath) {
  final source = sourcePath.toNativeUtf16();
  final destination = destinationPath.toNativeUtf16();
  try {
    // Zero flags deliberately excludes MOVEFILE_REPLACE_EXISTING.
    return _moveFileEx!(source, destination, 0) != 0;
  } finally {
    malloc.free(source);
    malloc.free(destination);
  }
}

bool _renameLinux(String sourcePath, String destinationPath) {
  final source = sourcePath.toNativeUtf8();
  final destination = destinationPath.toNativeUtf8();
  try {
    return _renameAt2!(
          _atCurrentWorkingDirectory,
          source,
          _atCurrentWorkingDirectory,
          destination,
          _renameNoReplace,
        ) ==
        0;
  } finally {
    malloc.free(source);
    malloc.free(destination);
  }
}

bool _renameApple(String sourcePath, String destinationPath) {
  final source = sourcePath.toNativeUtf8();
  final destination = destinationPath.toNativeUtf8();
  try {
    return _renameExclusive!(source, destination, _appleRenameExclusive) == 0;
  } finally {
    malloc.free(source);
    malloc.free(destination);
  }
}

bool _linkPosix(String sourcePath, String destinationPath) {
  final source = sourcePath.toNativeUtf8();
  final destination = destinationPath.toNativeUtf8();
  try {
    return _posixLink!(source, destination) == 0;
  } finally {
    malloc.free(source);
    malloc.free(destination);
  }
}
