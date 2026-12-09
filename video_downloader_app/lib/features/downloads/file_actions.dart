part of 'files_screen.dart';

extension _FileActions on _FilesScreenState {
  void _showFileDetailBottomSheet(BuildContext context, File file) {
    final filename = file.uri.pathSegments.last;
    final mediaType = MediaFileClassifier.classify(file);
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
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
                                MaterialPageRoute<void>(
                                  builder: (_) => PlayerScreen(
                                    filePath: file.path,
                                    title: filename,
                                  ),
                                ),
                              );
                            },
                          ),
                        if (_isImage(file))
                          _buildBottomSheetActionTile(
                            icon: Icons.image_outlined,
                            title: l10n.filesActionViewImage,
                            onTap: () async {
                              Navigator.pop(ctx);
                              await _showImagePreviewDialog(context, file);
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
    
    if (isDestructive) {
      return Padding(
        padding: const EdgeInsets.only(top: UiSpacing.related),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: colors.errorContainer,
            foregroundColor: colors.onErrorContainer,
            minimumSize: const Size.fromHeight(48),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: UiSpacing.related),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UiRadius.card),
            ),
          ),
          onPressed: onTap,
          icon: Icon(icon, size: 22),
          label: Text(
            title,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: colors.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    
    final color = accentColor ?? colors.onSurfaceVariant;
    final textColor = colors.onSurface;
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
                        fontWeight: FontWeight.w400,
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
    if (!mounted) return;
    await SocialFeaturesService.instance.showShareSheet(
      context,
      filePath: file.path,
      title: title,
    );
  }

  Future<void> _showImagePreviewDialog(BuildContext context, File file) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.downloadsPlaybackFileMissing)),
        );
      }
      return;
    }
    if (!context.mounted) return;
    final filename = file.uri.pathSegments.last;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              automaticallyImplyLeading: false,
              title: Text(
                filename,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  tooltip: l10n.filesActionShare,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _shareFileDirect(file);
                  },
                  icon: const Icon(Icons.share_outlined),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    dialogContext,
                  ).closeButtonTooltip,
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.65,
              ),
              child: InteractiveViewer(
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Padding(
                    padding: const EdgeInsets.all(UiSpacing.section),
                    child: Text(l10n.downloadsPlaybackFileMissing),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bulkDeleteFiles(List<File> files) async {
    final l10n = AppLocalizations.of(context)!;
    final count = files.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: Theme.of(dialogContext).colorScheme.surfaceContainerHigh,
        title: Text(l10n.filesBulkDeleteTitle(count)),
        content: Text(l10n.filesBulkDeleteConfirmation(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.errorContainer,
              foregroundColor:
                  Theme.of(dialogContext).colorScheme.onErrorContainer,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    var deleted = 0;
    final coordinator = ref.read(fileMutationCoordinatorProvider);
    for (final file in files) {
      try {
        if (await file.exists()) {
          await coordinator.delete(file);
        }
        deleted++;
      } catch (_) {}
    }
    _exitSelectionMode();
    await _loadFiles();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted > 0 ? l10n.filesBulkDeletedCount(deleted) : l10n.fileDeleteFailed,
        ),
      ),
    );
  }

  Future<void> _bulkMoveToVault(List<File> files) async {
    final l10n = AppLocalizations.of(context)!;
    final access = VaultAccessController.instance;
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.vaultProRequired)));
      return;
    }

    final hasPin = widget.hasVaultPin != null
        ? await widget.hasVaultPin!()
        : await VaultService.hasPin();
    if (!mounted) return;
    if (!hasPin) {
      await _openSecureVault();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(l10n.filesBulkMoveTitle(files.length)),
        content: Text(l10n.vaultMoveDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.actionMove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final authenticated = widget.authenticateVaultMove != null
        ? await widget.authenticateVaultMove!(files.first)
        : await access.authenticateForOperation(
            context,
            operation: VaultOperation.move,
            title: l10n.vaultMoveAuthenticationTitle,
            routeName: '/vault/move-auth',
          );
    if (!authenticated || !mounted) return;

    final rootNavigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    var progressDialogOpen = true;
    void dismissProgressDialog() {
      if (progressDialogOpen &&
          rootNavigator.mounted &&
          rootNavigator.canPop()) {
        progressDialogOpen = false;
        rootNavigator.pop();
      }
    }

    var moved = 0;
    try {
      final coordinator = widget.moveToVault == null
          ? ref.read(fileMutationCoordinatorProvider)
          : null;
      for (final file in files) {
        try {
          if (widget.moveToVault != null) {
            await widget.moveToVault!(file);
          } else {
            await coordinator!.moveToVault(file);
          }
          moved++;
        } catch (_) {}
      }
      _exitSelectionMode();
      await _loadFiles();
      dismissProgressDialog();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            moved > 0 ? l10n.filesBulkMovedCount(moved) : l10n.fileMoveFailed,
          ),
        ),
      );
    } catch (_) {
      dismissProgressDialog();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.fileMoveFailed)));
    } finally {
      dismissProgressDialog();
    }
  }

  void _bulkAddToPlaylist(List<File> files) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(playlistsProvider);
          final colors = Theme.of(context).colorScheme;
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.7,
              ),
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
                            l10n.playlistSelectTitle,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip:
                              MaterialLocalizations.of(
                                context,
                              ).closeButtonTooltip,
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (state.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(UiSpacing.section),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(UiSpacing.section),
                      child: Text(
                        l10n.playlistEmptyTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: state.playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = state.playlists[index];
                          return ListTile(
                            leading: Icon(
                              Icons.queue_music,
                              color: colors.primary,
                            ),
                            title: Text(playlist.name),
                            subtitle: Text(
                              l10n.playlistItemCount(playlist.filePaths.length),
                            ),
                            onTap: () async {
                              try {
                                final notifier = ref.read(
                                  playlistsProvider.notifier,
                                );
                                for (final file in files) {
                                  if (!playlist.filePaths.contains(file.path)) {
                                    await notifier.addFileToPlaylist(
                                      playlist.id,
                                      file.path,
                                    );
                                  }
                                }
                                if (!sheetContext.mounted || !mounted) return;
                                Navigator.pop(sheetContext);
                                _exitSelectionMode();
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.playlistAddedSuccess(playlist.name),
                                    ),
                                  ),
                                );
                              } catch (_) {
                                if (!sheetContext.mounted) return;
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.playlistOperationFailed),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

}
