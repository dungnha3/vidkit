part of 'files_screen.dart';

extension _FileActions on _FilesScreenState {
  void _showFileDetailBottomSheet(BuildContext context, File file) {
    final filename = file.uri.pathSegments.last;
    final mediaType = MediaFileClassifier.classify(file);
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiSpacing.content),
        ),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      isScrollControlled: true,
      builder: (ctx) {
        final materialL10n = MaterialLocalizations.of(ctx);
        return SafeArea(
          top: false,
          child: Semantics(
            label: l10n.filesActionSheetLabel(filename),
            container: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: UiSpacing.spacious),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      UiSpacing.content,
                      UiSpacing.related,
                      UiSpacing.related,
                      UiSpacing.compact,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            filename,
                            style: Theme.of(ctx).textTheme.titleMedium
                                ?.copyWith(
                                  color: colors.onSurface,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: materialL10n.closeButtonTooltip,
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: UiSpacing.related,
                    ),
                    child: Column(
                      children: [
                        if (mediaType == MediaFileType.audio ||
                            mediaType == MediaFileType.video)
                          _buildBottomSheetActionTile(
                            icon: Icons.play_arrow_rounded,
                            title: mediaType == MediaFileType.audio
                                ? l10n.filesActionPlayAudio
                                : l10n.filesActionPlayVideo,
                            onTap: () async {
                              if (!await file.exists()) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.downloadsPlaybackFileMissing,
                                      ),
                                    ),
                                  );
                                }
                                return;
                              }
                              if (!ctx.mounted || !context.mounted) return;
                              Navigator.pop(ctx);
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerScreen(
                                    filePath: file.path,
                                    title: filename,
                                  ),
                                ),
                              );
                            },
                          ),
                        if (mediaType == MediaFileType.video)
                          _buildBottomSheetActionTile(
                            icon: Icons.music_note_rounded,
                            title: l10n.filesActionExtractAudio,
                            accentColor: colors.primary,
                            onTap: () {
                              Navigator.pop(ctx);
                              _extractAudio(file);
                            },
                          ),
                        _buildBottomSheetActionTile(
                          icon: Icons.playlist_add_rounded,
                          title: l10n.filesActionAddToPlaylist,
                          accentColor: colors.primary,
                          onTap: () {
                            Navigator.pop(ctx);
                            _addToPlaylist(file);
                          },
                        ),
                        _buildBottomSheetActionTile(
                          icon: Icons.lock_outline_rounded,
                          title: l10n.filesActionMoveToVault,
                          accentColor: colors.tertiary,
                          onTap: () {
                            Navigator.pop(ctx);
                            _moveToVault(file);
                          },
                        ),
                        _buildBottomSheetActionTile(
                          icon: Icons.edit_outlined,
                          title: l10n.filesActionRename,
                          accentColor: colors.primary,
                          onTap: () {
                            Navigator.pop(ctx);
                            _renameFile(file);
                          },
                        ),
                        _buildBottomSheetActionTile(
                          icon: Icons.share_outlined,
                          title: l10n.filesActionShare,
                          onTap: () {
                            Navigator.pop(ctx);
                            _shareFileDirect(file);
                          },
                        ),
                        _buildBottomSheetActionTile(
                          icon: Icons.delete_outline_rounded,
                          title: l10n.filesActionDelete,
                          isDestructive: true,
                          onTap: () {
                            Navigator.pop(ctx);
                            _deleteFile(file);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
    Color? accentColor,
  }) {
    final colors = Theme.of(context).colorScheme;
    final color = isDestructive
        ? colors.error
        : accentColor ?? colors.onSurfaceVariant;
    final textColor = isDestructive ? colors.error : colors.onSurface;
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(UiRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.related,
                vertical: UiSpacing.related,
              ),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: textColor,
                        fontWeight: isDestructive
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _shareFileDirect(File file) async {
    final title = file.path.split(Platform.pathSeparator).last;
    if (!await file.exists()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.downloadsShareFileMissing,
            ),
          ),
        );
      }
      return;
    }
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
