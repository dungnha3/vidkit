import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/social_features_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class FileDetailScreen extends StatefulWidget {

  const FileDetailScreen({
    required this.file, required this.onFileChanged, super.key,
    this.thumbnailPath,
  });
  final File file;
  final String? thumbnailPath;
  final VoidCallback onFileChanged;

  @override
  State<FileDetailScreen> createState() => _FileDetailScreenState();
}

class _FileDetailScreenState extends State<FileDetailScreen> {
  late File _currentFile;
  String? _thumbnail;
  bool _isFavorite = false;
  List<Playlist> _playlists = [];
  bool _isExtracting = false;
  String _originalUrl = 'Tải cục bộ / Không xác định';

  @override
  void initState() {
    super.initState();
    _currentFile = widget.file;
    _thumbnail = widget.thumbnailPath;
    _isFavorite = FavoritesService.instance.isFavorite(_currentFile.path);
    _playlists = PlaylistService.instance.getPlaylists();
    _loadOriginalUrl();
  }

  Future<void> _loadOriginalUrl() async {
    try {
      final dao = DownloadDao();
      final tasks = await dao.getAll();
      final currentName = _currentFile.uri.pathSegments.last;
      for (final t in tasks) {
        if (t.filePath == _currentFile.path || t.title == currentName) {
          setState(() {
            _originalUrl = t.url;
          });
          break;
        }
      }
    } catch (e, st) { debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st'); }
  }

  Future<void> _toggleFavorite() async {
    final path = _currentFile.path;
    if (_isFavorite) {
      await FavoritesService.instance.removeFromFavorites(path);
      setState(() => _isFavorite = false);
      _showToast('Đã xóa khỏi danh sách yêu thích');
    } else {
      await FavoritesService.instance.addToFavorites(path);
      setState(() => _isFavorite = true);
      _showToast('Đã thêm vào danh sách yêu thích');
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : const Color(0xFFF3F4F6),
      ),
    );
  }

  Future<void> _shareFile() async {
    final success = await SocialFeaturesService.instance.shareVideo(_currentFile.path);
    if (!success) {
      _showToast('Không thể chia sẻ tệp tin');
    }
  }

  Future<void> _showPlaylistSelector() async {
    _playlists = PlaylistService.instance.getPlaylists();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF151B2C) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Thêm vào Playlist',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add, color: Color(0xFF06B6D4)),
                        label: const Text('Tạo mới', style: TextStyle(color: Color(0xFF06B6D4))),
                        onPressed: () => _createNewPlaylist(setModalState),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_playlists.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Chưa có playlist nào. Hãy tạo một playlist mới!',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: _playlists.length,
                        itemBuilder: (ctx, index) {
                          final playlist = _playlists[index];
                          final contains = playlist.videoPaths.contains(_currentFile.path);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(playlist.name, style: const TextStyle(color: Colors.white)),
                            subtitle: Text('${playlist.videoCount} video', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            trailing: Checkbox(
                              activeColor: const Color(0xFF06B6D4),
                              checkColor: Colors.black,
                              value: contains,
                              onChanged: (val) async {
                                if (val == true) {
                                  await PlaylistService.instance.addVideoToPlaylist(playlist.id, _currentFile.path);
                                } else {
                                  await PlaylistService.instance.removeVideoFromPlaylist(playlist.id, _currentFile.path);
                                }
                                _playlists = PlaylistService.instance.getPlaylists();
                                setModalState(() {});
                                setState(() {});
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _createNewPlaylist(StateSetter setModalState) async {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Tạo Playlist mới', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Tên danh sách phát...',
            hintStyle: TextStyle(color: Colors.white24),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF06B6D4))),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF06B6D4)),
            child: const Text('Tạo', style: TextStyle(color: Colors.black)),
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                await PlaylistService.instance.createPlaylist(name);
                _playlists = PlaylistService.instance.getPlaylists();
                setModalState(() {});
                if (mounted) Navigator.pop(ctx);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _moveToVault() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Di chuyển vào Thư mục bảo mật', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Video này sẽ được mã hóa AES-256 bảo mật và ẩn khỏi thư viện công cộng. Bạn chỉ có thể truy cập qua mã PIN.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF3B30)),
            child: const Text('Di chuyển'),
            onPressed: () async {
              try {
                Navigator.pop(ctx);
                await VaultService.moveToVault(_currentFile);
                _showToast('Đã di chuyển video vào Thư mục bảo mật thành công!');
                widget.onFileChanged();
                if (mounted) Navigator.pop(context);
              } catch (e) {
                _showToast('Lỗi mã hóa Thư mục bảo mật: $e');
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _restoreFromVault() async {
    try {
      Directory publicDir;
      if (Platform.isAndroid) {
        final extDir = await getExternalStorageDirectory();
        publicDir = Directory('${extDir!.path}/Downloads');
      } else {
        publicDir = await getApplicationDocumentsDirectory();
      }
      if (!await publicDir.exists()) {
        await publicDir.create(recursive: true);
      }
      await VaultService.restoreFromVault(_currentFile, publicDir);
      _showToast('Đã giải mã và khôi phục video ra ngoài thành công!');
      widget.onFileChanged();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showToast('Lỗi khôi phục từ Thư mục bảo mật: $e');
    }
  }

  Future<void> _extractAudio() async {
    setState(() => _isExtracting = true);
    try {
      final mp3Path = await AudioExtractor.extract(_currentFile.path);
      if (mp3Path != null) {
        _showToast('Đã trích xuất MP3 thành công:\n${mp3Path.split('/').last}');
        widget.onFileChanged();
      } else {
        _showToast('Trích xuất âm thanh thất bại');
      }
    } catch (e) {
      _showToast('Lỗi trích xuất: $e');
    } finally {
      setState(() => _isExtracting = false);
    }
  }

  Future<void> _renameFile() async {
    final ctrl = TextEditingController(text: _currentFile.uri.pathSegments.last);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Đổi tên tệp tin', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF06B6D4))),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF06B6D4)),
            child: const Text('Đồng ý', style: TextStyle(color: Colors.black)),
            onPressed: () async {
              final newName = ctrl.text.trim();
              if (newName.isEmpty) return;
              try {
                final parent = _currentFile.parent.path;
                final newPath = '$parent/$newName';
                final renamed = await _currentFile.rename(newPath);
                setState(() {
                  _currentFile = renamed;
                });
                _showToast('Đã đổi tên tệp thành công');
                widget.onFileChanged();
              } catch (e) {
                _showToast('Đổi tên thất bại: $e');
              }
              if (mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _deleteFile(bool isInVault) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Xóa tệp tin', style: TextStyle(color: Colors.white)),
        content: Text(
          isInVault
              ? 'CẢNH BÁO: Tệp tin này đang nằm trong Thư mục bảo mật và sẽ bị xóa vĩnh viễn không thể khôi phục! Bạn chắc chắn muốn xóa không?'
              : 'Bạn có chắc chắn muốn xóa vĩnh viễn video này không?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            child: const Text('Hủy'),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Xóa'),
            onPressed: () {
              try {
                _currentFile.deleteSync();
                _showToast('Đã xóa tệp tin thành công');
                widget.onFileChanged();
                Navigator.pop(ctx);
                Navigator.pop(context);
              } catch (e) {
                _showToast('Xóa tệp thất bại: $e');
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickSubtitle() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['srt', 'vtt'],
      );
      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        final filename = result.files.single.name;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('sub_path_of_${_currentFile.path}', path);
        _showToast('Đã nhập phụ đề cho video thành công: $filename');
      }
    } catch (e) {
      _showToast('Lỗi nhập phụ đề: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final filename = _currentFile.uri.pathSegments.last;
    final stat = _currentFile.statSync();
    final sizeMb = stat.size / 1024 / 1024;
    final dateFormatted = '${stat.modified.day}/${stat.modified.month}/${stat.modified.year}';
    final isInVault = _currentFile.path.contains('.vault_files');

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? Colors.white : Colors.black87;
    final onSurfaceSubColor = isDark ? Colors.white70 : Colors.black54;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF293244) : const Color(0xFFE5E7EB);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: onSurfaceColor,
        title: const Text('Chi tiết tệp tin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: onSurfaceColor),
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            onSelected: (value) {
              if (value == 'rename') {
                _renameFile();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, color: onSurfaceSubColor, size: 18),
                    const SizedBox(width: 8),
                    Text('Đổi tên tệp', style: TextStyle(color: onSurfaceColor)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview Panel
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF151B2C) : const Color(0xFFF3F4F6),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  child: _thumbnail != null
                      ? ClipRRect(
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                          child: Image.file(
                            File(_thumbnail!),
                            fit: BoxFit.cover,
                          ),
                        )
                      : Icon(Icons.video_library_outlined, size: 60, color: Colors.grey[800]),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlayerScreen(
                          filePath: _currentFile.path,
                          title: filename,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF06B6D4).withValues(alpha: 0.4),
                          blurRadius: 16,
                          spreadRadius: 2,
                        )
                      ],
                    ),
                    child: const Icon(Icons.play_arrow, size: 32, color: Colors.black),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Metadata card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      filename,
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Dung lượng: ${sizeMb.toStringAsFixed(1)} MB • Ngày tải: $dateFormatted',
                      style: TextStyle(color: onSurfaceSubColor, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Divider(color: isDark ? Colors.white10 : Colors.black12),
                    const SizedBox(height: 4),
                    Text(
                      'Nguồn tải / URL gốc:',
                      style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _originalUrl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 11, decoration: TextDecoration.underline),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Primary actions buttons: Play & Share
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.play_arrow, color: Colors.black),
                      label: const Text('Phát video', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF06B6D4),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlayerScreen(
                              filePath: _currentFile.path,
                              title: filename,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.share, color: Colors.white),
                      label: const Text('Chia sẻ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
                      ),
                      onPressed: _shareFile,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Organization Card
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Tổ chức',
                style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        _isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: _isFavorite ? const Color(0xFFEF4444) : onSurfaceSubColor,
                      ),
                      title: Text('Yêu thích tệp tin', style: TextStyle(color: onSurfaceColor, fontSize: 13)),
                      subtitle: Text(_isFavorite ? 'Đã thêm vào mục ưa thích' : 'Lưu lại các tệp quan trọng', style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11)),
                      trailing: Switch(
                        value: _isFavorite,
                        activeThumbColor: const Color(0xFFEF4444),
                        onChanged: (val) => _toggleFavorite(),
                      ),
                    ),
                    Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),
                    ListTile(
                      leading: const Icon(Icons.playlist_add, color: Color(0xFF38BDF8)),
                      title: Text('Thêm vào Playlist', style: TextStyle(color: onSurfaceColor, fontSize: 13)),
                      subtitle: Text('Tổ chức video theo danh sách phát', style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11)),
                      trailing: Icon(Icons.chevron_right, color: isDark ? Colors.white24 : Colors.black26, size: 16),
                      onTap: _showPlaylistSelector,
                    ),
                    Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),
                    ListTile(
                      leading: Icon(
                        isInVault ? Icons.lock : Icons.lock_open,
                        color: isInVault ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                      ),
                      title: Text(
                        isInVault ? 'Đã được mã hóa trong Thư mục bảo mật' : 'Di chuyển vào Thư mục bảo mật',
                        style: TextStyle(
                          color: isInVault ? const Color(0xFF10B981) : onSurfaceColor,
                          fontWeight: isInVault ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        isInVault ? 'Tệp được bảo mật an toàn AES-256' : 'Ẩn video khỏi bộ sưu tập công cộng',
                        style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11),
                      ),
                      trailing: isInVault
                          ? TextButton(
                              onPressed: _restoreFromVault,
                              child: const Text('Giải mã', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold)),
                            )
                          : Icon(Icons.chevron_right, color: isDark ? Colors.white24 : Colors.black26, size: 16),
                      onTap: isInVault ? null : _moveToVault,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Tools Card
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Công cụ nâng cao',
                style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.subtitles, color: Color(0xFF8B5CF6)),
                      title: Text('Nhập phụ đề (.srt, .vtt)', style: TextStyle(color: onSurfaceColor, fontSize: 13)),
                      subtitle: Text('Tải phụ đề rời từ máy cho video này', style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11)),
                      trailing: Icon(Icons.chevron_right, color: isDark ? Colors.white24 : Colors.black26, size: 16),
                      onTap: _pickSubtitle,
                    ),
                    Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),
                    ListTile(
                      leading: const Icon(Icons.audiotrack, color: Color(0xFF10B981)),
                      title: Text('Trích xuất âm thanh (MP3)', style: TextStyle(color: onSurfaceColor, fontSize: 13)),
                      subtitle: Text('Tách bài hát hoặc file ghi âm', style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11)),
                      trailing: _isExtracting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF10B981)),
                            )
                          : Icon(Icons.chevron_right, color: isDark ? Colors.white24 : Colors.black26, size: 16),
                      onTap: _isExtracting ? null : _extractAudio,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Danger Zone Section
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Vùng nguy hiểm',
                style: TextStyle(color: Color(0xFFEF4444), fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.3), width: 1.5),
                ),
                child: ListTile(
                  leading: const Icon(Icons.delete_forever, color: Color(0xFFEF4444)),
                  title: const Text(
                    'Xóa video vĩnh viễn',
                    style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  subtitle: Text('Tệp tin sẽ bị xóa hoàn toàn khỏi thiết bị', style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 11)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFFEF4444)),
                  onTap: () => _deleteFile(isInVault),
                ),
              ),
            ),
            const SizedBox(height: 110),
          ],
        ),
      ),
    );
  }
}
