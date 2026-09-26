import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/services/android_media_store_service.dart';
import 'package:video_downloader_app/services/atomic_file_publisher.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

typedef CustomDirectoryLoader = Future<String?> Function();
typedef OptionalDirectoryLoader = Future<Directory?> Function();
typedef DirectoryLoader = Future<Directory> Function();
// Kept as Function aliases during the enum migration so old test adapters
// taking a bool continue to compile. Invocation helpers below prefer the new
// DownloadMediaType contract and fall back to the legacy bool contract.
typedef PublicDirectoryLoader = Function;
typedef PublicFilePublisher = Function;
typedef PublicationPreparer = Function;
typedef PublicationCommitter = Function;
typedef PublicationInspector =
    Future<DownloadPublicationProbe> Function(
      PreparedDownloadPublication prepared,
    );
typedef PublicationAbandoner =
    Future<void> Function(PreparedDownloadPublication prepared);
typedef PublicationStateWriter =
    Future<void> Function(File reservation, String state);

enum DownloadPublicationState { prepared, published, missing }

/// The destination selected during preparation was claimed before commit.
/// Callers may safely prepare a new candidate while keeping the private source.
class DownloadPublicationCollision implements Exception {
  const DownloadPublicationCollision(this.path);

  final String path;

  @override
  String toString() => 'Publication destination is already occupied: $path';
}

class PreparedDownloadPublication {
  const PreparedDownloadPublication({required this.id, required this.path});

  final String id;
  final String path;
}

class DownloadPublicationProbe {
  const DownloadPublicationProbe(this.state, {this.path});

  final DownloadPublicationState state;
  final String? path;
}

/// Owns the canonical location and filename used for downloaded media.
class DownloadFileStore {
  DownloadFileStore({
    required this.isAndroid,
    required CustomDirectoryLoader loadCustomDirectory,
    required OptionalDirectoryLoader loadExternalDirectory,
    required DirectoryLoader loadDocumentsDirectory,
    required PublicDirectoryLoader loadPublicDirectory,
    required PublicFilePublisher publishPublicFile,
    PublicationPreparer? preparePublication,
    PublicationCommitter? commitPublication,
    PublicationInspector? inspectPublication,
    PublicationAbandoner? abandonPublication,
    PublicationStateWriter? publicationStateWriter,
  }) : _loadCustomDirectory = loadCustomDirectory,
       _loadExternalDirectory = loadExternalDirectory,
       _loadDocumentsDirectory = loadDocumentsDirectory,
       _loadPublicDirectory = loadPublicDirectory,
       _publishPublicFile = publishPublicFile,
       _preparePublication = preparePublication,
       _commitPublication = commitPublication,
       _inspectPublication = inspectPublication,
       _abandonPublication = abandonPublication,
       _writePublicationState =
           publicationStateWriter ?? _defaultPublicationStateWriter;

  factory DownloadFileStore.platform() {
    return DownloadFileStore(
      isAndroid: Platform.isAndroid,
      loadCustomDirectory: SettingsService.getCustomDownloadDir,
      loadExternalDirectory: getExternalStorageDirectory,
      loadDocumentsDirectory: getApplicationDocumentsDirectory,
      loadPublicDirectory: AndroidMediaStoreService.publicDirectory,
      publishPublicFile: AndroidMediaStoreService.publish,
      preparePublication: AndroidMediaStoreService.preparePublication,
      commitPublication: AndroidMediaStoreService.commitPublication,
      inspectPublication: AndroidMediaStoreService.inspectPublication,
      abandonPublication: AndroidMediaStoreService.abandonPublication,
    );
  }

  final bool isAndroid;
  final CustomDirectoryLoader _loadCustomDirectory;
  final OptionalDirectoryLoader _loadExternalDirectory;
  final DirectoryLoader _loadDocumentsDirectory;
  final PublicDirectoryLoader _loadPublicDirectory;
  final PublicFilePublisher _publishPublicFile;
  final PublicationPreparer? _preparePublication;
  final PublicationCommitter? _commitPublication;
  final PublicationInspector? _inspectPublication;
  final PublicationAbandoner? _abandonPublication;
  final PublicationStateWriter _writePublicationState;

  static const _mediaExtensions = <String>{
    'mp4',
    'mkv',
    'avi',
    'mov',
    'flv',
    'wmv',
    'webm',
    'm4v',
    'mp3',
    'm4a',
    'wav',
    'aac',
    'flac',
    'ogg',
    'wma',
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'svg',
  };

  static const _audioExtensions = <String>{
    'mp3',
    'm4a',
    'wav',
    'aac',
    'flac',
    'ogg',
    'wma',
  };
  static int _customPublicationCounter = 0;

  static bool isAudio(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return false;
    final ext = filename.substring(dot + 1).toLowerCase();
    return _audioExtensions.contains(ext);
  }

  Future<String?> customDownloadDirectory() => _loadCustomDirectory();

  Future<Directory> directory({
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    final resolvedType = _resolveMediaType(mediaType, isAudioOnly);
    final customPath = (await _loadCustomDirectory())?.trim();
    if (customPath != null && customPath.isNotEmpty) {
      try {
        return await _ensureDirectory(Directory(customPath));
      } on FileSystemException {
        // The configured location may have been removed or permission revoked.
      }
    }

    if (isAndroid) {
      return _loadPublicDirectoryFor(resolvedType);
    }

    return _ensureDirectory(await _loadDocumentsDirectory());
  }

  Future<List<Directory>> directories() async {
    final customPath = (await _loadCustomDirectory())?.trim();
    if (customPath != null && customPath.isNotEmpty) {
      return [await _ensureDirectory(Directory(customPath))];
    }
    if (!isAndroid) return [await directory()];
    final publicDirectories = [
      await _loadPublicDirectoryFor(DownloadMediaType.video),
      await _loadPublicDirectoryFor(DownloadMediaType.audio),
      await _loadPublicDirectoryFor(DownloadMediaType.image),
    ];
    final unique = <String, Directory>{
      for (final directory in publicDirectories) directory.path: directory,
    };
    return unique.values.toList(growable: false);
  }

  Future<File> destinationFor({
    required String title,
    required String sourceUrl,
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    Directory downloadDirectory;
    if (isAndroid) {
      final externalDirectory = await _loadExternalDirectory();
      downloadDirectory = await _ensureDirectory(
        Directory(
          _join(
            externalDirectory?.path ?? (await _loadDocumentsDirectory()).path,
            '.pending',
          ),
        ),
      );
    } else {
      downloadDirectory = await _ensureDirectory(
        await _loadDocumentsDirectory(),
      );
    }
    return File(
      _join(
        downloadDirectory.path,
        fileNameFor(
          title: title,
          sourceUrl: sourceUrl,
          mediaType: mediaType,
          isAudioOnly: isAudioOnly,
        ),
      ),
    );
  }

  Future<File> finalizeDownload(
    File stagedFile, {
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    final resolvedType = _resolveMediaType(mediaType, isAudioOnly);
    final customPath = (await _loadCustomDirectory())?.trim();
    if (!isAndroid || (customPath != null && customPath.isNotEmpty)) {
      return stagedFile;
    }
    return _publishPublicFileFor(stagedFile, resolvedType);
  }

  Future<PreparedDownloadPublication> preparePublication(
    File source, {
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    final resolvedType = _resolveMediaType(mediaType, isAudioOnly);
    final customPath = (await _loadCustomDirectory())?.trim();
    if (isAndroid && customPath != null && customPath.isNotEmpty) {
      final directory = await _ensureDirectory(Directory(customPath));
      var candidate = File(_join(directory.path, source.uri.pathSegments.last));
      var suffix = 1;
      while (await candidate.exists()) {
        candidate = File(
          _join(
            directory.path,
            _suffixedName(source.uri.pathSegments.last, suffix++),
          ),
        );
      }
      final reservation = File(
        _join(
          directory.path,
          '.vidkit_publication_${DateTime.now().microsecondsSinceEpoch}_${_customPublicationCounter++}',
        ),
      );
      try {
        await _writePublicationState(reservation, 'prepared');
      } catch (_) {
        if (await reservation.exists()) await reservation.delete();
        rethrow;
      }
      return PreparedDownloadPublication(
        id: 'custom:${reservation.path}',
        path: candidate.path,
      );
    }
    if (_preparePublication != null) {
      return _preparePublicationFor(source, resolvedType);
    }
    return PreparedDownloadPublication(id: source.path, path: source.path);
  }

  Future<File> commitPublication(
    File source,
    PreparedDownloadPublication prepared, {
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    final resolvedType = _resolveMediaType(mediaType, isAudioOnly);
    final customPath = (await _loadCustomDirectory())?.trim();
    if (isAndroid && customPath != null && customPath.isNotEmpty) {
      final destination = File(prepared.path);
      final reservation = _customReservation(prepared);
      if (reservation == null || !await reservation.exists()) {
        throw StateError('Publication reservation is missing');
      }
      final state = await reservation.readAsString();
      if (state.trim() == 'published' &&
          await destination.exists() &&
          await destination.length() > 0) {
        if (source.path != destination.path && await source.exists()) {
          await source.delete();
        }
        return destination;
      }
      final staging = _customStaging(reservation);
      if (state.trim() == 'committing' &&
          !await staging.exists() &&
          await destination.exists() &&
          await destination.length() > 0) {
        if (source.path != destination.path && await source.exists()) {
          await source.delete();
        }
        return destination;
      }
      if (state.trim() != 'prepared' && state.trim() != 'committing') {
        throw StateError('Publication reservation is no longer pending');
      }
      if (state.trim() == 'prepared') {
        await _writePublicationState(reservation, 'committing');
      }
      final sourceLength = await source.length();
      await source.copy(staging.path);
      if (await staging.length() != sourceLength) {
        throw const FileSystemException('Publication staging is incomplete');
      }
      final published = publishFileNoReplace(staging, destination);
      if (!published) {
        throw DownloadPublicationCollision(destination.path);
      }
      await _writePublicationState(reservation, 'published');
      if (source.path != destination.path && await source.exists()) {
        try {
          await source.delete();
        } catch (_) {
          // The publication identity is durable; a later recovery pass can
          // remove this private source without re-copying the public file.
        }
      }
      return destination;
    }
    if (_commitPublication != null) {
      return _commitPublicationFor(source, prepared, resolvedType);
    }
    if (!isAndroid ||
        ((await _loadCustomDirectory())?.trim().isNotEmpty ?? false)) {
      return source;
    }
    return _publishPublicFileFor(source, resolvedType);
  }

  Future<DownloadPublicationProbe> inspectPublication(
    PreparedDownloadPublication prepared,
  ) async {
    final customPath = (await _loadCustomDirectory())?.trim();
    if (isAndroid && customPath != null && customPath.isNotEmpty) {
      final reservation = _customReservation(prepared);
      if (reservation == null || !await reservation.exists()) {
        return const DownloadPublicationProbe(DownloadPublicationState.missing);
      }
      final file = File(prepared.path);
      final state = (await reservation.readAsString()).trim();
      if (state == 'published' &&
          await file.exists() &&
          await file.length() > 0) {
        return DownloadPublicationProbe(
          DownloadPublicationState.published,
          path: file.path,
        );
      }
      final staging = _customStaging(reservation);
      if (state == 'committing' &&
          !await staging.exists() &&
          await file.exists() &&
          await file.length() > 0) {
        return DownloadPublicationProbe(
          DownloadPublicationState.published,
          path: file.path,
        );
      }
      if (state == 'prepared' ||
          (state == 'committing' && await staging.exists())) {
        return DownloadPublicationProbe(
          DownloadPublicationState.prepared,
          path: file.path,
        );
      }
      return const DownloadPublicationProbe(DownloadPublicationState.missing);
    }
    if (_inspectPublication != null) {
      return _inspectPublication(prepared);
    }
    final file = File(prepared.path);
    return DownloadPublicationProbe(
      await file.exists()
          ? DownloadPublicationState.published
          : DownloadPublicationState.missing,
      path: await file.exists() ? file.path : null,
    );
  }

  Future<void> abandonPublication(PreparedDownloadPublication prepared) async {
    final customPath = (await _loadCustomDirectory())?.trim();
    if (isAndroid && customPath != null && customPath.isNotEmpty) {
      final reservation = _customReservation(prepared);
      if (reservation == null || !await reservation.exists()) return;
      final state = (await reservation.readAsString()).trim();
      final staging = _customStaging(reservation);
      if (state == 'published') return;
      if (state == 'committing' &&
          !await staging.exists() &&
          await File(prepared.path).exists() &&
          await File(prepared.path).length() > 0) {
        return;
      }
      if (await staging.exists()) await staging.delete();
      if (state == 'prepared' || state == 'committing') {
        await reservation.delete();
      }
      return;
    }
    if (_abandonPublication != null) {
      await _abandonPublication(prepared);
    }
  }

  static File? _customReservation(PreparedDownloadPublication prepared) {
    if (!prepared.id.startsWith('custom:')) return null;
    final path = prepared.id.substring('custom:'.length);
    if (path.isEmpty) return null;
    return File(path);
  }

  static File _customStaging(File reservation) =>
      File('${reservation.path}.staging');

  static Future<void> _defaultPublicationStateWriter(
    File reservation,
    String state,
  ) => reservation.writeAsString(state, flush: true);

  Future<bool> requiresLegacyWritePermission() async {
    if (!isAndroid) return false;
    return AndroidMediaStoreService.requiresLegacyWritePermission();
  }

  Future<File> fileFor({
    required String? recordedPath,
    required String title,
    required String sourceUrl,
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    final normalizedPath = recordedPath?.trim();
    if (normalizedPath != null && normalizedPath.isNotEmpty) {
      return File(normalizedPath);
    }
    final resolvedType = _resolveMediaType(mediaType, isAudioOnly);
    final downloadDirectory = await directory(mediaType: resolvedType);
    return File(
      _join(
        downloadDirectory.path,
        fileNameFor(
          title: title,
          sourceUrl: sourceUrl,
          mediaType: resolvedType,
        ),
      ),
    );
  }

  Future<File?> existingFileFor({
    required String? recordedPath,
    required String title,
    required String sourceUrl,
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) async {
    final file = await fileFor(
      recordedPath: recordedPath,
      title: title,
      sourceUrl: sourceUrl,
      mediaType: mediaType,
      isAudioOnly: isAudioOnly,
    );
    return await file.exists() ? file : null;
  }

  static String fileNameFor({
    required String title,
    required String sourceUrl,
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  }) {
    final resolvedType = _resolveMediaType(mediaType, isAudioOnly);
    var safeTitle = title
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'[. ]+$'), '');
    if (safeTitle.isEmpty) safeTitle = 'download';

    final titleExtension = _mediaExtension(safeTitle);
    final titleBase = titleExtension == null
        ? safeTitle
        : safeTitle.substring(0, safeTitle.length - titleExtension.length - 1);

    if (resolvedType == DownloadMediaType.audio) {
      if (titleExtension != null &&
          _audioExtensions.contains(titleExtension)) {
        return safeTitle;
      }
      return '${titleBase.isEmpty ? 'download' : titleBase}.source';
    }

    if (titleExtension != null) return safeTitle;
    final sourceExtension =
        _sourceExtension(sourceUrl) ??
        (resolvedType == DownloadMediaType.image ? 'jpg' : 'mp4');
    return '$safeTitle.$sourceExtension';
  }

  static String? _sourceExtension(String sourceUrl) {
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null || uri.pathSegments.isEmpty) return null;
    return _mediaExtension(uri.pathSegments.last);
  }

  static String? _mediaExtension(String value) {
    final dot = value.lastIndexOf('.');
    if (dot < 0 || dot == value.length - 1) return null;
    final extension = value.substring(dot + 1).toLowerCase();
    return _mediaExtensions.contains(extension) ? extension : null;
  }

  static Future<Directory> _ensureDirectory(Directory directory) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  static DownloadMediaType _resolveMediaType(
    DownloadMediaType? mediaType,
    bool? isAudioOnly,
  ) =>
      mediaType ??
      ((isAudioOnly ?? false)
          ? DownloadMediaType.audio
          : DownloadMediaType.video);

  Future<Directory> _loadPublicDirectoryFor(DownloadMediaType mediaType) async {
    try {
      return await Function.apply(_loadPublicDirectory, [mediaType])
          as Directory;
    } on TypeError {
      return await Function.apply(_loadPublicDirectory, [
            mediaType == DownloadMediaType.audio,
          ])
          as Directory;
    } on NoSuchMethodError {
      return await Function.apply(_loadPublicDirectory, [
            mediaType == DownloadMediaType.audio,
          ])
          as Directory;
    }
  }

  Future<File> _publishPublicFileFor(
    File file,
    DownloadMediaType mediaType,
  ) async {
    try {
      return await Function.apply(_publishPublicFile, [file, mediaType])
          as File;
    } on TypeError {
      return await Function.apply(_publishPublicFile, [
            file,
            mediaType == DownloadMediaType.audio,
          ])
          as File;
    } on NoSuchMethodError {
      return await Function.apply(_publishPublicFile, [
            file,
            mediaType == DownloadMediaType.audio,
          ])
          as File;
    }
  }

  Future<PreparedDownloadPublication> _preparePublicationFor(
    File file,
    DownloadMediaType mediaType,
  ) async {
    try {
      return await Function.apply(_preparePublication!, [file, mediaType])
          as PreparedDownloadPublication;
    } on TypeError {
      return await Function.apply(_preparePublication!, [
            file,
            mediaType == DownloadMediaType.audio,
          ])
          as PreparedDownloadPublication;
    } on NoSuchMethodError {
      return await Function.apply(_preparePublication!, [
            file,
            mediaType == DownloadMediaType.audio,
          ])
          as PreparedDownloadPublication;
    }
  }

  Future<File> _commitPublicationFor(
    File file,
    PreparedDownloadPublication prepared,
    DownloadMediaType mediaType,
  ) async {
    try {
      return await Function.apply(_commitPublication!, [
            file,
            prepared,
            mediaType,
          ])
          as File;
    } on TypeError {
      return await Function.apply(_commitPublication!, [file, prepared])
          as File;
    } on NoSuchMethodError {
      return await Function.apply(_commitPublication!, [file, prepared])
          as File;
    }
  }

  static String _join(String parent, String child) {
    if (parent.endsWith(Platform.pathSeparator)) return '$parent$child';
    return '$parent${Platform.pathSeparator}$child';
  }

  static String _suffixedName(String name, int suffix) {
    final dot = name.lastIndexOf('.');
    return dot > 0
        ? '${name.substring(0, dot)} ($suffix)${name.substring(dot)}'
        : '$name ($suffix)';
  }
}

DownloadFileStore downloadFileStore = DownloadFileStore.platform();
