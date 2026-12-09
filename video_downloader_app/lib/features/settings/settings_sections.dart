part of 'settings_screen.dart';

String _settingsLanguageName(AppLocalizations l10n, Locale locale) {
  return switch (locale.languageCode) {
    'vi' => l10n.settingsLanguageVi,
    'es' => l10n.settingsLanguageEs,
    'zh' => l10n.settingsLanguageZh,
    'hi' => l10n.settingsLanguageHi,
    _ => l10n.settingsLanguageEn,
  };
}

class SettingsCookieClearDialog extends StatefulWidget {
  const SettingsCookieClearDialog({
    required this.onCancel,
    required this.onClear,
    super.key,
  });

  final VoidCallback onCancel;
  final Future<void> Function() onClear;

  @override
  State<SettingsCookieClearDialog> createState() =>
      _SettingsCookieClearDialogState();
}

class _SettingsCookieClearDialogState extends State<SettingsCookieClearDialog> {
  bool _isClearing = false;
  String? _errorMessage;

  Future<void> _clear() async {
    if (_isClearing) return;
    setState(() {
      _isClearing = true;
      _errorMessage = null;
    });

    try {
      await widget.onClear();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isClearing = false;
        _errorMessage = AppLocalizations.of(context)!.clearCookiesFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_isClearing,
      child: AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surfaceTint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        scrollable: true,
        title: Text(
          l10n.clearCookiesDialogTitle,
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.clearCookiesDialogDescription,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            if (_errorMessage case final error?) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(error, style: TextStyle(color: colors.error)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _isClearing ? null : widget.onCancel,
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: _isClearing ? null : _clear,
            child: _isClearing
                ? SizedBox.square(
                    dimension: 20,
                    child: Semantics(
                      label: l10n.clearCookiesInProgress,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.onError,
                      ),
                    ),
                  )
                : Text(l10n.clearCookiesConfirm),
          ),
        ],
      ),
    );
  }
}

class SettingsLanguageSelectorSheet extends StatelessWidget {
  const SettingsLanguageSelectorSheet({
    required this.currentLocale,
    required this.onSelected,
    this.isSaving = false,
    this.failureMessage,
    this.onRetry,
    super.key,
  });

  final Locale currentLocale;
  final FutureOr<void> Function(Locale) onSelected;
  final bool isSaving;
  final String? failureMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final languages = <(Locale, String)>[
      (const Locale('vi'), l10n.settingsLanguageVi),
      (const Locale('en'), l10n.settingsLanguageEn),
      (const Locale('es'), l10n.settingsLanguageEs),
      (const Locale('zh'), l10n.settingsLanguageZh),
      (const Locale('hi'), l10n.settingsLanguageHi),
    ];

    return PopScope(
      canPop: !isSaving,
      child: Material(
        key: const Key('settings-language-selector-surface'),
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text(
                l10n.settingsChooseLanguage,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            if (isSaving)
              Semantics(
                label: l10n.settingsPreferenceSaving,
                liveRegion: true,
                child: const LinearProgressIndicator(minHeight: 2),
              ),
            if (failureMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        failureMessage!,
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: onRetry,
                      child: Text(l10n.settingsPreferenceRetry),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: languages.length,
                itemBuilder: (context, index) {
                  final (locale, label) = languages[index];
                  final isSelected =
                      locale.languageCode == currentLocale.languageCode;
                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: label,
                    excludeSemantics: true,
                    child: ListTile(
                      selected: isSelected,
                      selectedColor: colors.primary,
                      title: Text(label),
                      trailing: isSelected
                          ? Icon(Icons.check, color: colors.primary)
                          : null,
                     onTap: isSaving ? null : () => onSelected(locale),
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

class SettingsSubscriptionCard extends StatelessWidget {
  const SettingsSubscriptionCard({
    required this.isPro,
    required this.onOpenSubscription,
    super.key,
  });

  final bool isPro;
  final VoidCallback onOpenSubscription;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final title = isPro
        ? l10n.settingsProMemberTitle
        : l10n.settingsUpgradeProTitle;
    final description = isPro
        ? l10n.subscriptionActivePro
        : l10n.settingsUpgradeProDescription;
    const contentColor = VidKitColors.ink;

    final icon = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: contentColor.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(
        isPro ? Icons.workspace_premium : Icons.star,
        color: contentColor,
        size: 28,
      ),
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: contentColor, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(color: contentColor.withValues(alpha: 0.78)),
        ),
      ],
    );

    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: '$title. $description',
      excludeSemantics: true,
      child: Container(
        key: const Key('settings-subscription-card'),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: const [VidKitColors.pro, VidKitColors.proDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenSubscription,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final useStackedLayout =
                      constraints.maxWidth < 320 || textScale > 1.3;
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: useStackedLayout
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              icon,
                              const SizedBox(height: 12),
                              copy,
                              const SizedBox(height: 8),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: Icon(
                                  Icons.arrow_forward_ios,
                                  color: contentColor,
                                  size: 16,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              icon,
                              const SizedBox(width: 16),
                              Expanded(child: copy),
                              Icon(
                                Icons.arrow_forward_ios,
                                color: contentColor,
                                size: 16,
                              ),
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension _SettingsSections on _SettingsScreenState {
  Widget _buildSubscriptionCard(SubscriptionState subscription, BuildContext context) {
    return SettingsSubscriptionCard(
      isPro: subscription.isPro,
      onOpenSubscription: () => Navigator.of(context).pushNamed('/subscription'),
    );
  }

  Widget _buildSectionHeader(String title) {
    return FlatLabel(text: title);
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget? trailing,
    required VoidCallback? onTap,
  }) {
    var rightWidget = trailing;
    if (trailing == null && onTap != null) {
      rightWidget = Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );
    }

    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      key: ValueKey('settings-row-$title'),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: FlatSetting(
        icon: icon,
        iconColor: iconColor,
        label: title,
        subtitle: subtitle,
        right: rightWidget,
        onTap: onTap,
      ),
    );
  }

  Future<void> _confirmClearCache() async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surfaceTint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        scrollable: true,
        title: Text(
          l10n.clearCacheDialogTitle,
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          l10n.clearCacheDialogDescription,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.clearCacheConfirm),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await _clearCache();
  }

  Future<bool> _confirmIrreversibleAction({
    required String title,
    required String description,
    required String confirmLabel,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              description,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.actionCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }

  Widget _buildThemeSelector() {
    final preference = ref.watch(themePreferenceProvider);
    return SettingsThemeSelector(
      themeMode: preference.value,
      onChanged: (mode) => ref.read(themePreferenceProvider.notifier).setMode(mode),
      isSaving: preference.isSaving,
      failure: preference.failure,
      pendingValue: preference.pendingValue,
      onRetry: preference.pendingValue == null
          ? null
          : () => ref
              .read(themePreferenceProvider.notifier)
              .setMode(preference.pendingValue!),
      onRetryLoad: preference.failure == PreferenceFailure.load
          ? () => ref.read(themePreferenceProvider.notifier).retryLoad()
          : null,
    );
  }
}

class SettingsThemeSelector extends StatelessWidget {
  const SettingsThemeSelector({
    required this.themeMode,
    required this.onChanged,
    this.isSaving = false,
    this.failure,
    this.pendingValue,
    this.onRetry,
    this.onRetryLoad,
    super.key,
  });

  final ThemeMode themeMode;
  final FutureOr<void> Function(ThemeMode) onChanged;
  final bool isSaving;
  final PreferenceFailure? failure;
  final ThemeMode? pendingValue;
  final VoidCallback? onRetry;
  final VoidCallback? onRetryLoad;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final currentLabel = switch (themeMode) {
      ThemeMode.system => l10n.settingsThemeSystem,
      ThemeMode.light => l10n.settingsThemeLight,
      ThemeMode.dark => l10n.settingsThemeDark,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final useStackedLayout = constraints.maxWidth < 360 || textScale > 1.3;
        final options = [
          _SettingsThemeOption(
            value: ThemeMode.system,
            label: l10n.settingsThemeSystem,
            icon: Icons.brightness_auto_outlined,
            isSelected: themeMode == ThemeMode.system,
            onChanged: onChanged,
            enabled: !isSaving,
          ),
          _SettingsThemeOption(
            value: ThemeMode.light,
            label: l10n.settingsThemeLight,
            icon: Icons.light_mode_outlined,
            isSelected: themeMode == ThemeMode.light,
            onChanged: onChanged,
            enabled: !isSaving,
          ),
          _SettingsThemeOption(
            value: ThemeMode.dark,
            label: l10n.settingsThemeDark,
            icon: Icons.dark_mode_outlined,
            isSelected: themeMode == ThemeMode.dark,
            onChanged: onChanged,
            enabled: !isSaving,
          ),
        ];

        return Container(
          key: const Key('settings-theme-selector'),
          margin: const EdgeInsets.symmetric(horizontal: UiSpacing.content),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(UiRadius.overlay),
            border: Border.all(color: colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSaving)
                Semantics(
                  label: l10n.settingsPreferenceSaving,
                  liveRegion: true,
                  child: const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                ),
              if (failure != null) ...[
                Text(
                  failure == PreferenceFailure.load
                      ? l10n.settingsPreferenceLoadFailed
                      : l10n.settingsPreferenceSaveFailed,
                  style: TextStyle(color: colors.error),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: failure == PreferenceFailure.load
                      ? onRetryLoad
                      : onRetry,
                  child: Text(l10n.settingsPreferenceRetry),
                ),
              ],
              if (useStackedLayout) ...[
                Text(
                  l10n.settingsTheme,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.settingsThemeSystemDescription,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Text(
                  currentLabel,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsTheme,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.settingsThemeSystemDescription,
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      currentLabel,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              if (useStackedLayout)
                Column(
                  children: [
                    for (var index = 0; index < options.length; index++) ...[
                      SizedBox(width: double.infinity, child: options[index]),
                      if (index != options.length - 1)
                        const SizedBox(height: 8),
                    ],
                  ],
                )
              else
                Row(
                  children: [
                    for (var index = 0; index < options.length; index++) ...[
                      Expanded(child: options[index]),
                      if (index != options.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsThemeOption extends StatelessWidget {
  const _SettingsThemeOption({
    required this.value,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onChanged,
    required this.enabled,
  });

  final ThemeMode value;
  final String label;
  final IconData icon;
  final bool isSelected;
  final FutureOr<void> Function(ThemeMode) onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected
            ? colors.primaryContainer.withValues(alpha: 0.45)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: InkWell(
          key: Key('theme-option-${value.name}'),
          onTap: enabled ? () => onChanged(value) : null,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? colors.primary
                            : colors.onSurfaceVariant,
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
}
