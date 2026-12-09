import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

class AndroidMediaStoreService {
  AndroidMediaStoreService._();

  static const _channel = MethodChannel(
    'com.nltdstudio.vidkit/media_store',
  );

  static Future<Directory> publicDirectory(Object mediaType) async {
    final resolvedType = _resolveType(mediaType);
    final path = await _channel.invokeMethod<String>('getPublicDirectory', {
      'mediaType': resolvedType.name,
    });
    if (path == null || path.trim().isEmpty) {
      throw const FileSystemException('Public media directory is unavailable');
    }
    return Directory(path);
  }

  static Future<File> publish(
    File stagedFile,
    Object mediaType,
  ) async {
    final resolvedType = _resolveType(mediaType);
    final path = await _channel.invokeMethod<String>('publish', {
      'sourcePath': stagedFile.path,
      'mediaType': resolvedType.name,
    });
    if (path == null || path.trim().isEmpty) {
      throw const FileSystemException(
        'Downloaded media could not be published',
      );
    }
    return File(path);
  }

  static Future<PreparedDownloadPublication> preparePublication(
    File source,
    Object mediaType,
  ) async {
    final resolvedType = _resolveType(mediaType);
    final response = await _channel.invokeMethod<dynamic>(
      'preparePublication',
      {'sourcePath': source.path, 'mediaType': resolvedType.name},
    );
    if (response is! Map ||
        response['id'] is! String ||
        response['path'] is! String ||
        (response['id'] as String).trim().isEmpty ||
        (response['path'] as String).trim().isEmpty) {
      throw const FileSystemException(
        'Invalid publication preparation response',
      );
    }
    return PreparedDownloadPublication(
      id: response['id'] as String,
      path: response['path'] as String,
    );
  }

  static Future<File> commitPublication(
    File source,
    PreparedDownloadPublication prepared,
    DownloadMediaType mediaType,
  ) async {
    final path = await _channel.invokeMethod<String>('commitPublication', {
      'sourcePath': source.path,
      'publicationId': prepared.id,
      'publicationPath': prepared.path,
      'mediaType': mediaType.name,
    });
    if (path == null || path.trim().isEmpty) {
      throw const FileSystemException(
        'Downloaded media could not be published',
      );
    }
    return File(path);
  }

  static Future<DownloadPublicationProbe> inspectPublication(
    PreparedDownloadPublication prepared,
  ) async {
    final response = await _channel.invokeMethod<dynamic>(
      'inspectPublication',
      {'publicationId': prepared.id, 'publicationPath': prepared.path},
    );
    if (response is! Map || response['state'] is! String) {
      throw const FileSystemException(
        'Invalid publication inspection response',
      );
    }
    final state = switch (response['state'] as String) {
      'prepared' => DownloadPublicationState.prepared,
      'published' => DownloadPublicationState.published,
      'missing' => DownloadPublicationState.missing,
      _ => throw const FileSystemException('Unknown publication state'),
    };
    final path = response['path'] as String?;
    return DownloadPublicationProbe(state, path: path);
  }

  static Future<void> abandonPublication(
    PreparedDownloadPublication prepared,
  ) async {
    await _channel.invokeMethod<void>('abandonPublication', {
      'publicationId': prepared.id,
      'publicationPath': prepared.path,
    });
  }

  static Future<bool> requiresLegacyWritePermission() async {
    return await _channel.invokeMethod<bool>('requiresLegacyWritePermission') ??
        false;
  }

  static bool isPublicMediaPath(String path) {
    final normalized = path.replaceAll('\\', '/').toLowerCase();
    return normalized.contains('/movies/vidkit/') ||
        normalized.contains('/music/vidkit/') ||
        normalized.contains('/pictures/vidkit/');
  }

  /// Deletes a media file from Android public MediaStore/external storage.
  static Future<bool> deletePublicFile(String path) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('deletePublicMedia', {
          'path': path,
        }) ??
        false;
  }

  static DownloadMediaType _resolveType(Object value) {
    if (value is DownloadMediaType) return value;
    if (value is bool && value) return DownloadMediaType.audio;
    return DownloadMediaType.video;
  }
}
