import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';

/// Batch Grabber Service
/// 
/// Scans current webpage for all videos, images, and media files
/// Allows bulk download with quality selection
class BatchGrabberService {

  BatchGrabberService._();
  static BatchGrabberService? _instance;
  static BatchGrabberService get instance {
    _instance ??= BatchGrabberService._();
    return _instance!;
  }

  // ==========================================
  // SCANNING
  // ==========================================

  /// Scan current page for media
  Future<BatchScanResult> scanPage(InAppWebViewController controller) async {
    final completer = Completer<BatchScanResult>();

    // Inject JavaScript to find all media
    await controller.evaluateJavascript(source: r'''
      (function() {
        var results = {
          videos: [],
          images: [],
          audio: [],
          links: []
        };

        // 1. Find all video elements
        var videos = document.querySelectorAll('video');
        videos.forEach(function(v) {
          var sources = v.querySelectorAll('source');
          sources.forEach(function(s) {
            if (s.src) {
              results.videos.push({
                url: s.src,
                type: s.type || 'video',
                title: v.title || document.title,
                poster: v.poster,
                duration: v.duration,
                width: v.videoWidth,
                height: v.videoHeight
              });
            }
          });
          // Also check video src directly
          if (v.src && !sources.length) {
            results.videos.push({
              url: v.src,
              type: 'video',
              title: v.title || document.title,
              poster: v.poster,
              duration: v.duration,
              width: v.videoWidth,
              height: v.videoHeight
            });
          }
        });

        // 2. Find all source elements (for video/audio)
        var sources = document.querySelectorAll('source[src]');
        sources.forEach(function(s) {
          var parent = s.parentElement;
          if (parent && (parent.tagName === 'VIDEO' || parent.tagName === 'AUDIO')) {
            var type = parent.tagName === 'VIDEO' ? 'video' : 'audio';
            var arr = type === 'video' ? results.videos : results.audio;
            arr.push({
              url: s.src,
              type: s.type || type,
              title: parent.title || document.title,
              duration: parent.duration
            });
          }
        });

        // 3. Find all images
        var images = document.querySelectorAll('img[src]');
        images.forEach(function(img) {
          // Skip tiny images (likely icons/ads)
          var width = img.naturalWidth || img.width;
          var height = img.naturalHeight || img.height;
          if ((width >= 100 || height >= 100) && img.src) {
            results.images.push({
              url: img.src,
              title: img.alt || img.title || 'Image',
              width: width,
              height: height
            });
          }
        });

        // 4. Find all links to media files
        var links = document.querySelectorAll('a[href]');
        links.forEach(function(a) {
          var href = a.href;
          var lower = href.toLowerCase();
          
          // Video extensions
          if (lower.match(/\.(mp4|webm|mkv|avi|mov|flv|m3u8|ts)(\?|$)/)) {
            results.links.push({
              url: href,
              type: 'video',
              title: a.textContent || a.title || 'Video Link'
            });
          }
          // Audio extensions
          else if (lower.match(/\.(mp3|m4a|wav|ogg|flac|aac)(\?|$)/)) {
            results.links.push({
              url: href,
              type: 'audio',
              title: a.textContent || a.title || 'Audio Link'
            });
          }
          // Image extensions
          else if (lower.match(/\.(jpg|jpeg|png|gif|webp|bmp)(\?|$)/)) {
            results.links.push({
              url: href,
              type: 'image',
              title: a.textContent || a.title || 'Image Link'
            });
          }

        });

        // 5. Check for HLS streams in scripts
        var scripts = document.querySelectorAll('script');
        scripts.forEach(function(script) {
          var content = script.textContent || '';
          // Look for m3u8 URLs
          var m3u8Matches = content.match(/https?:\/\/[^\s"']+\.m3u8[^\s"']*/g);
          if (m3u8Matches) {
            m3u8Matches.forEach(function(url) {
              results.videos.push({
                url: url,
                type: 'application/vnd.apple.mpegurl',
                title: document.title + ' (HLS)',
                isHLS: true
              });
            });
          }
          // Look for mp4 URLs
          var mp4Matches = content.match(/https?:\/\/[^\s"']+\.mp4[^\s"']*/g);
          if (mp4Matches) {
            mp4Matches.forEach(function(url) {
              results.videos.push({
                url: url,
                type: 'video/mp4',
                title: document.title + ' (Direct)'
              });
            });
          }
        });

        // Remove duplicates
        results.videos = _uniqueByUrl(results.videos);
        results.images = _uniqueByUrl(results.images);
        results.audio = _uniqueByUrl(results.audio);
        results.links = _uniqueByUrl(results.links);

        return results;

        function _uniqueByUrl(arr) {
          var seen = {};
          return arr.filter(function(item) {
            if (seen[item.url]) return false;
            seen[item.url] = true;
            return true;
          });
        }
      })();
    ''').then((result) {
      if (result != null) {
        completer.complete(BatchScanResult.fromJson(Map<String, dynamic>.from(result as Map)));
      } else {
        completer.complete(BatchScanResult.empty());
      }
    }).catchError(completer.completeError);

    return completer.future;
  }
}

// ==========================================
// DATA MODELS
// ==========================================

class BatchScanResult {

  const BatchScanResult({
    this.videos = const [],
    this.images = const [],
    this.audio = const [],
    this.links = const [],
  });

  factory BatchScanResult.fromJson(Map<String, dynamic> json) {
    return BatchScanResult(
      videos: (json['videos'] as List? ?? [])
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map), MediaType.video))
          .toList(),
      images: (json['images'] as List? ?? [])
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map), MediaType.image))
          .toList(),
      audio: (json['audio'] as List? ?? [])
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map), MediaType.audio))
          .toList(),
      links: (json['links'] as List? ?? [])
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map), MediaType.link))
          .toList(),
    );
  }

  factory BatchScanResult.empty() => const BatchScanResult();
  final List<MediaItem> videos;
  final List<MediaItem> images;
  final List<MediaItem> audio;
  final List<MediaItem> links;

  int get totalCount => videos.length + images.length + audio.length + links.length;
  
  List<MediaItem> get allItems => [...videos, ...images, ...audio, ...links];
  
  bool get hasMedia => totalCount > 0;
}

class MediaItem {

  const MediaItem({
    required this.url,
    required this.title,
    required this.type,
    this.mimeType,
    this.width,
    this.height,
    this.duration,
    this.poster,
    this.isHLS = false,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json, MediaType defaultType) {
    return MediaItem(
      url: json['url']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      type: MediaType.values.firstWhere(
        (e) => e.name == (json['type']?.toString() ?? defaultType.name),
        orElse: () => defaultType,
      ),
      mimeType: json['type']?.toString(),
      width: json['width'] is int ? json['width'] as int : int.tryParse(json['width']?.toString() ?? ''),
      height: json['height'] is int ? json['height'] as int : int.tryParse(json['height']?.toString() ?? ''),
      duration: (json['duration'] as num?)?.toDouble(),
      poster: json['poster']?.toString(),
      isHLS: json['isHLS'] == true || json['isHLS']?.toString().toLowerCase() == 'true',
    );
  }
  final String url;
  final String title;
  final MediaType type;
  final String? mimeType;
  final int? width;
  final int? height;
  final double? duration;
  final String? poster;
  final bool isHLS;

  Map<String, dynamic> toJson() => {
    'url': url,
    'title': title,
    'type': type.name,
    'mimeType': mimeType,
    'width': width,
    'height': height,
    'duration': duration,
    'poster': poster,
    'isHLS': isHLS,
  };

  String get formattedDuration {
    if (duration == null) return '';
    final minutes = (duration! / 60).floor();
    final seconds = (duration! % 60).floor();
    return '${minutes}m ${seconds}s';
  }

  String get resolution {
    if (width != null && height != null) {
      return '${width}x$height';
    }
    return 'Unknown';
  }
}

enum MediaType {
  video,
  image,
  audio,
  link,
}
// ==========================================
// UI: BATCH GRABBER BOTTOM SHEET
// ==========================================

class BatchGrabberBottomSheet extends ConsumerStatefulWidget {

  const BatchGrabberBottomSheet({
    required this.controller, required this.currentUrl, super.key,
  });
  final InAppWebViewController controller;
  final String currentUrl;

  @override
  ConsumerState<BatchGrabberBottomSheet> createState() => _BatchGrabberBottomSheetState();
}

class _BatchGrabberBottomSheetState extends ConsumerState<BatchGrabberBottomSheet> {
  final BatchGrabberService _service = BatchGrabberService.instance;
  
  BatchScanResult? _scanResult;
  bool _isScanning = false;
  final Set<String> _selectedUrls = {};
  MediaType _filterType = MediaType.video;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  Future<void> _startScan() async {
    setState(() => _isScanning = true);
    
    try {
      final result = await _service.scanPage(widget.controller);
      if (mounted) {
        setState(() {
          _scanResult = result;
          _isScanning = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        _showError('Scan failed: ');
      }
    }
  }

  void _toggleSelect(String url) {
    setState(() {
      if (_selectedUrls.contains(url)) {
        _selectedUrls.remove(url);
      } else {
        _selectedUrls.add(url);
      }
    });
  }

  void _selectAll() {
    final items = _getFilteredItems();
    setState(() {
      if (_selectedUrls.length == items.length) {
        _selectedUrls.clear();
      } else {
        _selectedUrls.addAll(items.map((e) => e.url));
      }
    });
  }

  List<MediaItem> _getFilteredItems() {
    if (_scanResult == null) return [];
    
    switch (_filterType) {
      case MediaType.video:
        return _scanResult!.videos;
      case MediaType.image:
        return _scanResult!.images;
      case MediaType.audio:
        return _scanResult!.audio;
      case MediaType.link:
        return _scanResult!.links;
    }
  }

  Future<void> _downloadSelected() async {
    final items = _getFilteredItems().where((item) => _selectedUrls.contains(item.url)).toList();
    
    if (items.isEmpty) {
      _showError('No items selected');
      return;
    }

    // Close bottom sheet
    Navigator.pop(context);
    
    // Show download progress
    _showDownloadProgress(items);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFFF3B30),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showDownloadProgress(List<MediaItem> items) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _DownloadProgressSheet(items: items),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFF151B2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[700],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.cloud_download, color: Color(0xFF10B981), size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Batch Grabber',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                if (_scanResult?.hasMedia == true)
                  Text(
                    '${_selectedUrls.length}/${_getFilteredItems().length} selected',
                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                  ),
              ],
            ),
          ),
          
          // Filter tabs
          if (_scanResult?.hasMedia == true)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildFilterChip(MediaType.video, 'Videos (${_scanResult!.videos.length})', Icons.videocam),
                  const SizedBox(width: 8),
                  _buildFilterChip(MediaType.image, 'Images (${_scanResult!.images.length})', Icons.image),
                  const SizedBox(width: 8),
                  _buildFilterChip(MediaType.audio, 'Audio (${_scanResult!.audio.length})', Icons.audiotrack),
                  const SizedBox(width: 8),
                  _buildFilterChip(MediaType.link, 'Links (${_scanResult!.links.length})', Icons.link),
                ],
              ),
            ),
          
          // Content
          Expanded(
            child: _isScanning
                ? const Center(
                    child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(Color(0xFF06B6D4))),
                  )
                : _scanResult == null
                    ? const Center(child: Text('Scanning...', style: TextStyle(color: Colors.white54)))
                    : !_scanResult!.hasMedia
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off, size: 64, color: Colors.white24),
                                SizedBox(height: 16),
                                Text('No media found on this page', style: TextStyle(color: Colors.white54)),
                              ],
                            ),
                          )
                        : _buildMediaList(),
          ),
          
          // Bottom actions
          if (_scanResult?.hasMedia == true && _selectedUrls.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFF0B0F19),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _downloadSelected,
                  icon: const Icon(Icons.download),
                  label: Text('Download ${_selectedUrls.length} Items'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(MediaType type, String label, IconData icon) {
    final isSelected = _filterType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filterType = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF06B6D4) : const Color(0xFF0B0F19),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFF06B6D4) : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? Colors.white : Colors.white54),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white54,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaList() {
    final items = _getFilteredItems();
    final hasSelection = _selectedUrls.isNotEmpty;
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = _selectedUrls.contains(item.url);
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF06B6D4).withValues(alpha: 0.1) : const Color(0xFF0B0F19),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFF06B6D4) : Colors.transparent,
              width: 2,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _toggleSelect(item.url),
            onLongPress: () => _toggleSelect(item.url),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Selection checkbox
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF06B6D4) : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF06B6D4) : Colors.white38,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  
                  // Thumbnail
                  if (item.type == MediaType.video || item.type == MediaType.image)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.poster != null
                          ? Image.network(
                              item.poster!,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildPlaceholder(item),
                            )
                          : _buildPlaceholder(item),
                    )
                  else
                    _buildPlaceholder(item),
                  
                  const SizedBox(width: 12),
                  
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getTypeColor(item.type).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                item.type.name.toUpperCase(),
                                style: TextStyle(
                                  color: _getTypeColor(item.type),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (item.duration != null) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.timer, size: 12, color: Colors.white54),
                              const SizedBox(width: 4),
                              Text(
                                item.formattedDuration,
                                style: const TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                            if (item.resolution != 'Unknown') ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.hd, size: 12, color: Colors.white54),
                              const SizedBox(width: 4),
                              Text(
                                item.resolution,
                                style: const TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // URL preview
                  if (!isSelected)
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.white24,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );

  }

  Widget _buildPlaceholder(MediaItem item) {
    IconData icon;
    Color color;
    
    switch (item.type) {
      case MediaType.video:
        icon = Icons.videocam;
        color = const Color(0xFFFF3B30);
      case MediaType.image:
        icon = Icons.image;
        color = const Color(0xFF06B6D4);
      case MediaType.audio:
        icon = Icons.audiotrack;
        color = const Color(0xFFF59E0B);
      default:
        icon = Icons.link;
        color = const Color(0xFFF59E0B);
    }
    
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 28),
    );
  }

  Color _getTypeColor(MediaType type) {
    switch (type) {
      case MediaType.video:
        return const Color(0xFFFF3B30);
      case MediaType.image:
        return const Color(0xFF06B6D4);
      case MediaType.audio:
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF6B7280);
    }
  }
}

// ==========================================
// DOWNLOAD PROGRESS SHEET
// ==========================================

class _DownloadProgressSheet extends ConsumerStatefulWidget {

  const _DownloadProgressSheet({required this.items});
  final List<MediaItem> items;

  @override
  ConsumerState<_DownloadProgressSheet> createState() => _DownloadProgressSheetState();
}

class _DownloadProgressSheetState extends ConsumerState<_DownloadProgressSheet> {
  final Map<String, double> _progress = {};
  final Map<String, bool> _completed = {};
  final Map<String, String?> _errors = {};
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _startDownloads();
  }

  Future<void> _startDownloads() async {
    final downloadsNotifier = ref.read(downloadsListProvider.notifier);

    for (final item in widget.items) {
      if (!mounted) break;

      final taskId = '${DateTime.now().millisecondsSinceEpoch}_${item.url.hashCode}';
      final task = DownloadTask(
        id: taskId,
        url: item.url,
        title: item.title.isNotEmpty ? item.title : 'Batch Download',
      );

      setState(() {
        _progress[item.url] = 0.0;
        _completed[item.url] = false;
        _errors[item.url] = null;
      });

      task.progress.addListener(() {
        if (!mounted) return;
        setState(() {
          _progress[item.url] = task.progress.value / 100.0;
        });
      });

      task.status.addListener(() {
        if (!mounted) return;
        final status = task.status.value;
        setState(() {
          if (status == DownloadStatus.completed) {
            _completed[item.url] = true;
          } else if (status == DownloadStatus.failed) {
            _errors[item.url] = task.speed.value.isNotEmpty ? task.speed.value : 'Failed';
          }
        });
      });

      downloadsNotifier.add(task);

      // Add a tiny delay between queueing to ensure distinct task IDs
      await Future.delayed(const Duration(milliseconds: 50));
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allCompleted = _completed.values.every((v) => v);
    final hasErrors = _errors.values.any((e) => e != null);

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Color(0xFF151B2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[700],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.cloud_download, color: Color(0xFF10B981), size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Downloading...',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                if (allCompleted)
                  IconButton(
                    icon: const Icon(Icons.check_circle, color: Color(0xFF10B981)),
                    onPressed: () => Navigator.pop(context),
                  ),
              ],
            ),
          ),
          
          // Progress list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: widget.items.length,
              itemBuilder: (context, index) {
                final item = widget.items[index];
                final progress = _progress[item.url] ?? 0.0;
                final completed = _completed[item.url] ?? false;
                final error = _errors[item.url];
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B0F19),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            error != null
                                ? Icons.error
                                : (completed ? Icons.check_circle : Icons.cloud_download),
                            color: error != null
                                ? const Color(0xFFFF3B30)
                                : (completed ? const Color(0xFF10B981) : const Color(0xFF06B6D4)),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.title,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: completed ? 1.0 : progress,
                        backgroundColor: const Color(0xFF151B2C),
                        valueColor: AlwaysStoppedAnimation(
                          error != null
                              ? const Color(0xFFFF3B30)
                              : (completed ? const Color(0xFF10B981) : const Color(0xFF06B6D4)),
                        ),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Error: ',
                          style: TextStyle(color: Color(0xFFFF3B30), fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          
          // Bottom action
          if (allCompleted)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

