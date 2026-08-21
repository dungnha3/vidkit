part of 'files_screen.dart';

extension _FileActions on _FilesScreenState {
  void _showFileDetailBottomSheet(
    BuildContext context,
    File file,
    String? thumbnailPath,
  ) {
    final filename = file.uri.pathSegments.last;
    final sizeBytes = file.existsSync() ? file.lengthSync() : 0;
    final sizeString = _formatSize(sizeBytes);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A), // Slate 900
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ), // Bo góc 30px thời thượng
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(ctx).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thanh kéo
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // File preview header
              Row(
                children: [
                  Container(
                    width: 76,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: thumbnailPath != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(thumbnailPath),
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(
                            Icons.video_library,
                            color: Colors.white54,
                            size: 24,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          filename,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Manrope',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sizeString,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontFamily: 'Manrope',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.white10, height: 32),

              // Nút 1: Phát Video
              _buildBottomSheetActionTile(
                icon: Icons.play_arrow_rounded,
                title: 'Phát video',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PlayerScreen(filePath: file.path, title: filename),
                    ),
                  );
                },
              ),

              // Nút 2: Trích xuất âm thanh
              _buildBottomSheetActionTile(
                icon: Icons.music_note_rounded,
                title: 'Trích xuất âm thanh (M4A)',
                onTap: () {
                  Navigator.pop(ctx);
                  _extractAudio(file);
                },
              ),

              // Nút 3: Di chuyển vào Thư mục bảo mật
              _buildBottomSheetActionTile(
                icon: Icons.lock_outline_rounded,
                title: 'Di chuyển vào thư mục bảo mật',
                onTap: () {
                  Navigator.pop(ctx);
                  _moveToVault(file);
                },
              ),

              // Nút 4: Đổi tên tệp
              _buildBottomSheetActionTile(
                icon: Icons.edit_outlined,
                title: 'Đổi tên tệp',
                onTap: () {
                  Navigator.pop(ctx);
                  _renameFile(file);
                },
              ),

              // Nút 5: Chia sẻ tệp
              _buildBottomSheetActionTile(
                icon: Icons.share_outlined,
                title: 'Chia sẻ tệp',
                onTap: () {
                  Navigator.pop(ctx);
                  _shareFileDirect(file);
                },
              ),

              // Nút 6: Xóa tệp (màu đỏ cảnh báo)
              _buildBottomSheetActionTile(
                icon: Icons.delete_outline_rounded,
                title: 'Xóa tệp',
                isDestructive: true,
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteFile(file);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomSheetActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? const Color(0xFFEF4444) : Colors.white70;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: isDestructive ? FontWeight.bold : FontWeight.normal,
          fontFamily: 'Manrope',
        ),
      ),
      onTap: onTap,
    );
  }

  Future<void> _shareFileDirect(File file) async {
    final title = file.path.split(Platform.pathSeparator).last;
    await SocialFeaturesService.instance.showShareSheet(
      context,
      filePath: file.path,
      title: title,
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    var size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }
}
