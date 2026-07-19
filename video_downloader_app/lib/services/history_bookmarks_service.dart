import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';

/// History & Bookmarks Sync Service
/// 
/// Manages local storage with optional cloud sync capability
class HistoryBookmarksService {
  static HistoryBookmarksService? _instance;
  static HistoryBookmarksService get instance {
    _instance ??= HistoryBookmarksService._();
    return _instance!;
  }

  HistoryBookmarksService._();

  // ==========================================
  // STORAGE KEYS
  // ==========================================
  
  static const String _historyKey = 'download_history_v2';
  static const String _bookmarksKey = 'bookmarks_v2';
  static const String _syncEnabledKey = 'cloud_sync_enabled';
  static const String _lastSyncKey = 'last_sync_timestamp';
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
    final prefs = await SharedPreferences.getInstance();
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
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((e) => HistoryItem.fromJson(e)).toList();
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
  Future<void> addBookmark(BookmarkItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarks = await getBookmarks();
    
    // Check if already bookmarked
    if (bookmarks.any((b) => b.url == item.url)) {
      return; // Already bookmarked
    }
    
    bookmarks.insert(0, item);
    
    // Limit
    if (bookmarks.length > 500) {
      bookmarks.removeRange(500, bookmarks.length);
    }
    
    await _saveBookmarks(bookmarks);
  }

  /// Get bookmarks
  Future<List<BookmarkItem>> getBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_bookmarksKey) ?? '[]';
    
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((e) => BookmarkItem.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error parsing bookmarks: $e');
      return [];
    }
  }

  /// Remove bookmark
  Future<void> removeBookmark(String itemId) async {
    final bookmarks = await getBookmarks();
    bookmarks.removeWhere((b) => b.id == itemId);
    await _saveBookmarks(bookmarks);
  }

  /// Toggle bookmark
  Future<bool> toggleBookmark(BookmarkItem item) async {
    final bookmarks = await getBookmarks();
    final existingIndex = bookmarks.indexWhere((b) => b.url == item.url);
    
    if (existingIndex >= 0) {
      bookmarks.removeAt(existingIndex);
      await _saveBookmarks(bookmarks);
      return false; // Removed
    } else {
      bookmarks.insert(0, item);
      await _saveBookmarks(bookmarks);
      return true; // Added
    }
  }

  /// Check if URL is bookmarked
  Future<bool> isBookmarked(String url) async {
    final bookmarks = await getBookmarks();
    return bookmarks.any((b) => b.url == url);
  }

  Future<void> _saveBookmarks(List<BookmarkItem> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(bookmarks.map((e) => e.toJson()).toList());
    await prefs.setString(_bookmarksKey, jsonString);
  }

  // ==========================================
  // CLOUD SYNC (OPTIONAL)
  // ==========================================

  /// Enable/disable cloud sync
  Future<void> setCloudSyncEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_syncEnabledKey, enabled);
  }

  /// Check if cloud sync is enabled
  Future<bool> isCloudSyncEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_syncEnabledKey) ?? false;
  }

  /// Sync with cloud (placeholder for future implementation)
  Future<SyncResult> syncWithCloud() async {
    // TODO: Implement actual cloud sync with Firebase/Backend
    // For now, just return success
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
    
    return SyncResult(
      success: true,
      itemsSynced: 0,
      lastSync: DateTime.now(),
      error: null,
    );
  }

  /// Get last sync timestamp
  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getString(_lastSyncKey);
    if (timestamp != null) {
      return DateTime.parse(timestamp);
    }
    return null;
  }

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
      final Map<String, dynamic> data = jsonDecode(jsonString);
      
      if (data['history'] != null) {
        final history = (data['history'] as List)
            .map((e) => HistoryItem.fromJson(e))
            .toList();
        await _saveHistory(history);
      }
      
      if (data['bookmarks'] != null) {
        final bookmarks = (data['bookmarks'] as List)
            .map((e) => BookmarkItem.fromJson(e))
            .toList();
        await _saveBookmarks(bookmarks);
      }
      
      return ImportResult(success: true, error: null);
    } catch (e) {
      return ImportResult(success: false, error: e.toString());
    }
  }
}

// ==========================================
// DATA MODELS
// ==========================================

class HistoryItem {
  final String id;
  final String url;
  final String title;
  final String? thumbnail;
  final String filePath;
  final int fileSize;
  final String quality;
  final DateTime downloadedAt;
  final Duration duration;
  final String source; // 'browser', 'clipboard', 'share', 'batch'

  const HistoryItem({
    required this.id,
    required this.url,
    required this.title,
    this.thumbnail,
    required this.filePath,
    required this.fileSize,
    required this.quality,
    required this.downloadedAt,
    required this.duration,
    this.source = 'browser',
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id'] ?? '',
      url: json['url'] ?? '',
      title: json['title'] ?? '',
      thumbnail: json['thumbnail'],
      filePath: json['filePath'] ?? '',
      fileSize: json['fileSize'] ?? 0,
      quality: json['quality'] ?? '',
      downloadedAt: DateTime.parse(json['downloadedAt']),
      duration: Duration(seconds: json['duration'] ?? 0),
      source: json['source'] ?? 'browser',
    );
  }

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
    if (fileSize < 1024) return '\B';
    if (fileSize < 1024 * 1024) return '\KB';
    if (fileSize < 1024 * 1024 * 1024) return '\MB';
    return '\GB';
  }

  String get formattedDuration {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '\m \s';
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
  final String id;
  final String url;
  final String title;
  final String? thumbnail;
  final String? folder;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  const BookmarkItem({
    required this.id,
    required this.url,
    required this.title,
    this.thumbnail,
    this.folder,
    required this.createdAt,
    this.metadata = const {},
  });

  factory BookmarkItem.fromJson(Map<String, dynamic> json) {
    return BookmarkItem(
      id: json['id'] ?? '',
      url: json['url'] ?? '',
      title: json['title'] ?? '',
      thumbnail: json['thumbnail'],
      folder: json['folder'],
      createdAt: DateTime.parse(json['createdAt']),
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'title': title,
    'thumbnail': thumbnail,
    'folder': folder,
    'createdAt': createdAt.toIso8601String(),
    'metadata': metadata,
  };

  BookmarkItem copyWith({
    String? id,
    String? url,
    String? title,
    String? thumbnail,
    String? folder,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return BookmarkItem(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      thumbnail: thumbnail ?? this.thumbnail,
      folder: folder ?? this.folder,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }
}

// ==========================================
// SYNC RESULT MODELS
// ==========================================

class SyncResult {
  final bool success;
  final int itemsSynced;
  final DateTime lastSync;
  final String? error;

  const SyncResult({
    required this.success,
    required this.itemsSynced,
    required this.lastSync,
    this.error,
  });
}

class ImportResult {
  final bool success;
  final String? error;

  const ImportResult({required this.success, this.error});
}

// ==========================================
// PROVIDERS
// ==========================================

final historyBookmarksProvider = Provider<HistoryBookmarksService>((ref) {
  return HistoryBookmarksService.instance;
});

final historyProvider = FutureProvider<List<HistoryItem>>((ref) async {
  return await ref.watch(historyBookmarksProvider).getHistory();
});

final bookmarksProvider = FutureProvider<List<BookmarkItem>>((ref) async {
  return await ref.watch(historyBookmarksProvider).getBookmarks();
});
