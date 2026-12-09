import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/player/playlist_dialogs.dart';
import 'package:video_downloader_app/features/player/playlist_media_resolver.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});

  void _showCreatePlaylistDialog(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => PlaylistNameDialog(
        initialName: '',
        title: l10n.playlistCreateTitle,
        nameLabel: l10n.playlistNameLabel,
        submitLabel: l10n.actionCreate,
        cancelLabel: l10n.actionCancel,
        requiredNameMessage: l10n.playlistNameRequired,
        operationFailureMessage: l10n.playlistOperationFailed,
        onSubmit: (name) =>
            ref.read(playlistsProvider.notifier).addPlaylist(name),
      ),
    );
  }

  void _showRenamePlaylistDialog(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => PlaylistNameDialog(
        initialName: playlist.name,
        title: l10n.playlistRenameTitle,
        nameLabel: l10n.playlistNameLabel,
        submitLabel: l10n.actionSave,
        cancelLabel: l10n.actionCancel,
        requiredNameMessage: l10n.playlistNameRequired,
        operationFailureMessage: l10n.playlistOperationFailed,
        onSubmit: (name) => ref
            .read(playlistsProvider.notifier)
            .renamePlaylist(playlist.id, name),
      ),
    );
  }

  void _showDeletePlaylistDialog(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => PlaylistConfirmDialog(
        title: l10n.playlistDeleteTitle,
        description: l10n.playlistDeleteDescription,
        confirmLabel: l10n.playlistDeleteAction,
        cancelLabel: l10n.actionCancel,
        operationFailureMessage: l10n.playlistOperationFailed,
        onConfirm: () =>
            ref.read(playlistsProvider.notifier).deletePlaylist(playlist.id),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return _PlaylistEmptyState(
      icon: Icons.error_outline,
      title: l10n.playlistLoadError,
      description: l10n.playlistLoadErrorDescription,
      action: FilledButton(
        onPressed: () => ref.read(playlistsProvider.notifier).retryLoad(),
        child: Text(l10n.playlistRetry),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playlistsProvider);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget body;
    if (state.isLoading) {
      body = Center(
        child: Semantics(
          label: l10n.playlistLoading,
          child: const CircularProgressIndicator(),
        ),
      );
    } else if (state.hasError) {
      body = _buildErrorState(context, ref);
    } else if (state.playlists.isEmpty) {
      body = _PlaylistEmptyState(
        icon: Icons.queue_music,
        title: l10n.playlistEmptyTitle,
        description: l10n.playlistEmptyDescription,
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.all(UiSpacing.standard),
        itemCount: state.playlists.length,
        itemBuilder: (context, index) {
          final playlist = state.playlists[index];
          return Card(
            key: ValueKey('playlist-card-${playlist.id}'),
            margin: const EdgeInsets.only(bottom: UiSpacing.related),
            elevation: 0,
            color: colors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UiRadius.overlay),
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.standard,
                vertical: UiSpacing.compact,
              ),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(UiRadius.card),
                ),
                child: Icon(
                  Icons.queue_music,
                  color: colors.onPrimaryContainer,
                ),
              ),
              title: Text(
                playlist.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                l10n.playlistItemCount(playlist.filePaths.length),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: PopupMenuButton<String>(
                tooltip: l10n.playlistOptionsTooltip(playlist.name),
                icon: Icon(Icons.more_vert, color: colors.onSurfaceVariant),
                color: colors.surfaceContainerHigh,
                onSelected: (value) {
                  if (value == 'delete') {
                    _showDeletePlaylistDialog(context, ref, playlist);
                  } else if (value == 'rename') {
                    _showRenamePlaylistDialog(context, ref, playlist);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text(
                      l10n.filesRenameAction,
                      style: TextStyle(color: colors.onSurface),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      l10n.actionDelete,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                ],
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
                ),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l10n.filesPlaylists)),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.playlistCreateTitle,
        onPressed: state.isReady
            ? () => _showCreatePlaylistDialog(context, ref)
            : null,
        child: const Icon(Icons.add),
      ),
      body: body,
    );
  }
}

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({
    required this.playlistId,
    this.loadMediaFiles,
    @visibleForTesting this.resolveMediaOverride,
    super.key,
  });

  final String playlistId;
  final Future<List<File>> Function()? loadMediaFiles;
  @visibleForTesting
  final Future<PlaylistMediaResolution> Function(
    List<String> paths, {
    int? selectedIndex,
  })?
  resolveMediaOverride;

  Playlist? _findPlaylist(PlaylistCollectionState state) {
    for (final playlist in state.playlists) {
      if (playlist.id == playlistId) return playlist;
    }
    return null;
  }

  Future<void> _openPlayablePlaylist(
    BuildContext context,
    Playlist playlist, {
    int? selectedIndex,
  }) async {
    final resolution = await (resolveMediaOverride ?? resolvePlaylistMedia)(
      playlist.filePaths,
      selectedIndex: selectedIndex,
    );
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    if (resolution.playablePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${l10n.playlistNoPlayableTitle}: ${l10n.playlistNoPlayableDescription}',
          ),
        ),
      );
      return;
    }
    if (resolution.missingPaths.isNotEmpty) {
      final missingName = resolution.missingPaths.first
          .split(RegExp(r'[/\\]'))
          .last;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.playlistMissingFileLabel(missingName))),
      );
    }

    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(
          playlistPaths: resolution.playablePaths,
          initialIndex: resolution.selectedIndex ?? 0,
          title: playlist.name,
        ),
      ),
    );
  }

  Future<void> _showAddFilesSheet(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    List<File> files;
    if (loadMediaFiles != null) {
      files = await loadMediaFiles!();
    } else {
      try {
        final dirs = await downloadFileStore.directories();
        files = dirs
            .where((d) => d.existsSync())
            .expand((d) => d.listSync())
            .whereType<File>()
            .where((f) => f.existsSync() && f.statSync().size > 0)
            .toList();
        files.sort(
          (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
        );
      } catch (_) {
        files = [];
      }
    }

    if (!context.mounted) return;
    String? pendingPath;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Consumer(
          builder: (context, ref, _) {
            final state = ref.watch(playlistsProvider);
            final currentPlaylist = _findPlaylist(state) ?? playlist;
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.7,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: UiSpacing.standard,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: UiSpacing.standard,
                          vertical: UiSpacing.compact,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10n.playlistAddFilesAction,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              key: const ValueKey('close-add-files-sheet'),
                              icon: const Icon(Icons.close),
                              onPressed: pendingPath == null
                                  ? () => Navigator.pop(sheetContext)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      if (state.isLoading)
                        Padding(
                          padding: const EdgeInsets.all(UiSpacing.section),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircularProgressIndicator(),
                                const SizedBox(height: UiSpacing.compact),
                                Text(l10n.playlistLoading),
                              ],
                            ),
                          ),
                        )
                      else if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.all(UiSpacing.section),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(l10n.playlistLoadError),
                              const SizedBox(height: UiSpacing.compact),
                              OutlinedButton(
                                onPressed: () => ref
                                    .read(playlistsProvider.notifier)
                                    .retryLoad(),
                                child: Text(l10n.playlistRetry),
                              ),
                            ],
                          ),
                        )
                      else if (files.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(UiSpacing.section),
                          child: Center(
                            child: Text(
                              l10n.filesEmpty,
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: files.length,
                            itemBuilder: (context, index) {
                              final file = files[index];
                              final name = file.uri.pathSegments.last;
                              final alreadyIn = currentPlaylist.filePaths
                                  .contains(file.path);
                              final isPending = pendingPath == file.path;
                              return KeyedSubtree(
                                key: ValueKey(file.path),
                                child: ListTile(
                                  key: ValueKey('add-file-tile-$name'),
                                  leading: Icon(
                                    name.endsWith('.mp3') || name.endsWith('.m4a')
                                        ? Icons.music_note
                                        : Icons.video_file,
                                    color: colors.primary,
                                  ),
                                  title: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: isPending
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : alreadyIn
                                      ? Icon(
                                          Icons.check_circle,
                                          color: colors.primary,
                                        )
                                      : const Icon(Icons.add_circle_outline),
                                  onTap: pendingPath != null
                                      ? null
                                      : () async {
                                          setSheetState(
                                            () => pendingPath = file.path,
                                          );
                                          try {
                                            if (alreadyIn) {
                                              await ref
                                                  .read(
                                                    playlistsProvider.notifier,
                                                  )
                                                  .removeFileFromPlaylist(
                                                    playlist.id,
                                                    file.path,
                                                  );
                                            } else {
                                              await ref
                                                  .read(
                                                    playlistsProvider.notifier,
                                                  )
                                                  .addFileToPlaylist(
                                                    playlist.id,
                                                    file.path,
                                                  );
                                            }
                                          } catch (_) {
                                            if (sheetContext.mounted) {
                                              ScaffoldMessenger.of(
                                                sheetContext,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    l10n.playlistOperationFailed,
                                                  ),
                                                ),
                                              );
                                            }
                                          } finally {
                                            if (sheetContext.mounted) {
                                              setSheetState(
                                                () => pendingPath = null,
                                              );
                                            }
                                          }
                                        },
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showRemoveConfirmation(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
    String path,
  ) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => PlaylistConfirmDialog(
        title: l10n.playlistRemoveTitle,
        description: l10n.playlistRemoveDescription,
        confirmLabel: l10n.playlistRemoveAction,
        cancelLabel: l10n.actionCancel,
        operationFailureMessage: l10n.playlistOperationFailed,
        onConfirm: () => ref
            .read(playlistsProvider.notifier)
            .removeFileFromPlaylist(playlist.id, path),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = ref.watch(playlistsProvider);
    final playlist = _findPlaylist(state);

    Widget body;
    if (state.isLoading) {
      body = Center(
        child: Semantics(
          label: l10n.playlistLoading,
          child: const CircularProgressIndicator(),
        ),
      );
    } else if (state.hasError) {
      body = _PlaylistEmptyState(
        icon: Icons.error_outline,
        title: l10n.playlistLoadError,
        description: l10n.playlistLoadErrorDescription,
        action: FilledButton(
          onPressed: () => ref.read(playlistsProvider.notifier).retryLoad(),
          child: Text(l10n.playlistRetry),
        ),
      );
    } else if (playlist == null) {
      body = _PlaylistEmptyState(
        icon: Icons.error_outline,
        title: l10n.playlistUnavailableTitle,
        description: l10n.playlistLoadErrorDescription,
      );
    } else if (playlist.filePaths.isEmpty) {
      body = _PlaylistEmptyState(
        icon: Icons.music_off_outlined,
        title: l10n.playlistDetailEmptyTitle,
        description: l10n.playlistDetailEmptyDescription,
        action: FilledButton.icon(
          key: const ValueKey('add-files-empty-button'),
          icon: const Icon(Icons.add),
          label: Text(l10n.playlistAddFilesAction),
          onPressed: () => _showAddFilesSheet(context, ref, playlist),
        ),
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: UiSpacing.compact),
        itemCount: playlist.filePaths.length,
        itemBuilder: (context, index) {
          final path = playlist.filePaths[index];
          final file = File(path);
          final name = file.uri.pathSegments.last;
          final exists = file.existsSync();

          return KeyedSubtree(
            key: ValueKey(path),
            child: Card(
              key: ValueKey('playlist-detail-item-$name'),
              margin: const EdgeInsets.fromLTRB(
                UiSpacing.content,
                0,
                UiSpacing.content,
                UiSpacing.related,
              ),
              elevation: 0,
              color: colors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(UiRadius.overlay),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: UiSpacing.standard,
                  vertical: UiSpacing.compact,
                ),
                leading: Icon(
                  exists ? Icons.music_note : Icons.error_outline,
                  color: exists ? colors.primary : colors.error,
                ),
                title: Semantics(
                  label: exists ? name : l10n.playlistMissingFileLabel(name),
                  child: Text(
                    name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: exists
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                      decoration: exists ? null : TextDecoration.lineThrough,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                trailing: IconButton(
                  tooltip: l10n.playlistRemoveTooltip(name),
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: colors.onSurfaceVariant,
                  ),
                  onPressed: () =>
                      _showRemoveConfirmation(context, ref, playlist, path),
                ),
                onTap: exists
                    ? () => _openPlayablePlaylist(
                        context,
                        playlist,
                        selectedIndex: index,
                      )
                    : null,
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(playlist?.name ?? l10n.playlistUnavailableTitle),
        actions: [
          if (playlist != null && state.isReady)
            IconButton(
              key: const ValueKey('add-files-appbar-button'),
              tooltip: l10n.playlistAddFilesAction,
              icon: const Icon(Icons.add),
              onPressed: () => _showAddFilesSheet(context, ref, playlist),
            ),
          if (playlist != null &&
              state.isReady &&
              playlist.filePaths.isNotEmpty)
            IconButton(
              tooltip: l10n.playlistPlayTooltip,
              icon: const Icon(Icons.play_arrow),
              onPressed: () => _openPlayablePlaylist(context, playlist),
            ),
        ],
      ),
      body: body,
    );
  }
}

class _PlaylistEmptyState extends StatelessWidget {
  const _PlaylistEmptyState({
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(UiSpacing.section),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - UiSpacing.section * 2)
                .clamp(0.0, double.infinity)
                .toDouble(),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  key: const ValueKey('playlist-empty-icon'),
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(UiRadius.large),
                  ),
                  child: Icon(icon, size: 42, color: colors.primary),
                ),
                const SizedBox(height: UiSpacing.standard),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: UiSpacing.compact),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: UiSpacing.standard),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
