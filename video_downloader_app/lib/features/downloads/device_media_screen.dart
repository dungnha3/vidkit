import 'dart:io';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class DeviceMediaScreen extends StatefulWidget {
  const DeviceMediaScreen({
    super.key,
    this.requestPermission,
    this.loadAssetPaths,
    this.loadAssetPage,
    this.openSettings,
    this.onOpenLocalFile,
    this.pageSize = 100,
  });

  final Future<PermissionState> Function()? requestPermission;
  final Future<List<AssetPathEntity>> Function()? loadAssetPaths;
  final Future<List<AssetEntity>> Function(int page, int size)? loadAssetPage;
  final Future<void> Function()? openSettings;
  @visibleForTesting
  final Future<void> Function(BuildContext context, File file)?
  onOpenLocalFile;
  final int pageSize;

  @override
  State<DeviceMediaScreen> createState() => _DeviceMediaScreenState();
}

class _DeviceMediaScreenState extends State<DeviceMediaScreen>
    with WidgetsBindingObserver {
  List<AssetEntity> _videos = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasPermission = false;
  bool _hasMore = true;
  int _page = 0;
  String? _loadError;
  List<AssetPathEntity> _paths = [];
  AssetPathEntity? _selectedPath;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestPermissionAndLoad();
  }

  @override
  void dispose() {
    _loadGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _requestPermissionAndLoad();
    }
  }

  Future<void> _requestPermissionAndLoad() async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _loadError = null;
    });
    try {
      final request = widget.requestPermission;
      final PermissionState ps = request == null
          ? await PhotoManager.requestPermissionExtend(
              requestOption: const PermissionRequestOption(
                androidPermission: AndroidPermission(
                  type: RequestType.video,
                  mediaLocation: false,
                ),
              ),
            )
          : await request();
      if (!mounted || generation != _loadGeneration) return;
      if (ps.hasAccess) {
        setState(() => _hasPermission = true);
        await _loadVideos(generation);
      } else {
        setState(() {
          _isLoading = false;
          _hasPermission = false;
          _videos = [];
          _hasMore = false;
        });
      }
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _openSettings() async {
    final openSettings = widget.openSettings;
    if (openSettings != null) {
      await openSettings();
    } else {
      await PhotoManager.openSetting();
    }
  }

  Future<void> _openLocalFile(File file) async {
    if (!await file.exists()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.downloadsPlaybackFileMissing,
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    final onOpenLocalFile = widget.onOpenLocalFile;
    if (onOpenLocalFile != null) {
      await onOpenLocalFile(context, file);
      return;
    }
    await Navigator.of(context, rootNavigator: true).pushNamed(
      '/player',
      arguments: {
        'filePath': file.path,
        'title': file.uri.pathSegments.last,
      },
    );
  }

  Future<void> _loadVideos(int generation) async {
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _loadError = null;
      _page = 0;
      _hasMore = true;
      _videos = [];
    });
    try {
      final loadPaths = widget.loadAssetPaths;
      final List<AssetPathEntity> paths = loadPaths == null
          ? await PhotoManager.getAssetPathList(type: RequestType.video)
          : await loadPaths();
      if (!mounted || generation != _loadGeneration) return;

      if (paths.isEmpty && widget.loadAssetPage == null) {
        if (mounted) {
          setState(() {
            _paths = [];
            _selectedPath = null;
            _videos = [];
            _hasMore = false;
            _isLoading = false;
          });
        }
        return;
      }
      _paths = paths;
      final currentSelectedId = _selectedPath?.id;
      if (paths.isEmpty) {
        _selectedPath = null;
      } else if (currentSelectedId != null) {
        _selectedPath = paths.firstWhere(
          (p) => p.id == currentSelectedId,
          orElse: () => paths.first,
        );
      } else {
        _selectedPath = paths.first;
      }
      await _loadNextPage(replace: true, generation: generation);
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _loadNextPage({bool replace = false, int? generation}) async {
    final requestGeneration = generation ?? _loadGeneration;
    if (!mounted || _isLoadingMore || (!_hasMore && !replace)) return;
    setState(() {
      if (replace) {
        _isLoading = true;
        _page = 0;
      } else {
        _isLoadingMore = true;
      }
      _loadError = null;
    });
    try {
      final loadPage = widget.loadAssetPage;
      final List<AssetEntity> page;
      if (loadPage != null) {
        page = await loadPage(_page, widget.pageSize);
      } else {
        final path = _selectedPath;
        if (path == null) {
          page = const [];
        } else {
          page = await path.getAssetListPaged(
            page: _page,
            size: widget.pageSize,
          );
        }
      }

      if (!mounted || requestGeneration != _loadGeneration) return;
      setState(() {
        if (replace) {
          _videos = page;
        } else {
          _videos = [..._videos, ...page];
        }
        _page++;
        _hasMore = page.length >= widget.pageSize;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestGeneration != _loadGeneration) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _loadError = error.toString();
      });
    }
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final min = duration.inMinutes;
    final sec = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.filesDeviceMedia),
        actions: [
          if (_hasPermission && _paths.length > 1)
            PopupMenuButton<AssetPathEntity>(
              key: const ValueKey('device-media-album-menu'),
              tooltip: l10n.deviceMediaAlbumLabel,
              icon: const Icon(Icons.photo_library_outlined),
              onSelected: (path) {
                if (_selectedPath?.id == path.id) return;
                setState(() {
                  _selectedPath = path;
                  _videos = [];
                });
                _loadNextPage(replace: true);
              },
              itemBuilder: (_) => _paths
                  .map(
                    (path) => PopupMenuItem<AssetPathEntity>(
                      value: path,
                      child: Row(
                        children: [
                          if (path.id == _selectedPath?.id)
                            Icon(Icons.check, size: 18, color: colors.primary)
                          else
                            const SizedBox(width: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              path.isAll ? l10n.deviceMediaAllAlbums : path.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          IconButton(
            key: const ValueKey('device-media-refresh'),
            tooltip: l10n.deviceMediaRefresh,
            onPressed: _isLoading ? null : _requestPermissionAndLoad,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Semantics(
                label: l10n.deviceMediaLoading,
                child: const CircularProgressIndicator(),
              ),
            )
          : !_hasPermission
          ? _DeviceMediaState(
              icon: Icons.lock_outline_rounded,
              message: l10n.deviceMediaPermissionDenied,
              actions: [
                FilledButton.icon(
                  onPressed: _requestPermissionAndLoad,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.pasteRetryAction),
                ),
                OutlinedButton.icon(
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(l10n.deviceMediaOpenSettings),
                ),
              ],
            )
          : _loadError != null
          ? _DeviceMediaState(
              icon: Icons.error_outline,
              message: l10n.deviceMediaError,
              actions: [
                FilledButton.icon(
                  onPressed: _requestPermissionAndLoad,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.pasteRetryAction),
                ),
                OutlinedButton.icon(
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(l10n.deviceMediaOpenSettings),
                ),
              ],
            )
          : _videos.isEmpty
          ? _DeviceMediaState(
              icon: Icons.video_library_outlined,
              message: l10n.deviceMediaEmpty,
              actions: [
                FilledButton.icon(
                  key: const ValueKey('device-media-empty-refresh'),
                  onPressed: _requestPermissionAndLoad,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.deviceMediaRefresh),
                ),
                if (_paths.length > 1 && _selectedPath?.id != _paths.first.id)
                  OutlinedButton.icon(
                    key: const ValueKey('device-media-reset-album'),
                    onPressed: () {
                      setState(() {
                        _selectedPath = _paths.first;
                        _videos = [];
                      });
                      _loadNextPage(replace: true);
                    },
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.deviceMediaAllAlbums),
                  ),
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = (constraints.maxWidth / 140)
                    .floor()
                    .clamp(3, 6)
                    .toInt();
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(UiSpacing.compact),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: UiSpacing.compact,
                          mainAxisSpacing: UiSpacing.compact,
                        ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final asset = _videos[index];
                          final duration = _formatDuration(asset.duration);
                          return Semantics(
                            button: true,
                            label: asset.title?.trim().isNotEmpty == true
                                ? asset.title
                                : l10n.filesActionPlayVideo,
                            value: duration,
                            excludeSemantics: true,
                            child: Material(
                              color: colors.surfaceContainer,
                              borderRadius: BorderRadius.circular(
                                UiRadius.control,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  AssetEntityImage(
                                    asset,
                                    isOriginal: false,
                                    thumbnailSize: const ThumbnailSize.square(
                                      200,
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                  PositionedDirectional(
                                    bottom: 4,
                                    end: 4,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.scrim.withValues(
                                          alpha: 0.64,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          UiRadius.card,
                                        ),
                                      ),
                                      child: Text(
                                        duration,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: Material(
                                      type: MaterialType.transparency,
                                      child: InkWell(
                                        onTap: () async {
                                          final File? file = await asset.file;
                                          if (file != null && context.mounted) {
                                            await _openLocalFile(file);
                                          } else if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      l10n
                                                          .downloadsPlaybackFileMissing,
                                                    ),
                                                  ),
                                                );
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }, childCount: _videos.length),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(UiSpacing.standard),
                        child: _hasMore
                            ? _isLoadingMore
                                  ? Center(
                                      child: Semantics(
                                        label: l10n.deviceMediaLoadingMore,
                                        child:
                                            const CircularProgressIndicator(),
                                      ),
                                    )
                                  : Center(
                                      child: OutlinedButton(
                                        key: const ValueKey(
                                          'device-media-load-more',
                                        ),
                                        onPressed: _loadNextPage,
                                        child: Text(l10n.deviceMediaLoadMore),
                                      ),
                                    )
                            : Center(child: Text(l10n.deviceMediaAllLoaded)),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _DeviceMediaState extends StatelessWidget {
  const _DeviceMediaState({
    required this.icon,
    required this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(UiSpacing.section),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - (UiSpacing.section * 2))
                .clamp(0.0, double.infinity)
                .toDouble(),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Icon(icon, size: 64, color: colors.outline),
                ),
                const SizedBox(height: UiSpacing.standard),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: UiSpacing.standard),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: UiSpacing.compact,
                    runSpacing: UiSpacing.compact,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
