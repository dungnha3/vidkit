import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

enum ShareActionStatus { success, missing, failure }

class ShareActionResult {
  const ShareActionResult.success()
    : status = ShareActionStatus.success,
      error = null;
  const ShareActionResult.missing([this.error])
    : status = ShareActionStatus.missing;
  const ShareActionResult.failure(this.error)
    : status = ShareActionStatus.failure;

  final ShareActionStatus status;
  final Object? error;

  bool get succeeded => status == ShareActionStatus.success;
}

typedef ShareFilesWriter = Future<ShareResultStatus> Function(
  List<XFile> files, {
  String? text,
});
typedef ClipboardWriter = Future<void> Function(String value);
typedef TargetShareWriter = Future<bool> Function(
  String filePath,
  String packageName,
);

/// NEW: Social Features Service
/// 
/// FEATURES:
/// - Share downloaded videos
/// - Playlist/Collections management
/// - Favorites system
/// - Video tagging
/// - Quick sharing to social media
class SocialFeaturesService {

  SocialFeaturesService._()
    : _shareWriter = null,
      _clipboardWriter = null,
      _targetShareWriter = null;
  @visibleForTesting
  SocialFeaturesService.forTesting({
    ShareFilesWriter? shareWriter,
    ClipboardWriter? clipboardWriter,
    TargetShareWriter? targetShareWriter,
  }) : _shareWriter = shareWriter,
       _clipboardWriter = clipboardWriter,
       _targetShareWriter = targetShareWriter;

  static SocialFeaturesService? _instance;
  static SocialFeaturesService get instance {
    _instance ??= SocialFeaturesService._();
    return _instance!;
  }

  final ShareFilesWriter? _shareWriter;
  final ClipboardWriter? _clipboardWriter;
  final TargetShareWriter? _targetShareWriter;

  // ==========================================
  // REVIEW & RATING PROMPT
  // ==========================================

  Future<void> recordSuccessfulDownloadAndPromptReview(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = (prefs.getInt('successful_download_count') ?? 0) + 1;
      await prefs.setInt('successful_download_count', count);

      final hasPrompted = prefs.getBool('has_prompted_review') ?? false;
      if (count >= 5 && !hasPrompted && context.mounted) {
        await prefs.setBool('has_prompted_review', true);
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('🌟 Bạn thấy ứng dụng thế nào?', style: TextStyle(fontWeight: FontWeight.bold)),
            content: const Text('Nếu ứng dụng giúp bạn tải video thuận tiện, hãy dành 5 giây để đánh giá 5 sao cho chúng tôi nhé!'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Để sau', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B074),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('ĐÁNH GIÁ 5 SAO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      debugPrint('Error recording download count for review: $e');
    }
  }

  // ==========================================
  // SHARE VIDEO
  // ==========================================

  /// Share video file to other apps
  Future<ShareActionResult> shareVideo(
    String filePath, {
    String? text,
  }) async {
    if (!await File(filePath).exists()) return const ShareActionResult.missing();
    try {
      final status = await (_shareWriter ?? _defaultShareWriter)(
        [XFile(filePath)],
        text: text ?? 'Check out this video from VideoDowload!',
      );
      return status == ShareResultStatus.success
          ? const ShareActionResult.success()
          : ShareActionResult.failure(StateError('Share was dismissed'));
    } catch (e) {
      debugPrint('Failed to share video: $e');
      return ShareActionResult.failure(e);
    }
  }

  /// Share multiple videos
  Future<ShareActionResult> shareMultipleVideos(
    List<String> filePaths, {
    String? text,
  }) async {
    final xFiles = <XFile>[];
    for (final filePath in filePaths) {
      if (await File(filePath).exists()) xFiles.add(XFile(filePath));
    }
    if (xFiles.isEmpty) return const ShareActionResult.missing();
    try {
      final status = await (_shareWriter ?? _defaultShareWriter)(
        xFiles,
        text: text ?? 'Sharing ${xFiles.length} videos from VideoDowload',
      );
      return status == ShareResultStatus.success
          ? const ShareActionResult.success()
          : ShareActionResult.failure(StateError('Share was dismissed'));
    } catch (e) {
      debugPrint('Failed to share videos: $e');
      return ShareActionResult.failure(e);
    }
  }

  /// Share video URL (before downloading)
  Future<bool> shareVideoUrl(String url, {String? title}) async {
    try {
      final text = title != null 
          ? '$title\n$url\nDownloaded with VideoDowload'
          : '$url\nDownloaded with VideoDowload';

      await Share.share(text);
      return true;
    } catch (e) {
      debugPrint('Failed to share URL: $e');
      return false;
    }
  }


  /// Show share sheet with custom options
  Future<void> showShareSheet(BuildContext context, {
    required String filePath,
    required String title,
    String? thumbnail,
  }) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ShareBottomSheet(
        filePath: filePath,
        title: title,
        thumbnail: thumbnail,
        onShare: () => shareVideo(filePath),
        onWhatsApp: () => shareToWhatsApp(filePath),
        onTelegram: () => shareToTelegram(filePath),
        onCopyLink: () => copyLink(filePath),
      ),
    );
  }

  // ==========================================
  // QUICK SHARE TO SPECIFIC APPS
  // ==========================================

  /// Share to WhatsApp
  Future<ShareActionResult> shareToWhatsApp(String filePath) async {
    return _shareToNamedApp(
      filePath,
      packageName: 'com.whatsapp',
      text: 'Shared via VideoDowload',
    );
  }

  /// Share to Telegram
  Future<ShareActionResult> shareToTelegram(String filePath) async {
    return _shareToNamedApp(
      filePath,
      packageName: 'org.telegram.messenger',
      text: 'Shared via VideoDowload',
    );
  }

  /// Share to Instagram Stories
  Future<ShareActionResult> shareToInstagramStory(String filePath) async {
    // This requires platform-specific implementation
    return shareVideo(filePath);
  }

  Future<ShareActionResult> copyLink(String filePath) async {
    if (!await File(filePath).exists()) return const ShareActionResult.missing();
    try {
      await (_clipboardWriter ?? _defaultClipboardWriter)(filePath);
      return const ShareActionResult.success();
    } catch (e) {
      return ShareActionResult.failure(e);
    }
  }

  Future<ShareActionResult> _shareToNamedApp(
    String filePath, {
    required String packageName,
    String? text,
  }) async {
    if (!await File(filePath).exists()) return const ShareActionResult.missing();
    try {
      final targetWriter = _targetShareWriter;
      final targeted = targetWriter == null
          ? await _targetShareChannel.invokeMethod<bool>('shareToApp', {
              'filePath': filePath,
              'packageName': packageName,
              'text': text,
            })
          : await targetWriter(filePath, packageName);
      if (targeted == true) return const ShareActionResult.success();
    } catch (error) {
      debugPrint('Named share unavailable for $packageName: $error');
    }
    // Unsupported/missing target falls back to the generic share chooser.
    return shareVideo(filePath, text: text);
  }

  static const _targetShareChannel = MethodChannel(
    'com.example.video_downloader_app/target_share',
  );

  Future<ShareResultStatus> _defaultShareWriter(
    List<XFile> files, {
    String? text,
  }) async {
    final result = await Share.shareXFiles(files, text: text);
    return result.status;
  }

  Future<void> _defaultClipboardWriter(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
  }
}

// ==========================================
// SHARE BOTTOM SHEET UI
// ==========================================

class ShareBottomSheet extends StatefulWidget {
  const ShareBottomSheet({
    required this.filePath,
    required this.title,
    this.thumbnail,
    this.onShare,
    this.onWhatsApp,
    this.onTelegram,
    this.onCopyLink,
    super.key,
  });

  final String filePath;
  final String title;
  final String? thumbnail;
  final Future<ShareActionResult> Function()? onShare;
  final Future<ShareActionResult> Function()? onWhatsApp;
  final Future<ShareActionResult> Function()? onTelegram;
  final Future<ShareActionResult> Function()? onCopyLink;

  @override
  State<ShareBottomSheet> createState() => _ShareBottomSheetState();
}

class _ShareBottomSheetState extends State<ShareBottomSheet> {
  bool _busy = false;

  Future<void> _run(
    Future<ShareActionResult> Function()? action, {
    String? successMessage,
  }) async {
    if (_busy || action == null) return;
    setState(() => _busy = true);
    late final ShareActionResult result;
    try {
      result = await action();
    } catch (error) {
      result = ShareActionResult.failure(error);
    }
    if (!mounted) return;
    if (result.succeeded) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      if (successMessage != null) {
        messenger?.showSnackBar(SnackBar(content: Text(successMessage)));
      }
      return;
    }
    setState(() => _busy = false);
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.status == ShareActionStatus.missing
              ? l10n.downloadsShareFileMissing
              : l10n.shareFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[700],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.shareSheetTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          if (widget.thumbnail != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(widget.thumbnail!),
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            widget.title,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: [
              _ShareOption(
                icon: Icons.share,
                label: l10n.shareGenericAction,
                color: Theme.of(context).colorScheme.primary,
                enabled: !_busy,
                onTap: () => _run(
                  widget.onShare ??
                      () => SocialFeaturesService.instance.shareVideo(
                        widget.filePath,
                      ),
                  successMessage: l10n.shareCompleted,
                ),
              ),
              _ShareOption(
                icon: Icons.chat,
                label: l10n.shareWhatsAppAction,
                color: const Color(0xFF25D366),
                enabled: !_busy,
                onTap: () => _run(
                  widget.onWhatsApp ??
                      () => SocialFeaturesService.instance.shareToWhatsApp(
                        widget.filePath,
                      ),
                  successMessage: l10n.shareCompleted,
                ),
              ),
              _ShareOption(
                icon: Icons.telegram,
                label: l10n.shareTelegramAction,
                color: const Color(0xFF0088cc),
                enabled: !_busy,
                onTap: () => _run(
                  widget.onTelegram ??
                      () => SocialFeaturesService.instance.shareToTelegram(
                        widget.filePath,
                      ),
                  successMessage: l10n.shareCompleted,
                ),
              ),
              _ShareOption(
                icon: Icons.link,
                label: l10n.shareCopyLinkAction,
                color: const Color(0xFFF59E0B),
                enabled: !_busy,
                onTap: () => _run(
                  widget.onCopyLink ??
                      () => SocialFeaturesService.instance.copyLink(
                        widget.filePath,
                      ),
                  successMessage: l10n.shareCopied,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _ShareOption extends StatelessWidget {

  const _ShareOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// PLAYLIST/COLLECTIONS SERVICE
// ==========================================

class PlaylistService {

  PlaylistService._() {
    _loadPlaylists();
  }
  static PlaylistService? _instance;
  static PlaylistService get instance {
    _instance ??= PlaylistService._();
    return _instance!;
  }

  final List<Playlist> _playlists = [];

  // ==========================================
  // PLAYLIST CRUD
  // ==========================================

  Future<Playlist> createPlaylist(String name, {String? description}) async {
    final playlist = Playlist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      description: description,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _playlists.add(playlist);
    await _savePlaylists();
    return playlist;
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    await _savePlaylists();
  }

  Future<void> updatePlaylist(Playlist playlist) async {
    final index = _playlists.indexWhere((p) => p.id == playlist.id);
    if (index != -1) {
      _playlists[index] = playlist.copyWith(updatedAt: DateTime.now());
      await _savePlaylists();
    }
  }

  List<Playlist> getPlaylists() => List.unmodifiable(_playlists);

  Playlist? getPlaylist(String playlistId) {
    try {
      return _playlists.firstWhere((p) => p.id == playlistId);
    } catch (e) {
      return null;
    }
  }

  // ==========================================
  // VIDEO MANAGEMENT IN PLAYLIST
  // ==========================================

  Future<void> addVideoToPlaylist(String playlistId, String videoPath) async {
    final playlist = getPlaylist(playlistId);
    if (playlist != null) {
      final updatedPlaylist = playlist.copyWith(
        videoPaths: [...playlist.videoPaths, videoPath],
        updatedAt: DateTime.now(),
      );
      await updatePlaylist(updatedPlaylist);
    }
  }

  Future<void> removeVideoFromPlaylist(String playlistId, String videoPath) async {
    final playlist = getPlaylist(playlistId);
    if (playlist != null) {
      final updatedPaths = List<String>.from(playlist.videoPaths)
        ..remove(videoPath);
      final updatedPlaylist = playlist.copyWith(
        videoPaths: updatedPaths,
        updatedAt: DateTime.now(),
      );
      await updatePlaylist(updatedPlaylist);
    }
  }

  // ==========================================
  // PERSISTENCE
  // ==========================================

  Future<void> _savePlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = _playlists.map((p) => {
        'id': p.id,
        'name': p.name,
        'description': p.description,
        'videoPaths': p.videoPaths,
        'createdAt': p.createdAt.toIso8601String(),
        'updatedAt': p.updatedAt.toIso8601String(),
      }).toList();
      await prefs.setString('vault_playlists', jsonEncode(listJson));
      debugPrint('Saved ${_playlists.length} playlists');
    } catch (e) {
      debugPrint('Error saving playlists: $e');
    }
  }

  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString('vault_playlists');
      if (str != null) {
        final decoded = jsonDecode(str) as List;
        _playlists.clear();
        for (final item in decoded) {
          final map = item as Map<String, dynamic>;
          _playlists.add(Playlist(
            id: map['id']?.toString() ?? '',
            name: map['name']?.toString() ?? '',
            description: map['description']?.toString(),
            videoPaths: List<String>.from(map['videoPaths'] as Iterable? ?? []),
            createdAt: DateTime.parse(map['createdAt']?.toString() ?? DateTime.now().toIso8601String()),
            updatedAt: DateTime.parse(map['updatedAt']?.toString() ?? DateTime.now().toIso8601String()),
          ));
        }
        debugPrint('Loaded ${_playlists.length} playlists');
      }
    } catch (e) {
      debugPrint('Error loading playlists: $e');
    }
  }
}

// ==========================================
// PLAYLIST MODEL
// ==========================================

class Playlist {

  const Playlist({
    required this.id,
    required this.name,
    required this.createdAt, required this.updatedAt, this.description,
    this.videoPaths = const [],
  });
  final String id;
  final String name;
  final String? description;
  final List<String> videoPaths;
  final DateTime createdAt;
  final DateTime updatedAt;

  Playlist copyWith({
    String? name,
    String? description,
    List<String>? videoPaths,
    DateTime? updatedAt,
  }) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      videoPaths: videoPaths ?? this.videoPaths,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  int get videoCount => videoPaths.length;

  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(updatedAt);

    if (diff.inDays > 7) {
      return '${updatedAt.day}/${updatedAt.month}/${updatedAt.year}';
    } else if (diff.inDays > 0) {
      return '${diff.inDays} days ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} hours ago';
    } else {
      return 'Just now';
    }
  }
}


// ==========================================
// FAVORITES SERVICE
// ==========================================

class FavoritesService {

  FavoritesService._() {
    _loadFavorites();
  }
  static FavoritesService? _instance;
  static FavoritesService get instance {
    _instance ??= FavoritesService._();
    return _instance!;
  }

  final Set<String> _favorites = {};

  Future<void> addToFavorites(String videoPath) async {
    _favorites.add(videoPath);
    await _saveFavorites();
  }

  Future<void> removeFromFavorites(String videoPath) async {
    _favorites.remove(videoPath);
    await _saveFavorites();
  }

  bool isFavorite(String videoPath) => _favorites.contains(videoPath);

  List<String> getFavorites() => List.unmodifiable(_favorites);

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('vault_favorites', _favorites.toList());
      debugPrint('Saved ${_favorites.length} favorites');
    } catch (e) {
      debugPrint('Error saving favorites: $e');
    }
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('vault_favorites');
      if (list != null) {
        _favorites.clear();
        _favorites.addAll(list);
        debugPrint('Loaded ${_favorites.length} favorites');
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }
}
