import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// History & Bookmarks Sync Service
///
/// Manages local storage with optional cloud sync capability
class BookmarkLoadException implements Exception {
  const BookmarkLoadException();

  @override
  String toString() => 'Bookmarks could not be loaded.';
}

abstract interface class BookmarksStore {
  Future<String?> read({bool reload = false});

  Future<bool> write(String encodedBookmarks);
}

class SharedPreferencesBookmarksStore implements BookmarksStore {
  static const key = 'bookmarks_v2';

  @override
  Future<String?> read({bool reload = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (reload) await prefs.reload();
    return prefs.getString(key);
  }

  @override
  Future<bool> write(String encodedBookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.setString(key, encodedBookmarks);
  }
}

class BookmarkAddResult {
  const BookmarkAddResult.added(this.item)
      : status = BookmarkAddStatus.added,
        existing = null;

  const BookmarkAddResult.duplicate(this.item, this.existing)
      : status = BookmarkAddStatus.duplicate;

  final BookmarkAddStatus status;
  final BookmarkItem item;
  final BookmarkItem? existing;
}

enum BookmarkAddStatus { added, duplicate }

enum BookmarkUpdateResult { updated, missing }

enum BookmarkDeleteResult { deleted, alreadyAbsent }

class HistoryBookmarksService {
  HistoryBookmarksService({BookmarksStore? bookmarksStore})
      : _bookmarksStore = bookmarksStore ?? SharedPreferencesBookmarksStore();

  HistoryBookmarksService._() : _bookmarksStore = SharedPreferencesBookmarksStore();

  static HistoryBookmarksService? _instance;
  static HistoryBookmarksService get instance {
    _instance ??= HistoryBookmarksService._();
    return _instance!;
  }

  final BookmarksStore _bookmarksStore;
  Future<void> _bookmarksTail = Future<void>.value();

  // One read/modify/verify transaction at a time, including provider reads.
  Future<T> _withBookmarks<T>(Future<T> Function() action) {
    final result = _bookmarksTail.then((_) => action());
    _bookmarksTail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  // ==========================================
  // STORAGE KEYS
  // ==========================================

  static const String _historyKey = 'download_history_v2';
  static const String _bookmarksKey = 'bookmarks_v2';
  static const String _deviceIdKey = 'device_id';

  // ==========================================
  // INITIALIZATION
  // ==========================================

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    // Ensure keys exist
    if (!prefs.containsKey(_historyKey)) {
      await prefs.setString(_historyKey, '[]');
    }
    if (!prefs.containsKey(_bookmarksKey)) {
      await prefs.setString(_bookmarksKey, '[]');
    }
    if (!prefs.containsKey(_deviceIdKey)) {
      final deviceId = _generateDeviceId();
      await prefs.setString(_deviceIdKey, deviceId);
    }

    debugPrint('✅ History & Bookmarks service initialized');
  }

  String _generateDeviceId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp * 1000 + (timestamp % 1000)).toString();
    return 'device_$random';
  }

  String get deviceId {
    // In real implementation, get from SharedPreferences
    return 'local_device';
  }

  // ==========================================
  // HISTORY
  // ==========================================

  /// Add item to download history
  Future<void> addToHistory(HistoryItem item) async {
    final history = await getHistory();

    // Remove duplicate if exists (by URL)
    history.removeWhere((h) => h.url == item.url);

    // Add to front
    history.insert(0, item);

    // Limit to max items
    if (history.length > 1000) {
      history.removeRange(1000, history.length);
    }

    await _saveHistory(history);
  }

  /// Get download history
  Future<List<HistoryItem>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_historyKey) ?? '[]';

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList
          .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      debugPrint('Error parsing history: $e');
      return [];
    }
  }

  /// Clear history
  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, '[]');
  }

  /// Remove specific history item
  Future<void> removeFromHistory(String itemId) async {
    final history = await getHistory();
    history.removeWhere((h) => h.id == itemId);
    await _saveHistory(history);
  }

  Future<void> _saveHistory(List<HistoryItem> history) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(history.map((e) => e.toJson()).toList());
    await prefs.setString(_historyKey, jsonString);
  }

  // ==========================================
  // BOOKMARKS
  // ==========================================

  /// Add bookmark
  Future<BookmarkAddResult> addBookmark(BookmarkItem item) => _withBookmarks(() async {
    final bookmarks = List<BookmarkItem>.of(await _readBookmarks(reload: true));

    // If it's not a folder, check if URL is already bookmarked
    if (!item.isFolder && item.url.isNotEmpty) {
      final existing = bookmarks.where((b) => b.url == item.url && !b.isFolder).firstOrNull;
      if (existing != null) {
        return BookmarkAddResult.duplicate(item, existing);
      }
    }

    bookmarks.insert(0, item);
    await _saveBookmarks(bookmarks);
    return BookmarkAddResult.added(item);
  });

  /// Update existing bookmark
  Future<BookmarkUpdateResult> updateBookmark(BookmarkItem updatedItem) => _withBookmarks(() async {
    final bookmarks = List<BookmarkItem>.of(await _readBookmarks(reload: true));
    final index = bookmarks.indexWhere((b) => b.id == updatedItem.id);
    if (index < 0) return BookmarkUpdateResult.missing;
    bookmarks[index] = updatedItem;
    await _saveBookmarks(bookmarks);
    return BookmarkUpdateResult.updated;
  });

  /// Get bookmarks
  Future<List<BookmarkItem>> getBookmarks({bool reload = true}) =>
      _withBookmarks(() => _readBookmarks(reload: reload));

  Future<List<BookmarkItem>> _readBookmarks({bool reload = false}) async {
    try {
      final jsonString = await _bookmarksStore.read(reload: reload);
      if (jsonString == null) return const [];
      final decoded = jsonDecode(jsonString);
      if (decoded is! List) throw const BookmarkLoadException();
      return List.unmodifiable(decoded.map(_decodeBookmark).toList());
    } on BookmarkLoadException {
      rethrow;
    } catch (_) {
      throw const BookmarkLoadException();
    }
  }

  BookmarkItem _decodeBookmark(Object? value) {
    if (value is! Map) throw const BookmarkLoadException();
    final id = value['id'];
    final title = value['title'];
    final url = value['url'];
    final isFolder = value['isFolder'];
    final createdAt = value['createdAt'];
    final parent = value.containsKey('parentId') ? value['parentId'] : value['folder'];
    final thumbnail = value['thumbnail'];
    final iconUrl = value['iconUrl'];
    final metadata = value['metadata'];
    if (id is! String || id.isEmpty ||
        title is! String || title.isEmpty ||
        url is! String ||
        isFolder is! bool ||
        createdAt is! String || createdAt.isEmpty ||
        (parent != null && parent is! String) ||
        (thumbnail != null && thumbnail is! String) ||
        (iconUrl != null && iconUrl is! String) ||
        !value.containsKey('metadata') ||
        metadata is! Map) {
      throw const BookmarkLoadException();
    }
    final parsedDate = DateTime.tryParse(createdAt);
    if (parsedDate == null) throw const BookmarkLoadException();
    final parsedMetadata = Map<String, dynamic>.from(metadata);
    return BookmarkItem(
      id: id,
      title: title,
      url: url,
      thumbnail: thumbnail as String?,
      parentId: parent as String?,
      isFolder: isFolder,
      iconUrl: iconUrl as String?,
      createdAt: parsedDate,
      metadata: parsedMetadata,
    );
  }

  /// Remove bookmark (and its children if it's a folder)
  Future<BookmarkDeleteResult> removeBookmark(String itemId) => _withBookmarks(() async {
    final bookmarks = List<BookmarkItem>.of(await _readBookmarks(reload: true));

    // Find item
    final itemToRemove = bookmarks.where((b) => b.id == itemId).firstOrNull;

    final toRemoveIds = <String>[itemId];
    // If it's a folder, recursively remove all children
    if (itemToRemove == null || itemToRemove.isFolder) {
      bool addedNew = true;
      while (addedNew) {
        addedNew = false;
        for (var b in bookmarks) {
          if (b.parentId != null &&
              toRemoveIds.contains(b.parentId) &&
              !toRemoveIds.contains(b.id)) {
            toRemoveIds.add(b.id);
            addedNew = true;
          }
        }
      }
      if (itemToRemove == null && toRemoveIds.length == 1) {
        return BookmarkDeleteResult.alreadyAbsent;
      }
      bookmarks.removeWhere((b) => toRemoveIds.contains(b.id));
    } else {
      bookmarks.removeWhere((b) => b.id == itemId);
    }

    try {
      await _saveBookmarks(bookmarks);
    } catch (error) {
      try {
        final durable = await _readBookmarks(reload: true);
        if (durable.every((item) => !toRemoveIds.contains(item.id))) {
          return BookmarkDeleteResult.deleted;
        }
      } catch (_) {
        // Preserve the original persistence failure when verification is also
        // unavailable.
      }
      rethrow;
    }

    final verified = await _readBookmarks(reload: true);
    if (verified.any((item) => toRemoveIds.contains(item.id))) {
      throw StateError('Bookmark deletion could not be verified');
    }
    return BookmarkDeleteResult.deleted;
  });

  /// Check if URL is bookmarked
  Future<bool> isBookmarked(String url) async {
    final bookmarks = List<BookmarkItem>.of(await getBookmarks());
    return bookmarks.any((b) => b.url == url && !b.isFolder);
  }

  Future<void> _saveBookmarks(List<BookmarkItem> bookmarks) async {
    final jsonString = jsonEncode(bookmarks.map((e) => e.toJson()).toList());
    final saved = await _bookmarksStore.write(jsonString);
    if (!saved) {
      throw StateError('Failed to persist bookmarks');
    }
  }

  // ==========================================
  // CLOUD SYNC (OPTIONAL)
  // ==========================================

  // ==========================================
  // EXPORT/IMPORT
  // ==========================================

  /// Export all data as JSON
  Future<String> exportData() async {
    final history = await getHistory();
    final bookmarks = await getBookmarks();

    final export = {
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'deviceId': deviceId,
      'history': history.map((e) => e.toJson()).toList(),
      'bookmarks': bookmarks.map((e) => e.toJson()).toList(),
    };

    return jsonEncode(export);
  }

  /// Import data from JSON
  Future<ImportResult> importData(String jsonString) async {
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;

      if (data['history'] != null) {
        final history = (data['history'] as List)
            .map(
              (e) => HistoryItem.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
        await _saveHistory(history);
      }

      if (data['bookmarks'] != null) {
        final bookmarks = (data['bookmarks'] as List)
            .map(
              (e) => BookmarkItem.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
        await _saveBookmarks(bookmarks);
      }

      return const ImportResult(success: true);
    } catch (e) {
      return ImportResult(success: false, error: e.toString());
    }
  }
}

// ==========================================
// DATA MODELS
// ==========================================

class HistoryItem {
  // 'browser', 'clipboard', 'share', 'batch'

  const HistoryItem({
    required this.id,
    required this.url,
    required this.title,
    required this.filePath,
    required this.fileSize,
    required this.quality,
    required this.downloadedAt,
    required this.duration,
    this.thumbnail,
    this.source = 'browser',
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id'] as String? ?? '',
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? '',
      thumbnail: json['thumbnail'] as String?,
      filePath: json['filePath'] as String? ?? '',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      quality: json['quality'] as String? ?? '',
      downloadedAt: DateTime.parse(json['downloadedAt'] as String),
      duration: Duration(seconds: (json['duration'] as num?)?.toInt() ?? 0),
      source: json['source'] as String? ?? 'browser',
    );
  }
  final String id;
  final String url;
  final String title;
  final String? thumbnail;
  final String filePath;
  final int fileSize;
  final String quality;
  final DateTime downloadedAt;
  final Duration duration;
  final String source;

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'title': title,
    'thumbnail': thumbnail,
    'filePath': filePath,
    'fileSize': fileSize,
    'quality': quality,
    'downloadedAt': downloadedAt.toIso8601String(),
    'duration': duration.inSeconds,
    'source': source,
  };

  String get formattedFileSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String get formattedDuration {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  HistoryItem copyWith({
    String? id,
    String? url,
    String? title,
    String? thumbnail,
    String? filePath,
    int? fileSize,
    String? quality,
    DateTime? downloadedAt,
    Duration? duration,
    String? source,
  }) {
    return HistoryItem(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      thumbnail: thumbnail ?? this.thumbnail,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      quality: quality ?? this.quality,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      duration: duration ?? this.duration,
      source: source ?? this.source,
    );
  }
}

class BookmarkItem {
  const BookmarkItem({
    required this.id,
    required this.title,
    this.url = '',
    required this.createdAt,
    this.thumbnail,
    this.parentId,
    this.isFolder = false,
    this.iconUrl,
    this.metadata = const {},
  });

  factory BookmarkItem.fromJson(Map<String, dynamic> json) {
    return BookmarkItem(
      id: json['id'] as String? ?? '',
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? '',
      thumbnail: json['thumbnail'] as String?,
      parentId:
          (json['parentId'] ?? json['folder']) as String?, // Fallback to 'folder' for backward compatibility
      isFolder: json['isFolder'] as bool? ?? false,
      iconUrl: json['iconUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      metadata: Map<String, dynamic>.from((json['metadata'] as Map?) ?? const <String, dynamic>{}),
    );
  }
  final String id;
  final String url;
  final String title;
  final String? thumbnail;
  final String? parentId;
  final bool isFolder;
  final String? iconUrl;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'title': title,
    'thumbnail': thumbnail,
    'parentId': parentId,
    'isFolder': isFolder,
    'iconUrl': iconUrl,
    'createdAt': createdAt.toIso8601String(),
    'metadata': metadata,
  };

  BookmarkItem copyWith({
    String? id,
    String? url,
    String? title,
    String? thumbnail,
    String? parentId,
    bool? isFolder,
    String? iconUrl,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return BookmarkItem(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      thumbnail: thumbnail ?? this.thumbnail,
      parentId: parentId ?? this.parentId,
      isFolder: isFolder ?? this.isFolder,
      iconUrl: iconUrl ?? this.iconUrl,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }
}

class ImportResult {
  const ImportResult({required this.success, this.error});
  final bool success;
  final String? error;
}

// ==========================================
// PROVIDERS
// ==========================================

final historyBookmarksProvider = Provider<HistoryBookmarksService>((ref) {
  return HistoryBookmarksService.instance;
});

final syncHistoryProvider = FutureProvider<List<HistoryItem>>((ref) async {
  return ref.watch(historyBookmarksProvider).getHistory();
});

final syncBookmarksProvider = FutureProvider<List<BookmarkItem>>((ref) async {
  return ref.watch(historyBookmarksProvider).getBookmarks();
});
