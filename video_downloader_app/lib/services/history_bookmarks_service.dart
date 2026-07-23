import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// History & Bookmarks Sync Service
/// 
/// Manages local storage with optional cloud sync capability
class HistoryBookmarksService {

  HistoryBookmarksService._();
  static HistoryBookmarksService? _instance;
  static HistoryBookmarksService get instance {
    _instance ??= HistoryBookmarksService._();
    return _instance!;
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
      return jsonList.map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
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
    final bookmarks = await getBookmarks();
    
    // If it's not a folder, check if URL is already bookmarked
    if (!item.isFolder && item.url.isNotEmpty) {
      if (bookmarks.any((b) => b.url == item.url && !b.isFolder)) {
        return; // Already bookmarked
      }
    }
    
    bookmarks.insert(0, item);
    await _saveBookmarks(bookmarks);
  }

  /// Update existing bookmark
  Future<void> updateBookmark(BookmarkItem updatedItem) async {
    final bookmarks = await getBookmarks();
    final index = bookmarks.indexWhere((b) => b.id == updatedItem.id);
    if (index >= 0) {
      bookmarks[index] = updatedItem;
      await _saveBookmarks(bookmarks);
    }
  }

  /// Get bookmarks
  Future<List<BookmarkItem>> getBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_bookmarksKey) ?? '[]';
    
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList.map((e) => BookmarkItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (e) {
      debugPrint('Error parsing bookmarks: $e');
      return [];
    }
  }

  /// Remove bookmark (and its children if it's a folder)
  Future<void> removeBookmark(String itemId) async {
    final bookmarks = await getBookmarks();
    
    // Find item
    final itemToRemove = bookmarks.where((b) => b.id == itemId).firstOrNull;
    if (itemToRemove == null) return;
    
    // If it's a folder, recursively remove all children
    if (itemToRemove.isFolder) {
      final List<String> toRemoveIds = [itemId];
      bool addedNew = true;
      while (addedNew) {
        addedNew = false;
        for (var b in bookmarks) {
          if (b.parentId != null && toRemoveIds.contains(b.parentId) && !toRemoveIds.contains(b.id)) {
            toRemoveIds.add(b.id);
            addedNew = true;
          }
        }
      }
      bookmarks.removeWhere((b) => toRemoveIds.contains(b.id));
    } else {
      bookmarks.removeWhere((b) => b.id == itemId);
    }
    
    await _saveBookmarks(bookmarks);
  }

  /// Check if URL is bookmarked
  Future<bool> isBookmarked(String url) async {
    final bookmarks = await getBookmarks();
    return bookmarks.any((b) => b.url == url && !b.isFolder);
  }

  Future<void> _saveBookmarks(List<BookmarkItem> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(bookmarks.map((e) => e.toJson()).toList());
    await prefs.setString(_bookmarksKey, jsonString);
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
      final Map<String, dynamic> data = jsonDecode(jsonString);
      
      if (data['history'] != null) {
        final history = (data['history'] as List)
            .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        await _saveHistory(history);
      }
      
      if (data['bookmarks'] != null) {
        final bookmarks = (data['bookmarks'] as List)
            .map((e) => BookmarkItem.fromJson(Map<String, dynamic>.from(e as Map)))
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

class HistoryItem { // 'browser', 'clipboard', 'share', 'batch'

  const HistoryItem({
    required this.id,
    required this.url,
    required this.title,
    required this.filePath, required this.fileSize, required this.quality, required this.downloadedAt, required this.duration, this.thumbnail,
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
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    if (fileSize < 1024 * 1024 * 1024) return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String get formattedDuration {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}phút ${seconds}giây';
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
      id: json['id'] ?? '',
      url: json['url'] ?? '',
      title: json['title'] ?? '',
      thumbnail: json['thumbnail'],
      parentId: json['parentId'] ?? json['folder'], // Fallback to 'folder' for backward compatibility
      isFolder: json['isFolder'] ?? false,
      iconUrl: json['iconUrl'],
      createdAt: DateTime.parse(json['createdAt']),
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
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
