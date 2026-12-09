import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

String bookmarkFolderPath(
  BookmarkItem folder,
  Map<String, BookmarkItem> itemsById,
) {
  final titles = <String>[];
  final visited = <String>{};
  BookmarkItem? current = folder;
  while (current != null && visited.add(current.id)) {
    if (current.title.trim().isNotEmpty) titles.insert(0, current.title.trim());
    final parentId = current.parentId;
    current = parentId == null ? null : itemsById[parentId];
  }
  return titles.join(' › ');
}

class BookmarkDeleteDialog extends StatefulWidget {
  const BookmarkDeleteDialog({
    required this.item,
    required this.onCancel,
    required this.onDelete,
    super.key,
  });

  final BookmarkItem item;
  final VoidCallback onCancel;
  final Future<void> Function() onDelete;

  @override
  State<BookmarkDeleteDialog> createState() => _BookmarkDeleteDialogState();
}

class _BookmarkDeleteDialogState extends State<BookmarkDeleteDialog> {
  var _isDeleting = false;
  String? _errorMessage;

  Future<void> _delete() async {
    if (_isDeleting) return;
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    try {
      await widget.onDelete();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _errorMessage = AppLocalizations.of(context)!.operationFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_isDeleting,
      child: AlertDialog(
        scrollable: true,
        title: Text(l10n.browserDeleteTitle(widget.item.title)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.item.isFolder
                  ? l10n.browserDeleteFolderConfirmation
                  : l10n.browserDeleteBookmarkConfirmation,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: UiSpacing.related),
              Text(_errorMessage!, style: TextStyle(color: colors.error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isDeleting ? null : widget.onCancel,
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: _isDeleting ? null : _delete,
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            child: _isDeleting
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onError,
                    ),
                  )
                : Text(l10n.browserDeleteAction),
          ),
        ],
      ),
    );
  }
}

class BookmarkMoveSheet extends StatefulWidget {
  const BookmarkMoveSheet({
    required this.item,
    required this.allItems,
    required this.onMove,
    super.key,
  });

  final BookmarkItem item;
  final List<BookmarkItem> allItems;
  final Future<void> Function(String?) onMove;

  @override
  State<BookmarkMoveSheet> createState() => _BookmarkMoveSheetState();
}

class _BookmarkMoveSheetState extends State<BookmarkMoveSheet> {
  var _isMoving = false;

  Future<void> _move(String? parentId) async {
    if (_isMoving) return;
    setState(() => _isMoving = true);
    try {
      await widget.onMove(parentId);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isMoving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.operationFailed)),
      );
    }
  }

  Set<String> _blockedFolderIds() {
    final blockedIds = <String>{widget.item.id};
    if (!widget.item.isFolder) return blockedIds;

    var foundDescendant = true;
    while (foundDescendant) {
      foundDescendant = false;
      for (final candidate in widget.allItems) {
        if (!candidate.isFolder || blockedIds.contains(candidate.id)) {
          continue;
        }
        if (candidate.parentId != null &&
            blockedIds.contains(candidate.parentId)) {
          blockedIds.add(candidate.id);
          foundDescendant = true;
        }
      }
    }
    return blockedIds;
  }

  Widget _destinationTile({
    required BuildContext context,
    required String title,
    required IconData icon,
    required String? parentId,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final isCurrent = widget.item.parentId == parentId;

    return ListTile(
      leading: Icon(icon, color: colors.primary),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      selected: isCurrent,
      enabled: !isCurrent && !_isMoving,
      trailing: isCurrent
          ? Icon(
              Icons.check,
              color: colors.primary,
              semanticLabel: l10n.browserCurrentLocation,
            )
          : null,
      onTap: isCurrent || _isMoving
          ? null
          : () {
              _move(parentId);
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final blockedIds = _blockedFolderIds();
    final itemsById = <String, BookmarkItem>{
      for (final item in widget.allItems) item.id: item,
    };
    final folders = widget.allItems.where((candidate) {
      return candidate.isFolder && !blockedIds.contains(candidate.id);
    }).toList()
      ..sort(
        (a, b) => bookmarkFolderPath(a, itemsById).compareTo(
          bookmarkFolderPath(b, itemsById),
        ),
      );

    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: UiSpacing.related),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: UiSpacing.standard),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiSpacing.section),
            child: Text(
              l10n.browserMoveTitle,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: UiSpacing.compact),
          Divider(color: colors.outlineVariant, height: 1),
          if (_isMoving) const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              children: [
                _destinationTile(
                  context: context,
                  title: l10n.browserBookmarkRootFolder,
                  icon: Icons.home_outlined,
                  parentId: null,
                ),
                for (final folder in folders)
                  _destinationTile(
                    context: context,
                    title: bookmarkFolderPath(folder, itemsById),
                    icon: Icons.folder_outlined,
                    parentId: folder.id,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BookmarksScreenView extends StatefulWidget {
  const BookmarksScreenView({
    required this.bookmarks,
    required this.currentFolderId,
    required this.isNestedFolder,
    required this.onBackFolder,
    required this.onCreateFolder,
    required this.onOpenItem,
    required this.onShowItemActions,
    this.onBrowse,
    super.key,
  });

  final AsyncValue<List<BookmarkItem>> bookmarks;
  final String? currentFolderId;
  final bool isNestedFolder;
  final VoidCallback onBackFolder;
  final VoidCallback onCreateFolder;
  final ValueChanged<BookmarkItem> onOpenItem;
  final ValueChanged<BookmarkItem> onShowItemActions;
  final VoidCallback? onBrowse;

  @override
  State<BookmarksScreenView> createState() => _BookmarksScreenViewState();
}

class _BookmarksScreenViewState extends State<BookmarksScreenView> {
  bool _showSearch = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final query = _searchQuery.trim().toLowerCase();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: widget.isNestedFolder
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: l10n.browserBackAction,
                onPressed: widget.onBackFolder,
              )
            : null,
        title: Text(
          widget.isNestedFolder
              ? l10n.browserBookmarksNestedTitle
              : l10n.browserBookmarks,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            key: const ValueKey('bookmarks-search-toggle'),
            icon: Icon(_showSearch ? Icons.search_off : Icons.search),
            tooltip: l10n.filesSearchAction,
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
          Semantics(
            button: true,
            label: l10n.browserCreateFolderAction,
            excludeSemantics: true,
            child: IconButton(
              icon: const Icon(Icons.create_new_folder_outlined),
              tooltip: l10n.browserCreateFolderAction,
              onPressed: widget.onCreateFolder,
            ),
          ),
        ],
      ),
      body: widget.bookmarks.when(
        loading: () => Center(
          child: Semantics(
            label: l10n.browserBookmarksLoading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(UiSpacing.section),
            child: Text(
              l10n.contentLoadFailed,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
        ),
        data: (allItems) {
          final currentItems =
              (query.isNotEmpty
                      ? allItems.where(
                          (item) =>
                              item.title.toLowerCase().contains(query) ||
                              item.url.toLowerCase().contains(query),
                        )
                      : allItems.where(
                          (item) => item.parentId == widget.currentFolderId,
                        ))
                  .toList()
                ..sort((a, b) {
                  if (a.isFolder && !b.isFolder) return -1;
                  if (!a.isFolder && b.isFolder) return 1;
                  return a.title.compareTo(b.title);
                });

          if (currentItems.isEmpty && !_showSearch && query.isEmpty) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                UiSpacing.content,
                72,
                UiSpacing.content,
                UiSpacing.section,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmarks_outlined,
                      size: 56,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    Text(
                      l10n.browserBookmarksEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (widget.onBrowse != null) ...[
                      const SizedBox(height: UiSpacing.standard),
                      FilledButton.icon(
                        key: const ValueKey('bookmarks-empty-browse'),
                        onPressed: widget.onBrowse,
                        icon: const Icon(Icons.public),
                        label: Text(l10n.guideBrowseAction),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          Widget listBody() {
            if (currentItems.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(UiSpacing.section),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bookmarks_outlined,
                        size: 56,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: UiSpacing.standard),
                      Text(
                        query.isNotEmpty
                            ? l10n.browserBookmarksNoMatches
                            : l10n.browserBookmarksEmpty,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                UiSpacing.content,
                UiSpacing.content,
                UiSpacing.content,
                UiSpacing.section,
              ),
              itemCount: currentItems.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: UiSpacing.compact),
              itemBuilder: (context, index) {
                final item = currentItems[index];
                return _BookmarkListCard(
                  item: item,
                  onOpen: () => widget.onOpenItem(item),
                  onShowActions: () => widget.onShowItemActions(item),
                );
              },
            );
          }

          if (!_showSearch) return listBody();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  UiSpacing.content,
                  UiSpacing.compact,
                  UiSpacing.content,
                  0,
                ),
                child: TextField(
                  key: const ValueKey('bookmarks-search-field'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: l10n.browserBookmarksSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(child: listBody()),
            ],
          );
        },
      ),
    );
  }
}

class _BookmarkListCard extends StatelessWidget {
  const _BookmarkListCard({
    required this.item,
    required this.onOpen,
    required this.onShowActions,
  });

  final BookmarkItem item;
  final VoidCallback onOpen;
  final VoidCallback onShowActions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final openLabel = item.isFolder
        ? l10n.browserOpenFolderAction(item.title)
        : l10n.browserOpenBookmarkAction(item.title);
    final optionsLabel = l10n.browserBookmarkOptions(item.title);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiRadius.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: openLabel,
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 72),
                  child: Padding(
                    padding: const EdgeInsets.all(UiSpacing.related),
                    child: Row(
                      children: [
                        _BookmarkLeading(item: item),
                        const SizedBox(width: UiSpacing.related),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              if (!item.isFolder && item.url.isNotEmpty)
                                Text(
                                  item.url,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: optionsLabel,
            excludeSemantics: true,
            child: IconButton(
              icon: const Icon(Icons.more_vert),
              tooltip: optionsLabel,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: onShowActions,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _BookmarkLeading extends StatelessWidget {
  const _BookmarkLeading({required this.item});

  final BookmarkItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final parsedUrl = Uri.tryParse(item.url);
    final host = parsedUrl?.host ?? '';

    return Container(
      width: 40,
      height: 40,
      padding: item.isFolder
          ? const EdgeInsets.all(UiSpacing.compact)
          : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(UiRadius.control),
      ),
      child: item.isFolder
          ? const Icon(Icons.folder, color: Colors.amber, size: 24)
          : Icon(
              host.isEmpty ? Icons.public : Icons.language,
              color: colors.primary,
              size: 20,
            ),
    );
  }
}

class BookmarkCreateFolderDialog extends StatefulWidget {
  const BookmarkCreateFolderDialog({
    required this.onCancel,
    required this.onCreate,
    super.key,
  });

  final VoidCallback onCancel;
  final Future<BookmarkAddResult> Function(String) onCreate;

  @override
  State<BookmarkCreateFolderDialog> createState() =>
      _BookmarkCreateFolderDialogState();
}

class _BookmarkCreateFolderDialogState
    extends State<BookmarkCreateFolderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  var _isCreating = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createFolder() async {
    if (_isCreating) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isCreating = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.onCreate(_nameController.text.trim());
      if (!mounted) return;
      if (result.status == BookmarkAddStatus.added) {
        Navigator.of(context).pop(result);
      } else {
        setState(() {
          _isCreating = false;
          _errorMessage = AppLocalizations.of(context)!.browserBookmarkDuplicate;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isCreating = false;
        _errorMessage = AppLocalizations.of(context)!.operationFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_isCreating,
      child: AlertDialog(
        title: Text(l10n.browserCreateFolderAction),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: !_isCreating,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: l10n.browserFolderNameLabel),
                  validator: (value) => value?.trim().isEmpty ?? true
                      ? l10n.browserFolderNameRequired
                      : null,
                  onFieldSubmitted: (_) => _createFolder(),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: UiSpacing.related),
                  Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isCreating ? null : widget.onCancel,
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: _isCreating ? null : _createFolder,
            child: _isCreating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.actionCreate),
          ),
        ],
      ),
    );
  }
}

class BookmarkRenameDialog extends StatefulWidget {
  const BookmarkRenameDialog({
    required this.initialName,
    required this.onCancel,
    required this.onSave,
    super.key,
  });

  final String initialName;
  final VoidCallback onCancel;
  final Future<BookmarkUpdateResult> Function(String) onSave;

  @override
  State<BookmarkRenameDialog> createState() => _BookmarkRenameDialogState();
}

class _BookmarkRenameDialogState extends State<BookmarkRenameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  var _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.onSave(_nameController.text.trim());
      if (!mounted) return;
      if (result == BookmarkUpdateResult.updated) {
        Navigator.of(context).pop(result);
      } else {
        setState(() {
          _isSaving = false;
          _errorMessage = AppLocalizations.of(context)!.operationFailed;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = AppLocalizations.of(context)!.operationFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(l10n.browserRenameAction),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.browserBookmarkNameLabel,
                  ),
                  validator: (value) => value?.trim().isEmpty ?? true
                      ? l10n.browserNameRequired
                      : null,
                  onFieldSubmitted: (_) => _save(),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: UiSpacing.related),
                  Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : widget.onCancel,
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

class BookmarkEditUrlDialog extends StatefulWidget {
  const BookmarkEditUrlDialog({
    required this.initialUrl,
    required this.onCancel,
    required this.onSave,
    super.key,
  });

  final String initialUrl;
  final VoidCallback onCancel;
  final Future<BookmarkUpdateResult> Function(String) onSave;

  @override
  State<BookmarkEditUrlDialog> createState() => _BookmarkEditUrlDialogState();
}

class _BookmarkEditUrlDialogState extends State<BookmarkEditUrlDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;
  var _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String? _normalizedUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parsed = Uri.tryParse(trimmed);
    final candidate = parsed?.hasScheme == true
        ? parsed
        : Uri.tryParse('https://$trimmed');
    if (candidate == null ||
        (candidate.scheme != 'http' && candidate.scheme != 'https') ||
        candidate.host.isEmpty) {
      return null;
    }
    return candidate.toString();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.onSave(_normalizedUrl(_urlController.text)!);
      if (!mounted) return;
      if (result == BookmarkUpdateResult.updated) {
        Navigator.of(context).pop(result);
      } else {
        setState(() {
          _isSaving = false;
          _errorMessage = AppLocalizations.of(context)!.operationFailed;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = AppLocalizations.of(context)!.operationFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(l10n.browserEditUrlAction),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _urlController,
                  enabled: !_isSaving,
                  autofocus: true,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: l10n.browserUrlLabel),
                  validator: (value) {
                    final input = value?.trim() ?? '';
                    if (input.isEmpty) return l10n.browserUrlRequired;
                    return _normalizedUrl(input) == null
                        ? l10n.browserUrlInvalid
                        : null;
                  },
                  onFieldSubmitted: (_) => _save(),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: UiSpacing.related),
                  Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : widget.onCancel,
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  String? currentFolderId;
  List<String> folderStack = [];

  void _goBackFolder() {
    if (folderStack.isEmpty) return;
    setState(() {
      folderStack.removeLast();
      currentFolderId = folderStack.isEmpty ? null : folderStack.last;
    });
  }

  void _enterFolder(String folderId) {
    setState(() {
      folderStack.add(folderId);
      currentFolderId = folderId;
    });
  }

  void _showCreateFolderDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<BookmarkAddResult>(
      context: context,
      builder: (dialogContext) => BookmarkCreateFolderDialog(
        onCancel: () => Navigator.pop(dialogContext),
        onCreate: (name) {
          final newItem = BookmarkItem(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: name,
            createdAt: DateTime.now(),
            isFolder: true,
            parentId: currentFolderId,
          );
          return ref.read(bookmarksProvider.notifier).addBookmark(newItem);
        },
      ),
    ).then((result) {
      if (result?.status == BookmarkAddStatus.added && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.browserFolderCreated)));
      }
    });
  }

  void _showBookmarkActionSheet(
    BookmarkItem item,
    List<BookmarkItem> allItems,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: UiSpacing.standard),
            children: [
              const SizedBox(height: UiSpacing.related),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: UiSpacing.standard),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: UiSpacing.section,
                ),
                child: Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Divider(color: colors.outlineVariant, height: 24),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.browserRenameAction),
                onTap: () {
                  Navigator.pop(ctx);
                  _showRenameDialog(item);
                },
              ),
              if (!item.isFolder)
                ListTile(
                  leading: const Icon(Icons.link),
                  title: Text(l10n.browserEditUrlAction),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditUrlDialog(item);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.drive_file_move_outline),
                title: Text(l10n.browserMoveAction),
                onTap: () {
                  Navigator.pop(ctx);
                  _showMoveDialog(item, allItems);
                },
              ),
              Divider(color: colors.outlineVariant),
              ListTile(
                leading: Icon(Icons.delete_forever, color: colors.error),
                title: Text(
                  l10n.browserDeleteAction,
                  style: TextStyle(color: colors.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showDeleteDialog(item);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteDialog(BookmarkItem item) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BookmarkDeleteDialog(
        item: item,
        onCancel: () => Navigator.pop(dialogContext),
        onDelete: () async {
          final result = await ref
              .read(bookmarksProvider.notifier)
              .removeBookmarkResult(item.id);
          if (result != BookmarkDeleteResult.deleted &&
              result != BookmarkDeleteResult.alreadyAbsent) {
            throw StateError('Bookmark deletion did not settle');
          }
          if (!dialogContext.mounted) return;
          Navigator.pop(dialogContext);
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.browserDeleted)));
        },
      ),
    );
  }

  void _showRenameDialog(BookmarkItem item) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<BookmarkUpdateResult>(
      context: context,
      builder: (dialogContext) => BookmarkRenameDialog(
        initialName: item.title,
        onCancel: () => Navigator.pop(dialogContext),
        onSave: (name) => ref
              .read(bookmarksProvider.notifier)
              .updateBookmarkResult(item.copyWith(title: name)),
      ),
    ).then((result) {
      if (result == BookmarkUpdateResult.updated && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.browserNameUpdated)));
      }
    });
  }

  void _showEditUrlDialog(BookmarkItem item) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<BookmarkUpdateResult>(
      context: context,
      builder: (dialogContext) => BookmarkEditUrlDialog(
        initialUrl: item.url,
        onCancel: () => Navigator.pop(dialogContext),
        onSave: (url) => ref
              .read(bookmarksProvider.notifier)
              .updateBookmarkResult(item.copyWith(url: url)),
      ),
    ).then((result) {
      if (result == BookmarkUpdateResult.updated && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.browserUrlUpdated)));
      }
    });
  }

  void _showMoveDialog(BookmarkItem item, List<BookmarkItem> allItems) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      builder: (ctx) {
        return FractionallySizedBox(
          heightFactor: 0.75,
          child: BookmarkMoveSheet(
            item: item,
            allItems: allItems,
            onMove: (parentId) async {
              final movedItem = BookmarkItem(
                id: item.id,
                url: item.url,
                title: item.title,
                thumbnail: item.thumbnail,
                parentId: parentId,
                isFolder: item.isFolder,
                iconUrl: item.iconUrl,
                createdAt: item.createdAt,
                metadata: item.metadata,
              );
              await ref
                  .read(bookmarksProvider.notifier)
                  .updateBookmark(movedItem);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.browserMoved)));
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookmarksAsync = ref.watch(bookmarksProvider);
    final allItems = bookmarksAsync.asData?.value ?? const <BookmarkItem>[];

    return BookmarksScreenView(
      bookmarks: bookmarksAsync,
      currentFolderId: currentFolderId,
      isNestedFolder: folderStack.isNotEmpty,
      onBackFolder: _goBackFolder,
      onCreateFolder: _showCreateFolderDialog,
      onShowItemActions: (item) => _showBookmarkActionSheet(item, allItems),
      onBrowse: () {
        ref.read(tabIndexProvider.notifier).setIndex(0);
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
      onOpenItem: (item) {
        if (item.isFolder) {
          _enterFolder(item.id);
          return;
        }

        ref.read(tabIndexProvider.notifier).setIndex(0);
        final activeTabId = ref.read(activeTabIdProvider);

        if (activeTabId == null) {
          ref.read(tabsProvider.notifier).addTab(item.url);
        } else {
          ref.read(tabsProvider.notifier).updateUrl(activeTabId, item.url);
          final controller = ref
              .read(tabsProvider.notifier)
              .getController(activeTabId);
          if (controller != null) {
            controller.loadUrl(
              urlRequest: URLRequest(url: WebUri(item.url)),
            );
          }
        }
        Navigator.of(context).pop();
      },
    );
  }
}
