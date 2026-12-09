part of 'browser_screen.dart';

class BrowserAddressBarView extends StatelessWidget {
  const BrowserAddressBarView({
    required this.isStartPage,
    required this.isEditingUrl,
    required this.isAdBlockActiveForPage,
    required this.blockedCount,
    required this.tabCount,
    required this.displayTitle,
    required this.isLoading,
    required this.urlController,
    required this.onBack,
    required this.onHome,
    required this.onAddressTap,
    required this.onUrlChanged,
    required this.onSubmitted,
    required this.onEditingComplete,
    required this.onShowTabs,
    required this.onShowMenu,
    this.onShieldTap,
    super.key,
  });

  final bool isStartPage;
  final bool isEditingUrl;
  final bool isAdBlockActiveForPage;
  final int blockedCount;
  final int tabCount;
  final String displayTitle;
  final bool isLoading;
  final TextEditingController urlController;
  final VoidCallback onBack;
  final VoidCallback onHome;
  final VoidCallback onAddressTap;
  final ValueChanged<String> onUrlChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onEditingComplete;
  final VoidCallback onShowTabs;
  final VoidCallback onShowMenu;
  final VoidCallback? onShieldTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      color: colors.surface,
      padding: const EdgeInsets.only(left: 12, right: 12, top: 12, bottom: 8),
      child: Row(
        children: [
          if (!isStartPage)
            IconButton(
              padding: const EdgeInsets.all(12),
              tooltip: l10n.browserBackAction,
              icon: Icon(
                Icons.arrow_back_ios_new,
                color: colors.onSurfaceVariant,
                size: 22,
              ),
              onPressed: onBack,
            ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                children: [
                  if (!isStartPage) ...[
                    const SizedBox(width: 4),
                    Semantics(
                      button: true,
                      label: l10n.shieldsPanelTitle,
                      excludeSemantics: true,
                      child: InkWell(
                        key: const ValueKey('browser-shield-button'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: onShieldTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isAdBlockActiveForPage
                                    ? Icons.shield
                                    : Icons.shield_outlined,
                                color: isAdBlockActiveForPage
                                    ? VidKitColors.success
                                    : colors.onSurfaceVariant,
                                size: 16,
                              ),
                              if (isAdBlockActiveForPage &&
                                  blockedCount > 0) ...[
                                const SizedBox(width: 2),
                                Text(
                                  '$blockedCount',
                                  style: const TextStyle(
                                    color: VidKitColors.success,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                  ] else ...[
                    const SizedBox(width: 12),
                    Icon(
                      Icons.search,
                      color: colors.onSurfaceVariant,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Semantics(
                      container: true,
                      label: l10n.browserAddressBarLabel,
                      excludeSemantics: true,
                      textField: true,
                      child: isEditingUrl
                          ? TextField(
                              controller: urlController,
                              autofocus: true,
                              maxLines: 1,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 14,
                              ),
                              onChanged: onUrlChanged,
                              decoration: InputDecoration(
                                hintText: l10n.browserSearchHint,
                                hintStyle: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onSubmitted: onSubmitted,
                              onEditingComplete: onEditingComplete,
                            )
                          : InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: onAddressTap,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    isStartPage
                                        ? l10n.browserSearchHint
                                        : displayTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isStartPage
                                          ? colors.onSurfaceVariant
                                          : colors.onSurface,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  if (urlController.text.isNotEmpty)
                    IconButton(
                      key: const ValueKey('browser-address-clear'),
                      tooltip:
                          MaterialLocalizations.of(context).deleteButtonTooltip,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(
                        Icons.close,
                        color: colors.onSurfaceVariant,
                        size: 18,
                      ),
                      onPressed: () {
                        urlController.clear();
                        onUrlChanged('');
                        onAddressTap();
                      },
                    ),
                  if (isLoading)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            padding: const EdgeInsets.all(12),
            icon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: colors.onSurfaceVariant, width: 1.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$tabCount',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            tooltip: l10n.browserOpenTabsAction(tabCount),
            onPressed: onShowTabs,
          ),
          IconButton(
            padding: const EdgeInsets.all(12),
            tooltip: l10n.browserMenuAction,
            icon: Icon(Icons.menu, color: colors.onSurfaceVariant, size: 24),
            onPressed: onShowMenu,
          ),
        ],
      ),
    );
  }
}

class BrowserSuggestionsView extends StatelessWidget {
  const BrowserSuggestionsView({
    required this.suggestions,
    required this.onSelected,
    super.key,
  });

  final List<String> suggestions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: suggestions.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.browserSearchSuggestionsEmpty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            )
          : ListView.builder(
              itemCount: suggestions.length,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemBuilder: (context, index) {
                final suggestion = suggestions[index];
                return Semantics(
                  button: true,
                  label: l10n.browserSuggestionAction(suggestion),
                  excludeSemantics: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      minVerticalPadding: 12,
                      leading: Icon(
                        Icons.search,
                        color: colors.primary,
                        size: 20,
                      ),
                      title: Text(
                        suggestion,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      trailing: Icon(
                        Icons.north_west,
                        color: colors.onSurfaceVariant,
                        size: 16,
                      ),
                      onTap: () => onSelected(suggestion),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class BrowserMainMenuSheet extends StatelessWidget {
  const BrowserMainMenuSheet({
    required this.onHistory,
    required this.onAddBookmark,
    required this.onManageBookmarks,
    required this.onDownloadSettings,
    required this.onUserGuide,
    required this.onHelpAndLegal,
    super.key,
  });

  final VoidCallback onHistory;
  final VoidCallback onAddBookmark;
  final VoidCallback onManageBookmarks;
  final VoidCallback onDownloadSettings;
  final VoidCallback onUserGuide;
  final VoidCallback onHelpAndLegal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: Semantics(
            container: true,
            label: l10n.browserMenuAction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: UiSpacing.standard),
                _BrowserMenuTile(
                  icon: Icons.history,
                  label: l10n.browserHistoryAction,
                  onTap: onHistory,
                ),
                _BrowserMenuTile(
                  icon: Icons.star_border,
                  label: l10n.browserAddBookmarkAction,
                  onTap: onAddBookmark,
                ),
                _BrowserMenuTile(
                  icon: Icons.bookmark,
                  label: l10n.browserManageBookmarksAction,
                  onTap: onManageBookmarks,
                ),
                _BrowserMenuTile(
                  icon: Icons.settings,
                  label: l10n.browserDownloadStorageSettingsAction,
                  onTap: onDownloadSettings,
                ),
                _BrowserMenuTile(
                  icon: Icons.menu_book,
                  label: l10n.browserUserGuideAction,
                  onTap: onUserGuide,
                ),
                _BrowserMenuTile(
                  icon: Icons.help,
                  label: l10n.legalHelpAndLegal,
                  onTap: onHelpAndLegal,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrowserMenuTile extends StatelessWidget {
  const _BrowserMenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: colors.primary),
          title: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: colors.onSurface),
          ),
          trailing: Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
          onTap: onTap,
        ),
      ),
    );
  }
}

class BrowserLegalMenuSheet extends StatelessWidget {
  const BrowserLegalMenuSheet({
    required this.onCopyrightNotice,
    required this.onTermsOfService,
    required this.onPrivacyPolicy,
    super.key,
  });

  final VoidCallback onCopyrightNotice;
  final VoidCallback onTermsOfService;
  final VoidCallback onPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.large),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: Semantics(
            container: true,
            label: l10n.legalHelpAndLegal,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: UiSpacing.standard),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.legalHelpAndLegal,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: UiSpacing.standard),
                _BrowserLegalMenuTile(
                  icon: Icons.copyright,
                  iconColor: colors.tertiary,
                  label: l10n.legalCopyrightNoticeTitle,
                  onTap: onCopyrightNotice,
                ),
                const SizedBox(height: UiSpacing.compact),
                _BrowserLegalMenuTile(
                  icon: Icons.article,
                  iconColor: colors.primary,
                  label: l10n.legalTermsTitle,
                  onTap: onTermsOfService,
                ),
                const SizedBox(height: UiSpacing.compact),
                _BrowserLegalMenuTile(
                  icon: Icons.privacy_tip,
                  iconColor: colors.secondary,
                  label: l10n.legalPrivacyTitle,
                  onTap: onPrivacyPolicy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrowserLegalMenuTile extends StatelessWidget {
  const _BrowserLegalMenuTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.card),
          side: BorderSide(color: colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.related,
                vertical: UiSpacing.compact,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(UiRadius.control),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: UiSpacing.compact),
                  Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrowserBookmarkFolder {
  const BrowserBookmarkFolder({required this.id, required this.title});

  final String id;
  final String title;
}

class BrowserAddBookmarkSheet extends StatefulWidget {
  const BrowserAddBookmarkSheet({
    required this.initialTitle,
    required this.foldersState,
    required this.onRetryFolders,
    required this.onCancel,
    required this.onSave,
    super.key,
  });

  final String initialTitle;
  final AsyncValue<List<BrowserBookmarkFolder>> foldersState;
  final VoidCallback onRetryFolders;
  final VoidCallback onCancel;
  final Future<BookmarkAddResult> Function(String title, String? folderId)
  onSave;

  @override
  State<BrowserAddBookmarkSheet> createState() =>
      _BrowserAddBookmarkSheetState();
}

class _BrowserAddBookmarkSheetState extends State<BrowserAddBookmarkSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  String? _selectedFolderId;
  var _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (widget.foldersState.isLoading || widget.foldersState.hasError) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.onSave(
        _titleController.text.trim(),
        _selectedFolderId,
      );
      if (!mounted) return;
      if (result.status == BookmarkAddStatus.duplicate) {
        setState(() {
          _isSaving = false;
          _errorMessage = AppLocalizations.of(
            context,
          )!.browserBookmarkDuplicate;
        });
        return;
      }
      Navigator.of(context).pop(result);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = AppLocalizations.of(context)!.operationFailed;
      });
    }
  }

  @override
  void didUpdateWidget(covariant BrowserAddBookmarkSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final folders = widget.foldersState.asData?.value ?? const [];
    if (_selectedFolderId != null &&
        !folders.any((folder) => folder.id == _selectedFolderId)) {
      _selectedFolderId = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    final foldersState = widget.foldersState;
    final folders =
        foldersState.asData?.value ?? const <BrowserBookmarkFolder>[];
    return PopScope(
      canPop: !_isSaving,
      child: Material(
        color: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UiRadius.overlay),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              UiSpacing.section,
              UiSpacing.section,
              UiSpacing.section,
              UiSpacing.standard + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Semantics(
              container: true,
              label: l10n.browserAddBookmarkAction,
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.browserAddBookmarkAction,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    TextFormField(
                      controller: _titleController,
                      textInputAction: TextInputAction.done,
                      style: TextStyle(color: colors.onSurface),
                      decoration: InputDecoration(
                        labelText: l10n.browserBookmarkNameLabel,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.browserBookmarkNameRequired
                          : null,
                      onFieldSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    if (foldersState.isLoading)
                      InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.browserBookmarkFolderLabel,
                        ),
                        child: Row(
                          children: [
                            const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: UiSpacing.compact),
                            Text(l10n.browserBookmarksLoading),
                          ],
                        ),
                      )
                    else if (foldersState.hasError)
                      InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.browserBookmarkFolderLabel,
                          errorText: l10n.contentLoadFailed,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: _isSaving ? null : widget.onRetryFolders,
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.tabReloadAction),
                          ),
                        ),
                      )
                    else
                      DropdownButtonFormField<String?>(
                        initialValue: _selectedFolderId,
                        isExpanded: true,
                        itemHeight: null,
                        decoration: InputDecoration(
                          labelText: l10n.browserBookmarkFolderLabel,
                        ),
                        dropdownColor: colors.surfaceContainer,
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(l10n.browserBookmarkRootFolder),
                          ),
                          ...folders.map(
                            (folder) => DropdownMenuItem<String?>(
                              value: folder.id,
                              child: Text(
                                folder.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                setState(() => _selectedFolderId = value);
                              },
                      ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: UiSpacing.related),
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: colors.error),
                      ),
                    ],
                    const SizedBox(height: UiSpacing.section),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Wrap(
                        spacing: UiSpacing.compact,
                        runSpacing: UiSpacing.compact,
                        alignment: WrapAlignment.end,
                        children: [
                          TextButton(
                            onPressed: _isSaving ? null : widget.onCancel,
                            child: Text(l10n.actionCancel),
                          ),
                          FilledButton(
                            onPressed: _isSaving ? null : _save,
                            child: _isSaving
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.actionSave),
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
    );
  }
}

class BrowserDownloadOptionsSheet extends StatelessWidget {
  const BrowserDownloadOptionsSheet({
    required this.currentUrl,
    required this.detectedMedia,
    required this.onDetectedMedia,
    required this.onPasteLink,
    required this.onBatchGrabber,
    super.key,
  });

  final String currentUrl;
  final List<String> detectedMedia;
  final ValueChanged<String> onDetectedMedia;
  final VoidCallback onPasteLink;
  final VoidCallback onBatchGrabber;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final parsedUrl = Uri.tryParse(currentUrl);
    final currentHost = parsedUrl?.host;
    final subtitle = currentUrl.isEmpty
        ? l10n.browserChooseDownloadPrompt
        : currentHost != null && currentHost.isNotEmpty
        ? currentHost
        : currentUrl;

    return Material(
      color: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            UiSpacing.standard,
            UiSpacing.related,
            UiSpacing.standard,
            UiSpacing.section +
                UiSpacing.compact +
                MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              Text(
                l10n.browserDownloadOptionsTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: UiSpacing.compact),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: UiSpacing.section),
              if (detectedMedia.isNotEmpty) ...[
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: colors.primary, size: 18),
                    const SizedBox(width: UiSpacing.compact),
                    Expanded(
                      child: Text(
                        l10n.browserDetectedVideos(detectedMedia.length),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: UiSpacing.related),
                ...detectedMedia
                    .take(3)
                    .map(
                      (url) => _BrowserDetectedMediaTile(
                        url: url,
                        onTap: () => onDetectedMedia(url),
                      ),
                    ),
                Divider(
                  color: colors.outlineVariant,
                  height: UiSpacing.section,
                ),
              ],
              _BrowserDownloadOptionTile(
                icon: Icons.link,
                accent: colors.primary,
                title: l10n.pasteScreenTitle,
                subtitle: l10n.guidePasteSubtitle,
                onTap: onPasteLink,
              ),
              const SizedBox(height: UiSpacing.compact),
              _BrowserDownloadOptionTile(
                icon: Icons.grid_view,
                accent: colors.tertiary,
                title: l10n.browserBatchGrabberTitle,
                subtitle: l10n.browserBatchGrabberSubtitle,
                onTap: onBatchGrabber,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrowserDetectedMediaTile extends StatelessWidget {
  const _BrowserDetectedMediaTile({required this.url, required this.onTap});

  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = _browserDetectedMediaTitle(l10n, url);
    final host = Uri.tryParse(url)?.host;

    return Padding(
      padding: const EdgeInsets.only(bottom: UiSpacing.compact),
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.card),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(UiSpacing.related),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.video_file, color: colors.primary, size: 28),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (host != null && host.isNotEmpty)
                          Text(
                            host,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: UiSpacing.compact),
              Semantics(
                button: true,
                label: l10n.browserChooseQualityAction,
                excludeSemantics: true,
                child: FilledButton.tonal(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(l10n.browserChooseQualityAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrowserDownloadOptionTile extends StatelessWidget {
  const _BrowserDownloadOptionTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.card),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(UiSpacing.related),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(UiRadius.control),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(UiSpacing.compact),
                      child: Icon(icon, color: accent, size: 22),
                    ),
                  ),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: UiSpacing.compact),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: colors.onSurfaceVariant,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _browserDetectedMediaTitle(AppLocalizations l10n, String url) {
  final parsedUrl = Uri.tryParse(url);
  final host = parsedUrl?.host;
  final source = host == null || host.isEmpty
      ? l10n.browserUnknownSource
      : host;
  final pathSegments = parsedUrl?.pathSegments ?? const <String>[];
  final filename = pathSegments.isEmpty ? '' : pathSegments.last;
  return filename.isEmpty ? l10n.browserVideoFrom(source) : filename;
}

class BrowserToolsSection extends StatelessWidget {
  const BrowserToolsSection({
    required this.onBrowse,
    required this.onPasteLink,
    required this.onDownloadAudio,
    super.key,
  });

  final VoidCallback onBrowse;
  final VoidCallback onPasteLink;
  final VoidCallback onDownloadAudio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.browserToolsTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: UiSpacing.standard),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = isLargeText
                ? 1
                : constraints.maxWidth >= 320
                ? 3
                : 2;
            final cardWidth =
                (constraints.maxWidth - UiSpacing.related * (columns - 1)) /
                columns;
            final cards = [
              _BrowserToolCard(
                index: 0,
                title: l10n.guideBrowseTitle,
                subtitle: l10n.guideBrowseSubtitle,
                icon: Icons.public,
                onTap: onBrowse,
              ),
              _BrowserToolCard(
                index: 1,
                title: l10n.pasteScreenTitle,
                subtitle: l10n.guidePasteSubtitle,
                icon: Icons.content_paste,
                onTap: onPasteLink,
              ),
              _BrowserToolCard(
                index: 2,
                title: l10n.browserAudioDownloadTitle,
                subtitle: l10n.browserAudioDownloadSubtitle,
                icon: Icons.music_note,
                onTap: onDownloadAudio,
              ),
              _BrowserToolCard(
                index: 3,
                title: l10n.browserCompressVideoTitle,
                subtitle: l10n.browserCompressVideoSubtitle,
                icon: Icons.compress,
                comingSoonLabel: l10n.browserComingSoon,
              ),
            ];
            return Wrap(
              spacing: UiSpacing.related,
              runSpacing: UiSpacing.related,
              children: [
                for (final card in cards)
                  SizedBox(width: cardWidth, child: card),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _BrowserToolCard extends StatelessWidget {
  const _BrowserToolCard({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
    this.comingSoonLabel,
  });

  final int index;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final String? comingSoonLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isComingSoon = comingSoonLabel != null;

    return Semantics(
      button: !isComingSoon,
      enabled: !isComingSoon,
      label: title,
      value: comingSoonLabel,
      excludeSemantics: true,
      child: Material(
        key: ValueKey('browser-tool-$index'),
        color: VidKitColors.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.overlay),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isComingSoon ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: UiSpacing.related,
              vertical: UiSpacing.standard,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white, size: 24),
                    if (isComingSoon) ...[
                      const Spacer(),
                      Flexible(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: VidKitColors.pro,
                            borderRadius: BorderRadius.circular(
                              UiRadius.control,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: UiSpacing.compact,
                              vertical: 4,
                            ),
                            child: Text(
                              comingSoonLabel!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: VidKitColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: UiSpacing.related),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: VidKitColors.disabled,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BrowserQuickLinksSection extends StatelessWidget {
  const BrowserQuickLinksSection({required this.onOpenUrl, super.key});

  final ValueChanged<String> onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final links = [
      (
        name: 'Facebook',
        url: 'https://facebook.com',
        icon: Icons.facebook,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1877F2), Color(0xFF145CE6)],
          ),
        ),
      ),
      (
        name: 'TikTok',
        url: 'https://tiktok.com',
        icon: Icons.tiktok,
        decoration: const BoxDecoration(color: Colors.black),
      ),
      (
        name: 'Instagram',
        url: 'https://instagram.com',
        icon: Icons.camera_alt,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Color(0xFFF09433), Color(0xFFDC2743), Color(0xFFBC1888)],
          ),
        ),
      ),
      (
        name: 'X (Twitter)',
        url: 'https://twitter.com',
        icon: Icons.close,
        decoration: const BoxDecoration(color: Colors.black),
      ),
      (
        name: 'Vimeo',
        url: 'https://vimeo.com',
        icon: Icons.ondemand_video,
        decoration: const BoxDecoration(color: Color(0xFF1AB7EA)),
      ),
      (
        name: 'Dailymotion',
        url: 'https://dailymotion.com',
        icon: Icons.play_circle_filled,
        decoration: const BoxDecoration(color: Color(0xFF0066DC)),
      ),
      (
        name: 'Threads',
        url: 'https://threads.net',
        icon: Icons.alternate_email,
        decoration: const BoxDecoration(color: Colors.black),
      ),
      (
        name: 'Tubidy',
        url: 'https://tubidy.mobi',
        icon: Icons.music_note,
        decoration: const BoxDecoration(color: Color(0xFFE5484D)),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.browserQuickLinksTitle,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 16,
            crossAxisSpacing: 12,
            childAspectRatio: 0.75, // Adjust for tile + text
          ),
          itemCount: links.length,
          itemBuilder: (context, index) {
            final link = links[index];
            return Semantics(
              button: true,
              label: link.name,
              child: GestureDetector(
                key: ValueKey('browser-quick-link-${link.name}'),
                onTap: () => onOpenUrl(link.url),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: link.decoration.copyWith(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          link.icon,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      link.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class BrowserProtectionStatus extends StatelessWidget {
  const BrowserProtectionStatus({
    required this.isEnabled,
    required this.blockedCount,
    this.onTap,
    super.key,
  });

  final bool isEnabled;
  final int blockedCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final statusColor = isEnabled
        ? VidKitColors.success
        : colors.onSurfaceVariant;

    final row = Row(
      children: [
        Icon(
          isEnabled ? Icons.shield : Icons.shield_outlined,
          size: 15,
          color: statusColor,
        ),
        const SizedBox(width: UiSpacing.compact),
        Expanded(
          child: Text(
            '${l10n.browserAdblockTitle} · $blockedCount',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
            ),
          ),
        ),
        if (onTap != null)
          Icon(
            Icons.tune_rounded,
            size: 15,
            color: colors.onSurfaceVariant,
          ),
      ],
    );

    return Semantics(
      container: true,
      button: onTap != null,
      label: '${l10n.browserAdblockTitle}: ${l10n.browserAdblockDesc}',
      child: onTap == null
          ? row
          : InkWell(
              key: const ValueKey('browser-start-shield-status'),
              borderRadius: BorderRadius.circular(UiRadius.control),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: row,
              ),
            ),
    );
  }
}

class BrowserProBanner extends StatelessWidget {
  const BrowserProBanner({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      label: l10n.settingsUpgradeProTitle,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(UiRadius.overlay),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [VidKitColors.pro, VidKitColors.proDark],
            ),
            borderRadius: BorderRadius.circular(UiRadius.overlay),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(UiSpacing.standard),
              child: Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_outlined,
                    color: VidKitColors.ink,
                    size: 28,
                  ),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsUpgradeProTitle,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: VidKitColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.settingsUpgradeProDescription,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: VidKitColors.ink),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward, color: VidKitColors.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrowserTabManagerSheetView extends StatelessWidget {
  const BrowserTabManagerSheetView({
    required this.tabs,
    required this.activeTabId,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onAddTab,
    super.key,
  });

  final List<TabInstance> tabs;
  final String? activeTabId;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final VoidCallback onAddTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final sheetHeight = (MediaQuery.sizeOf(context).height * 0.72)
        .clamp(280.0, 560.0)
        .toDouble();

    return SizedBox(
      height: sheetHeight,
      child: ColoredBox(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  UiSpacing.standard,
                  UiSpacing.related,
                  UiSpacing.compact,
                  UiSpacing.compact,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.browserTabsTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onAddTab,
                      tooltip: l10n.browserAddTabAction,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(Icons.add, color: colors.primary),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.outlineVariant),
              Expanded(
                child: tabs.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(UiSpacing.section),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.tab_unselected_rounded,
                                size: 48,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: UiSpacing.related),
                              Text(
                                l10n.browserNoOpenTabs,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          vertical: UiSpacing.compact,
                        ),
                        itemCount: tabs.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          indent: UiSpacing.standard,
                          endIndent: UiSpacing.standard,
                          color: colors.outlineVariant,
                        ),
                        itemBuilder: (context, index) {
                          final tab = tabs[index];
                          final isActive = tab.id == activeTabId;
                          final title = tab.isSuspended
                              ? l10n.tabSuspendedTitle
                              : tab.displayTitle;
                          return Material(
                            color: Colors.transparent,
                            child: Semantics(
                              button: true,
                              selected: isActive,
                              label: title,
                              child: ListTile(
                                selected: isActive,
                                selectedTileColor: colors.primaryContainer,
                                leading: Icon(
                                  tab.isSuspended
                                      ? Icons.pause_circle_outline_rounded
                                      : Icons.language_rounded,
                                  color: isActive
                                      ? colors.onPrimaryContainer
                                      : colors.onSurfaceVariant,
                                ),
                                title: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: isActive
                                        ? colors.onPrimaryContainer
                                        : colors.onSurface,
                                    fontWeight: isActive
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                                subtitle: Text(
                                  tab.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isActive
                                        ? colors.onPrimaryContainer.withValues(
                                            alpha: 0.75,
                                          )
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                                trailing: tabs.length > 1
                                    ? IconButton(
                                        onPressed: () => onCloseTab(tab.id),
                                        tooltip: l10n.browserCloseTabAction,
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        icon: Icon(
                                          Icons.close,
                                          color: isActive
                                              ? colors.onPrimaryContainer
                                              : colors.onSurfaceVariant,
                                        ),
                                      )
                                    : null,
                                onTap: () => onSelectTab(tab.id),
                              ),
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
  }
}

class BrowserTabStripView extends StatelessWidget {
  const BrowserTabStripView({
    required this.tabs,
    required this.activeTabId,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onAddTab,
    super.key,
  });

  final List<TabInstance> tabs;
  final String? activeTabId;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final VoidCallback onAddTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: colors.surfaceContainer,
      height: 58,
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final isActive = tab.id == activeTabId;
                final label = tab.isSuspended
                    ? l10n.tabSuspendedTitle
                    : tab.displayTitle;
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Semantics(
                    button: true,
                    selected: isActive,
                    label: label,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onSelectTab(tab.id),
                        borderRadius: BorderRadius.circular(UiRadius.card),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          constraints: const BoxConstraints(minHeight: 50),
                          padding: const EdgeInsets.only(
                            left: UiSpacing.related,
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: isActive
                                ? colors.primaryContainer
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(UiRadius.card),
                            border: Border.all(
                              color: isActive
                                  ? colors.primary
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (tab.isSuspended) ...[
                                Icon(
                                  Icons.pause_circle_outline_rounded,
                                  size: 14,
                                  color: isActive
                                      ? colors.onPrimaryContainer
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: isActive
                                        ? colors.onPrimaryContainer
                                        : colors.onSurfaceVariant,
                                    fontWeight: isActive
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                onPressed: () => onCloseTab(tab.id),
                                tooltip: l10n.browserCloseTabAction,
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                iconSize: 16,
                                icon: Icon(
                                  Icons.close,
                                  color: isActive
                                      ? colors.onPrimaryContainer
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          IconButton(
            onPressed: onAddTab,
            tooltip: l10n.browserAddTabAction,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.add, color: colors.primary, size: 24),
          ),
        ],
      ),
    );
  }
}

class DetectedMediaDownloadButton extends StatelessWidget {
  const DetectedMediaDownloadButton({
    required this.onPressed,
    this.count = 1,
    super.key,
  });

  final VoidCallback onPressed;
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.browserDetectedMediaAction;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24, right: 8),
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: FloatingActionButton(
          onPressed: onPressed,
          tooltip: label,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 4,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              const Icon(Icons.download_rounded, size: 28),
              if (count > 0)
                Positioned(
                  top: -10,
                  right: -12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.error,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.surface, width: 1.5),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Center(
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: TextStyle(
                          color: colors.onError,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class BrowserUserGuideSheet extends StatelessWidget {
  const BrowserUserGuideSheet({this.scrollController, super.key});

  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      container: true,
      label: l10n.browserUserGuideAction,
      child: Material(
        key: const Key('browser-user-guide-surface'),
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UiRadius.overlay),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              UiSpacing.section,
              UiSpacing.related,
              UiSpacing.section,
              UiSpacing.section,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Row(
                  children: [
                    Icon(Icons.menu_book, color: colors.primary),
                    const SizedBox(width: UiSpacing.compact),
                    Expanded(
                      child: Text(
                        l10n.browserUserGuideAction,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: UiSpacing.compact),
                Text(
                  l10n.browserUserGuideSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: UiSpacing.standard),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: colors.primary,
                          collapsedIconColor: colors.onSurfaceVariant,
                          leading: Icon(Icons.shield, color: colors.primary),
                          title: Text(
                            l10n.browserAdblockTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: UiSpacing.standard,
                                vertical: UiSpacing.compact,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _BrowserGuideItem(
                                    title: l10n.browserGuideAdBlockGlobalTitle,
                                    description: l10n
                                        .browserGuideAdBlockGlobalDescription,
                                  ),
                                  _BrowserGuideItem(
                                    title: l10n.browserGuideAdBlockStatusTitle,
                                    description: l10n
                                        .browserGuideAdBlockStatusDescription,
                                    addBottomSpacing: false,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(color: colors.outlineVariant),
                      Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: colors.secondary,
                          collapsedIconColor: colors.onSurfaceVariant,
                          leading: Icon(Icons.lock, color: colors.secondary),
                          title: Text(
                            l10n.vaultTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: UiSpacing.standard,
                                vertical: UiSpacing.compact,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _BrowserGuideItem(
                                    title: l10n.browserGuideVaultStorageTitle,
                                    description: l10n
                                        .browserGuideVaultStorageDescription,
                                  ),
                                  _BrowserGuideItem(
                                    title: l10n.browserGuideVaultDecoyTitle,
                                    description:
                                        l10n.filesVaultDecoyDescription,
                                    addBottomSpacing: false,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(color: colors.outlineVariant),
                      const BrowserDownloadGuideSection(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BrowserDownloadGuideSection extends StatelessWidget {
  const BrowserDownloadGuideSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        iconColor: colors.primary,
        collapsedIconColor: colors.onSurfaceVariant,
        leading: Icon(Icons.download, color: colors.primary),
        title: Text(
          l10n.guideBrowseTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: UiSpacing.standard,
              vertical: UiSpacing.compact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BrowserGuideItem(
                  title: l10n.guideBrowseStep1Title,
                  description: l10n.guideBrowseStep1Description,
                ),
                _BrowserGuideItem(
                  title: l10n.guideBrowseStep2Title,
                  description: l10n.guideBrowseStep2Description,
                ),
                _BrowserGuideItem(
                  title: l10n.guideBrowseStep3Title,
                  description: l10n.guideBrowseStep3Description,
                ),
                Divider(
                  color: colors.outlineVariant,
                  height: UiSpacing.section,
                ),
                Text(
                  l10n.guidePasteTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: UiSpacing.compact),
                Text(
                  l10n.guidePasteSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: UiSpacing.related),
                _BrowserGuideItem(
                  title: l10n.guidePasteStep1Title,
                  description: l10n.guidePasteStep1Description,
                ),
                _BrowserGuideItem(
                  title: l10n.guidePasteStep2Title,
                  description: l10n.guidePasteStep2Description,
                ),
                Divider(
                  color: colors.outlineVariant,
                  height: UiSpacing.section,
                ),
                _BrowserGuideItem(
                  title: l10n.browserGuideQueueTitle,
                  description: l10n.browserGuideQueueDescription,
                  addBottomSpacing: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrowserGuideItem extends StatelessWidget {
  const _BrowserGuideItem({
    required this.title,
    required this.description,
    this.addBottomSpacing = true,
  });

  final String title;
  final String description;
  final bool addBottomSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: addBottomSpacing ? UiSpacing.related : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: UiSpacing.compact),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen>
    with WidgetsBindingObserver {
  ProviderSubscription<SubscriptionState>? _subscriptionSubscription;
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  bool _isBannerLoading = false;
  int _batchScanGeneration = 0;
  late final AdService _adService;
  bool _isEditingUrl = false;

  final TextEditingController _urlController = TextEditingController();
  final SuggestionService _suggestionService = SuggestionService();
  List<String> _suggestions = [];
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _adService = ref.read(adServiceProvider);
    _adService.addAdAuthorizationListener(_handleAdAuthorizationChanged);
    _subscriptionSubscription = ref.listenManual<SubscriptionState>(
      subscriptionProvider,
      (previous, next) {
        final previouslyShowedAds =
            previous != null && FeatureGate.showBannerAds(previous);
        final shouldShowAds = FeatureGate.showBannerAds(next);
        if (previouslyShowedAds == shouldShowAds) return;
        if (shouldShowAds) {
          _loadBannerAd();
        } else {
          _releaseBannerAd();
        }
      },
    );
    _loadBannerAd();
  }

  Future<void> _loadBannerAd() async {
    if (_isBannerLoading ||
        !FeatureGate.showBannerAds(ref.read(subscriptionProvider))) {
      return;
    }

    _isBannerLoading = true;
    final started = await _adService.loadBannerAd(
      owner: this,
      adSize: AdSize.banner,
      onAdLoaded: (ad, generation) {
        _isBannerLoading = false;
        if (!mounted ||
            !_adService.isAdGenerationAuthorized(generation) ||
            !FeatureGate.showBannerAds(ref.read(subscriptionProvider))) {
          _adService.releaseBannerAd(ad);
          return;
        }
        final previousBanner = _bannerAd;
        setState(() {
          _bannerAd = ad;
          _isBannerAdLoaded = true;
        });
        if (previousBanner != null) {
          _adService.releaseBannerAd(previousBanner);
        }
      },
      onAdFailedToLoad: (ad, error) {
        _isBannerLoading = false;
        debugPrint('Browser banner ad failed to load: $error');
      },
    );
    if (!started) _isBannerLoading = false;
  }

  void _releaseBannerAd({bool notify = true}) {
    final banner = _bannerAd;
    _bannerAd = null;
    _isBannerAdLoaded = false;
    if (banner != null) _adService.releaseBannerAd(banner);
    if (notify && mounted) setState(() {});
  }

  void _handleAdAuthorizationChanged() {
    final keepInFlightLoad = _adService.adsMayBeRequested && _isBannerLoading;
    _bannerAd = null;
    _isBannerAdLoaded = false;
    _isBannerLoading = keepInFlightLoad;
    if (!mounted) return;
    setState(() {});
    if (_adService.adsMayBeRequested && !keepInFlightLoad) {
      _loadBannerAd();
    }
  }

  @override
  void dispose() {
    _batchScanGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    _subscriptionSubscription?.close();
    _adService.removeAdAuthorizationListener(_handleAdAuthorizationChanged);
    _releaseBannerAd(notify: false);
    _urlController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onUrlChanged(String val) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchSuggestions(val);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    if (query.isEmpty) {
      if (mounted) {
        setState(() {
          _suggestions = [];
        });
      }
      return;
    }
    final results = await _suggestionService.getSuggestions(query);
    if (mounted && _isEditingUrl) {
      setState(() {
        _suggestions = results;
      });
    }
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    ref.read(tabsProvider.notifier).suspendBackgroundTabs();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ref.watch(tabsProvider);
    final activeTabId = ref.watch(activeTabIdProvider);
    final subscription = ref.watch(subscriptionProvider);
    final canMultiTab = FeatureGate.canUseMultiTab(subscription);
    final showBannerAds = FeatureGate.showBannerAds(subscription);
    final colors = Theme.of(context).colorScheme;

    // Get active tab
    final activeTab = activeTabId != null
        ? tabs.firstWhere((t) => t.id == activeTabId, orElse: () => tabs.first)
        : tabs.firstOrNull;

    final detectedMediaByTab = ref.watch(detectedMediaProvider);
    final detectedMedia = detectedMediaByTab[activeTab?.id] ?? const <String>[];
    final isAdBlockEnabled = ref.watch(adBlockerEnabledProvider);
    final blockedCount = math.max(
      ref.watch(totalBlockedCountProvider),
      tabs.fold<int>(0, (total, tab) => total + tab.blockedCount),
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Address Bar & Header
            _buildAddressBar(activeTab, tabs),

            // Tab Bar
            if (canMultiTab && tabs.length > 1) _buildTabBar(tabs, activeTabId),

            // WebView Content
            Expanded(
              child: Stack(
                children: [
                  // 1. Base content (IndexedStack of retained WebViews or Home Page)
                  if (tabs.isEmpty)
                    _buildEmptyState(
                      activeTab: activeTab,
                      showBannerAds: showBannerAds,
                      isAdBlockEnabled: isAdBlockEnabled,
                      blockedCount: blockedCount,
                      showProBanner: !subscription.isPro,
                    )
                  else
                    IndexedStack(
                      index: tabs
                          .indexWhere((t) => t.id == activeTabId)
                          .clamp(0, tabs.length - 1),
                      children: [
                        for (final tab in tabs)
                          tab.url == 'homepage' ||
                                  tab.url == 'about:blank' ||
                                  tab.url.isEmpty
                              ? (tab.id == activeTabId
                                    ? _buildEmptyState(
                                        activeTab: activeTab,
                                        showBannerAds: showBannerAds,
                                        isAdBlockEnabled: isAdBlockEnabled,
                                        blockedCount: blockedCount,
                                        showProBanner: !subscription.isPro,
                                      )
                                    : const SizedBox.shrink())
                              : BrowserView(
                                  key: ValueKey(tab.id),
                                  tabId: tab.id,
                                  initialUrl: tab.url,
                                ),
                      ],
                    ),

                  // 2. Suggestions overlay
                  if (_isEditingUrl)
                    Positioned.fill(child: _buildSuggestionsList()),
                ],
              ),
            ),
          ],
        ),
      ),
      // Floating download button when video(s) detected (matching competitor's layout)
      floatingActionButton: Builder(
        builder: (context) {
          // Unused variables removed for clean FAB design

          return detectedMedia.isNotEmpty
              ? DetectedMediaDownloadButton(
                  count: detectedMedia.length,
                  onPressed: _showDownloadOptions,
                )
              : const SizedBox.shrink();
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildAddressBar(TabInstance? activeTab, List<TabInstance> tabs) {
    final isStartPage =
        activeTab == null ||
        activeTab.url == 'homepage' ||
        activeTab.url == 'about:blank' ||
        activeTab.url.isEmpty;
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final host = activeTab != null
        ? Uri.tryParse(activeTab.url)?.host.toLowerCase() ?? ''
        : '';
    final isAdBlockActiveForPage =
        isAdBlockGloballyEnabled &&
        host.isNotEmpty &&
        !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrowserAddressBarView(
          isStartPage: isStartPage,
          isEditingUrl: _isEditingUrl,
          isAdBlockActiveForPage: isAdBlockActiveForPage,
          blockedCount: activeTab?.blockedCount ?? 0,
          tabCount: tabs.length,
          displayTitle: activeTab?.displayTitle ?? '',
          isLoading: activeTab?.isLoading ?? false,
          urlController: _urlController,
          onBack: () {
            final controller = ref
                .read(tabsProvider.notifier)
                .getController(activeTab!.id);
            controller?.goBack();
          },
          onHome: () => _navigateToUrl('about:blank'),
          onAddressTap: () {
            setState(() {
              _isEditingUrl = true;
              _urlController.text = isStartPage ? '' : activeTab.url;
              _urlController.selection = TextSelection(
                baseOffset: 0,
                extentOffset: _urlController.text.length,
              );
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || !_isEditingUrl || _urlController.text.isEmpty) {
                return;
              }
              _urlController.selection = TextSelection(
                baseOffset: 0,
                extentOffset: _urlController.text.length,
              );
            });
            _fetchSuggestions(_urlController.text);
          },
          onUrlChanged: _onUrlChanged,
          onSubmitted: _navigateToUrl,
          onEditingComplete: () => setState(() => _isEditingUrl = false),
          onShowTabs: _showTabManager,
          onShowMenu: _showMainMenu,
          onShieldTap: () => _showShieldsPanel(activeTab),
        ),
        const RunningDownloadsProgressBar(),
      ],
    );
  }

  void _showTabManager() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, child) {
          final tabs = ref.watch(tabsProvider);
          final activeTabId = ref.watch(activeTabIdProvider);
          return BrowserTabManagerSheetView(
            tabs: tabs,
            activeTabId: activeTabId,
            onSelectTab: (tabId) {
              _switchTab(tabId);
              Navigator.of(sheetContext).pop();
            },
            onCloseTab: _closeTab,
            onAddTab: () {
              _addNewTab();
              Navigator.of(sheetContext).pop();
            },
          );
        },
      ),
    );
  }

  Widget _buildTabBar(List<TabInstance> tabs, String? activeTabId) {
    return BrowserTabStripView(
      tabs: tabs,
      activeTabId: activeTabId,
      onSelectTab: _switchTab,
      onCloseTab: _closeTab,
      onAddTab: _addNewTab,
    );
  }

  Widget _buildEmptyState({
    required TabInstance? activeTab,
    required bool showBannerAds,
    required bool isAdBlockEnabled,
    required int blockedCount,
    required bool showProBanner,
  }) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(UiSpacing.content),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BrowserProtectionStatus(
              isEnabled: isAdBlockEnabled,
              blockedCount: blockedCount,
              onTap: () => _showShieldsPanel(activeTab),
            ),
            const SizedBox(height: UiSpacing.section),
            BrowserQuickLinksSection(onOpenUrl: _navigateToUrl),

            const SizedBox(height: UiSpacing.spacious),

            BrowserToolsSection(
              onBrowse: () {
                setState(() {
                  _isEditingUrl = true;
                });
              },
              onPasteLink: () => Navigator.of(
                context,
                rootNavigator: true,
              ).pushNamed('/paste-download'),
              onDownloadAudio: () => Navigator.of(
                context,
                rootNavigator: true,
              ).pushNamed(
                '/paste-download',
                arguments: const <String, dynamic>{'preferAudio': true},
              ),
            ),

            if (showProBanner) ...[
              const SizedBox(height: UiSpacing.spacious),
              BrowserProBanner(
                onTap: () => Navigator.of(
                  context,
                  rootNavigator: true,
                ).pushNamed('/subscription'),
              ),
            ],

            if (showBannerAds && _isBannerAdLoaded && _bannerAd != null) ...[
              const SizedBox(height: 48),
              Center(
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  // Navigation methods
  void _navigateToUrl(String url) {
    final activeTabId = ref.read(activeTabIdProvider);
    final trimmed = url.trim();

    if (trimmed == 'about:blank') {
      if (activeTabId != null) {
        ref.read(tabsProvider.notifier).updateUrl(activeTabId, 'about:blank');
        ref.read(tabsProvider.notifier).updateTitle(activeTabId, 'New Tab');
        ref.read(tabsProvider.notifier).setLoading(activeTabId, false);

        final controller = ref
            .read(tabsProvider.notifier)
            .getController(activeTabId);
        if (controller != null) {
          controller.loadUrl(
            urlRequest: URLRequest(url: WebUri('about:blank')),
          );
        }
      } else {
        ref.read(tabsProvider.notifier).addTab('about:blank');
      }
      setState(() => _isEditingUrl = false);
      return;
    }

    var normalized = _normalizeUrl(url);
    final uri = Uri.tryParse(normalized);
    if (uri == null || !NetworkDestinationPolicy.isSyntacticallyAllowed(uri)) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n?.operationFailed ?? 'Invalid URL')),
        );
      }
      setState(() => _isEditingUrl = false);
      return;
    }

    if (LegalComplianceService.instance.shouldBlockNavigation(normalized)) {
      if (mounted) {
        LegalComplianceService.instance.showYouTubeBlockedDialog(context);
      }
      setState(() => _isEditingUrl = false);
      return;
    }

    final targetHost = uri.host.toLowerCase();
    final isShieldActive =
        ref.read(adBlockerEnabledProvider) &&
        targetHost.isNotEmpty &&
        !_isAdBlockDisabledForHost(
          targetHost,
          ref.read(adBlockDisabledDomainsProvider),
        );
    if (isShieldActive && ref.read(trackingParamStripProvider)) {
      final cleaned = AdBlockManager.stripTrackingParamsWithCount(normalized);
      if (cleaned.strippedCount > 0 && cleaned.url != normalized) {
        normalized = cleaned.url;
        ref
            .read(totalBlockedCountProvider.notifier)
            .increment(cleaned.strippedCount);
      }
    }

    if (activeTabId != null) {
      ref.read(tabsProvider.notifier).updateUrl(activeTabId, normalized);
      ref.read(tabsProvider.notifier).setLoading(activeTabId, true);

      // Load the URL using the active tab webview controller
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(activeTabId);
      if (controller != null) {
        controller.loadUrl(urlRequest: URLRequest(url: WebUri(normalized)));
      }
    } else {
      ref.read(tabsProvider.notifier).addTab(normalized);
    }
    setState(() => _isEditingUrl = false);
  }

  String _normalizeUrl(String input) {
    input = input.trim();
    if (input.isEmpty) return 'https://www.google.com';
    if (input == 'about:blank') return 'about:blank';

    final lower = input.toLowerCase();
    if (lower.startsWith('http://')) {
      return 'https://${input.substring(7)}';
    }
    if (lower.startsWith('https://') ||
        lower.contains('://') ||
        lower.startsWith('javascript:') ||
        lower.startsWith('data:') ||
        lower.startsWith('file:')) {
      return input;
    }

    if (!input.contains(' ') &&
        RegExp(
          r'^(?:[a-zA-Z0-9-]+\.)+[a-zA-Z]{2,63}(?:[:/?#].*)?$',
        ).hasMatch(input)) {
      return 'https://$input';
    }

    // Otherwise search on Google
    return 'https://www.google.com/search?q=${Uri.encodeComponent(input)}';
  }

  void _addNewTab() {
    ref.read(tabsProvider.notifier).addTab('about:blank');
  }

  void _closeTab(String tabId) {
    final tabs = ref.read(tabsProvider);
    if (tabs.length <= 1) return; // Don't close last tab

    ref.read(tabsProvider.notifier).closeTab(tabId);
  }

  void _switchTab(String tabId) {
    ref.read(tabsProvider.notifier).setActiveTab(tabId);
    // Sync webview controller when switching tabs
    final controller = ref.read(tabsProvider.notifier).getController(tabId);
    ref.read(webViewControllerProvider.notifier).setController(controller);
  }

  Widget _buildSuggestionsList() {
    return BrowserSuggestionsView(
      suggestions: _suggestions,
      onSelected: (suggestion) {
        _urlController.text = suggestion;
        _navigateToUrl(suggestion);
      },
    );
  }

  void _showDownloadOptions() {
    final activeTabId = ref.read(activeTabIdProvider);
    final tabs = ref.read(tabsProvider);
    final activeTab = activeTabId != null
        ? tabs.firstWhere((t) => t.id == activeTabId, orElse: () => tabs.first)
        : tabs.firstOrNull;
    final detectedMedia = activeTabId == null
        ? const <String>[]
        : ref.read(detectedMediaProvider)[activeTabId] ?? const <String>[];
    final currentUrl = activeTab?.url ?? '';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => BrowserDownloadOptionsSheet(
        currentUrl: currentUrl,
        detectedMedia: detectedMedia,
        onDetectedMedia: (url) {
          final title = _browserDetectedMediaTitle(
            AppLocalizations.of(context)!,
            url,
          );
          Navigator.pop(sheetContext);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            unawaited(_showQualityPickerForDetected(context, url, title));
          });
        },
        onPasteLink: () {
          Navigator.pop(sheetContext);
          Navigator.of(
            context,
            rootNavigator: true,
          ).pushNamed('/paste-download');
        },
        onBatchGrabber: () {
          Navigator.pop(sheetContext);
          _showBatchGrabber();
        },
      ),
    );
  }

  Future<void> _showBatchGrabber() async {
    final activeTabId = ref.read(activeTabIdProvider);
    final tabs = ref.read(tabsProvider);
    final activeTab = activeTabId == null || tabs.isEmpty
        ? null
        : tabs.firstWhere(
            (tab) => tab.id == activeTabId,
            orElse: () => tabs.first,
          );
    final pageUrl = activeTab?.url ?? '';
    final generation = ++_batchScanGeneration;
    final controller = activeTabId == null
        ? null
        : ref.read(tabsProvider.notifier).getController(activeTabId);
    if (controller == null) {
      _showBatchScanError();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.browserBatchScanning),
        backgroundColor: Theme.of(context).colorScheme.tertiary,
      ),
    );
    List<MediaItem> items;
    try {
      items = await BatchGrabber.scanPage(controller);
    } catch (_) {
      if (mounted && generation == _batchScanGeneration) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showBatchScanError();
      }
      return;
    }
    if (mounted && generation == _batchScanGeneration) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
    final currentTabId = ref.read(activeTabIdProvider);
    final currentTabs = ref.read(tabsProvider);
    final currentTab = currentTabId == null || currentTabs.isEmpty
        ? null
        : currentTabs.firstWhere(
            (tab) => tab.id == currentTabId,
            orElse: () => currentTabs.first,
          );
    if (!mounted ||
        generation != _batchScanGeneration ||
        currentTabId != activeTabId ||
        currentTab?.url != pageUrl) {
      if (mounted && generation == _batchScanGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.batchScanStale)),
        );
      }
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      builder: (_) => BatchDownloadSheet(
        items: items,
        sourcePageLabel: pageUrl,
        onRescan: () {
          Navigator.of(context).pop();
          _showBatchGrabber();
        },
        onViewProgress: () => ref.read(tabIndexProvider.notifier).setIndex(1),
        onDownload: (selected) => _queueBatchDownloads(
          selected,
          sourcePageUrl: pageUrl,
          sourceTabId: activeTabId,
        ),
      ),
    );
  }

  void _showBatchScanError() {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.batchScanError),
              const SizedBox(height: UiSpacing.standard),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: Text(l10n.batchScanClose),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _showBatchGrabber();
                    },
                    child: Text(l10n.batchScanRetry),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<BatchQueueResult> _queueBatchDownloads(
    List<MediaItem> selected, {
    required String sourcePageUrl,
    required String? sourceTabId,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    // The awaiting sheet owns preparation errors and retry, so every queue
    // attempt stays inside its single-flight and accepted-result boundary.
    final consentOk = await LegalComplianceService.instance
        .checkAndShowCopyrightConsent(context);
    if (!consentOk || !mounted) {
      return const BatchQueueResult(
        accepted: [],
        failures: [],
        cancelled: true,
      );
    }

    try {
      await DownloadNotificationPermissionPrompt.prepareForDownload(
        context,
        ref,
      );
    } catch (_) {
      // Optional notification preparation failure never blocks download
    }
    if (!mounted) {
      return const BatchQueueResult(
        accepted: [],
        failures: [],
        cancelled: true,
      );
    }

    final coordinator = BatchDownloadCoordinator(
      addTask: ref.read(downloadsListProvider.notifier).add,
      nextTaskId: TaskIdGenerator.generateId,
      resolveReplayHeaders: (item) async {
        final replayContext = sourceTabId == null
            ? null
            : ref.read(detectedMediaReplayProvider)[sourceTabId]?[item.url];
        return ref
            .read(browserCookieServiceProvider)
            .buildReplayHeaders(
              mediaUrl: item.url,
              pageUrl: replayContext?.pageUrl.isNotEmpty == true
                  ? replayContext!.pageUrl
                  : sourcePageUrl,
              capturedHeaders: replayContext?.requestHeaders,
            );
      },
    );
    final result = await coordinator.queue(selected);
    if (result.failures.isNotEmpty && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.downloadsFailed)));
    }
    return result;
  }

  Future<void> _showQualityPickerForDetected(
    BuildContext context,
    String url,
    String defaultTitle,
  ) async {
    final activeTabId = ref.read(activeTabIdProvider);
    final tabs = ref.read(tabsProvider);
    final activeTab = activeTabId == null || tabs.isEmpty
        ? null
        : tabs.firstWhere(
            (tab) => tab.id == activeTabId,
            orElse: () => tabs.first,
          );
    final replayContext = activeTabId == null
        ? null
        : ref.read(detectedMediaReplayProvider)[activeTabId]?[url];
    final pageUrl = replayContext?.pageUrl.isNotEmpty == true
        ? replayContext!.pageUrl
        : activeTab?.url ?? '';
    final replayHeaders = await ref
        .read(browserCookieServiceProvider)
        .buildReplayHeaders(
          mediaUrl: url,
          pageUrl: pageUrl,
          capturedHeaders: replayContext?.requestHeaders,
        );
    if (!mounted || !context.mounted) return;
    // Cookie retrieval crosses an async platform boundary. Do not surface a
    // picker for a tab that is no longer active by the time it completes.
    if (activeTabId != null && ref.read(activeTabIdProvider) != activeTabId) {
      return;
    }

    final decodedQuality = DetectedMediaReplayContext.qualityFromDimensions(
      replayContext?.videoWidth,
      replayContext?.videoHeight,
    );
    final hint = FeatureGate.inferQualityFromUrl(url);
    final baseFormat = ExtractFormat(
      url: url,
      ext: PasteLinkController.extensionFor(url),
      quality: decodedQuality ?? hint,
      isAuthoritative: decodedQuality != null,
      displayHint: decodedQuality ?? hint,
      size: null,
      replayHeaders: replayHeaders,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E293B)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: QualityPickerSheet(
          formats: [baseFormat],
          videoTitle: defaultTitle,
          siteName: Uri.tryParse(url)?.host ?? 'Web',
        ),
      ),
    );
  }

  void _showAddBookmarkSheet() async {
    final activeTabId = ref.read(activeTabIdProvider);
    if (activeTabId == null) return;
    final tabs = ref.read(tabsProvider);
    final activeTab = tabs.where((tab) => tab.id == activeTabId).firstOrNull;
    if (activeTab == null) return;
    final l10n = AppLocalizations.of(context)!;
    final currentUrl = activeTab.url.trim();
    if (currentUrl.isEmpty ||
        currentUrl == 'about:blank' ||
        currentUrl == 'homepage') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.browserStartPageBookmarkBlocked)),
      );
      return;
    }

    final result = await showModalBottomSheet<BookmarkAddResult>(
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      isScrollControlled: true,
      builder: (sheetContext) => Consumer(
        builder: (context, sheetRef, child) {
          final bookmarksAsync = sheetRef.watch(bookmarksProvider);
          final foldersState = bookmarksAsync.when(
            loading: () => const AsyncLoading<List<BrowserBookmarkFolder>>(),
            error: (error, stackTrace) =>
                AsyncError<List<BrowserBookmarkFolder>>(error, stackTrace),
            data: (bookmarks) => AsyncData(
              bookmarks
                  .where((bookmark) => bookmark.isFolder)
                  .map(
                    (folder) => BrowserBookmarkFolder(
                      id: folder.id,
                      title: folder.title,
                    ),
                  )
                  .toList(growable: false),
            ),
          );
          return BrowserAddBookmarkSheet(
            initialTitle: activeTab.title.isNotEmpty
                ? activeTab.title
                : activeTab.url,
            foldersState: foldersState,
            onRetryFolders: () =>
                sheetRef.read(bookmarksProvider.notifier).reload(),
            onCancel: () => Navigator.pop(sheetContext),
            onSave: (title, folderId) {
              final bookmark = BookmarkItem(
                id: '${DateTime.now().microsecondsSinceEpoch}',
                url: activeTab.url,
                title: title,
                createdAt: DateTime.now(),
                isFolder: false,
                parentId: folderId,
              );
              return sheetRef
                  .read(bookmarksProvider.notifier)
                  .addBookmark(bookmark);
            },
          );
        },
      ),
    );
    if (result?.status == BookmarkAddStatus.added && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.browserBookmarkSaved)));
    }
  }

  void _showMainMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      builder: (sheetContext) => BrowserMainMenuSheet(
        onHistory: () {
          Navigator.pop(sheetContext);
          Navigator.of(context, rootNavigator: true).pushNamed('/history');
        },
        onAddBookmark: () {
          Navigator.pop(sheetContext);
          _showAddBookmarkSheet();
        },
        onManageBookmarks: () {
          Navigator.pop(sheetContext);
          Navigator.of(context, rootNavigator: true).pushNamed('/bookmarks');
        },
        onDownloadSettings: () {
          Navigator.pop(sheetContext);
          Navigator.of(context, rootNavigator: true).pushNamed('/settings');
        },
        onUserGuide: () {
          Navigator.pop(sheetContext);
          _showUserGuide();
        },
        onHelpAndLegal: () {
          Navigator.pop(sheetContext);
          _showLegalMenu();
        },
      ),
    );
  }

  void _showUserGuide() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return BrowserUserGuideSheet(scrollController: scrollController);
        },
      ),
    );
  }

  void _showLegalMenu() {
    final legalService = LegalComplianceService.instance;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => BrowserLegalMenuSheet(
        onCopyrightNotice: () {
          Navigator.pop(sheetContext);
          legalService.showCopyrightDisclaimer(context);
        },
        onTermsOfService: () {
          Navigator.pop(sheetContext);
          legalService.showTermsOfService(context);
        },
        onPrivacyPolicy: () {
          Navigator.pop(sheetContext);
          legalService.showPrivacyPolicy(context);
        },
      ),
    );
  }

  void _showShieldsPanel(TabInstance? activeTab) {
    final activeUrl = activeTab?.url ?? '';
    final isStartPage =
        activeUrl.isEmpty ||
        activeUrl == 'homepage' ||
        activeUrl == 'about:blank';
    final host = isStartPage
        ? ''
        : (Uri.tryParse(activeUrl)?.host.toLowerCase() ?? '');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => BraveShieldsSheet(
        host: host,
        pageBlockedCount: activeTab?.blockedCount ?? 0,
      ),
    );
  }
}











