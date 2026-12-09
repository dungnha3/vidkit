import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class BraveShieldsSheet extends ConsumerStatefulWidget {
  const BraveShieldsSheet({
    required this.host,
    required this.pageBlockedCount,
    super.key,
  });

  final String host;
  final int pageBlockedCount;

  @override
  ConsumerState<BraveShieldsSheet> createState() => _BraveShieldsSheetState();
}

class _BraveShieldsSheetState extends ConsumerState<BraveShieldsSheet> {
  bool _isUpdatingFilters = false;
  String? _updateMessage;
  bool _updateFailed = false;

  Future<void> _toggleMaster({
    required String normalizedHost,
    required bool isGloballyEnabled,
    required bool next,
  }) async {
    if (normalizedHost.isEmpty) {
      await ref.read(adBlockerEnabledProvider.notifier).toggle(next);
      return;
    }

    if (next) {
      if (!isGloballyEnabled) {
        await ref.read(adBlockerEnabledProvider.notifier).toggle(true);
      }
      await ref
          .read(adBlockDisabledDomainsProvider.notifier)
          .removeDomain(normalizedHost);
    } else {
      await ref
          .read(adBlockDisabledDomainsProvider.notifier)
          .addDomain(normalizedHost);
    }
  }

  Future<void> _forceUpdateFilters() async {
    if (_isUpdatingFilters) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isUpdatingFilters = true;
      _updateMessage = null;
      _updateFailed = false;
    });

    try {
      await ref.read(adBlockManagerProvider).forceUpdate();
      if (!mounted) return;
      setState(() {
        _isUpdatingFilters = false;
        _updateMessage = l10n.shieldsUpdateFiltersSuccess;
        _updateFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUpdatingFilters = false;
        _updateMessage = l10n.shieldsUpdateFiltersFailed;
        _updateFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final normalizedHost = normalizeShieldHost(widget.host);
    final hasHost = normalizedHost.isNotEmpty;

    final isGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final disabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final popupDisabledDomains = ref.watch(popupBlockDisabledDomainsProvider);
    final shieldLevel = ref.watch(shieldLevelProvider);
    final stripTracking = ref.watch(trackingParamStripProvider);
    final fingerprintProtection = ref.watch(fingerprintProtectionProvider);
    final totalBlocked = ref.watch(totalBlockedCountProvider);
    final adBlockManager = ref.watch(adBlockManagerProvider);

    final isSiteDisabled =
        hasHost && isHostInShieldDomains(normalizedHost, disabledDomains);
    final isShieldActive = hasHost
        ? (isGloballyEnabled && !isSiteDisabled)
        : isGloballyEnabled;
    final isPopupBlockActive =
        hasHost && !isHostInShieldDomains(normalizedHost, popupDisabledDomains);

    final statusColor = isShieldActive
        ? VidKitColors.success
        : colors.onSurfaceVariant;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          UiSpacing.section,
          UiSpacing.related,
          UiSpacing.section,
          UiSpacing.section,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: UiSpacing.standard),

            // Master Shield header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isShieldActive
                        ? VidKitColors.success.withValues(alpha: 0.14)
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(UiRadius.card),
                  ),
                  child: Icon(
                    isShieldActive ? Icons.shield : Icons.shield_outlined,
                    color: statusColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: UiSpacing.related),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shieldsPanelTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasHost ? normalizedHost : l10n.shieldsGlobalSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFamily: hasHost ? 'JetBrains Mono' : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isShieldActive
                            ? l10n.shieldsStatusUp
                            : l10n.shieldsStatusDown,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  key: const ValueKey('shields-master-toggle'),
                  value: isShieldActive,
                  onChanged: (next) => _toggleMaster(
                    normalizedHost: normalizedHost,
                    isGloballyEnabled: isGloballyEnabled,
                    next: next,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UiSpacing.standard),

            // Counters row
            Row(
              children: [
                Expanded(
                  child: _ShieldStatCard(
                    label: l10n.shieldsBlockedThisPage,
                    value: '${widget.pageBlockedCount}',
                    accent: statusColor,
                  ),
                ),
                const SizedBox(width: UiSpacing.related),
                Expanded(
                  child: _ShieldStatCard(
                    label: l10n.shieldsBlockedTotal,
                    value: '$totalBlocked',
                    accent: colors.primary,
                  ),
                ),
              ],
            ),

            if (isShieldActive) ...[
              const SizedBox(height: UiSpacing.standard),
              Text(
                l10n.shieldsProtectionLevelLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: UiSpacing.compact),
              Row(
                children: [
                  Expanded(
                    child: _ShieldModeButton(
                      key: const ValueKey('shields-level-standard'),
                      label: l10n.shieldsLevelStandard,
                      icon: Icons.verified_user_outlined,
                      selected: shieldLevel == ShieldLevel.standard,
                      onTap: () => ref
                          .read(shieldLevelProvider.notifier)
                          .setLevel(ShieldLevel.standard),
                    ),
                  ),
                  const SizedBox(width: UiSpacing.compact),
                  Expanded(
                    child: _ShieldModeButton(
                      key: const ValueKey('shields-level-aggressive'),
                      label: l10n.shieldsLevelAggressive,
                      icon: Icons.bolt_rounded,
                      selected: shieldLevel == ShieldLevel.aggressive,
                      onTap: () => ref
                          .read(shieldLevelProvider.notifier)
                          .setLevel(ShieldLevel.aggressive),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: UiSpacing.compact),
              Text(
                shieldLevel == ShieldLevel.aggressive
                    ? l10n.shieldsLevelAggressiveDesc
                    : l10n.shieldsLevelStandardDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: UiSpacing.related),
              Divider(color: colors.outlineVariant),
              if (hasHost)
                SwitchListTile.adaptive(
                  key: const ValueKey('shields-toggle-popups'),
                  contentPadding: EdgeInsets.zero,
                  value: isPopupBlockActive,
                  title: Text(
                    l10n.shieldsPopupsTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.shieldsPopupsDesc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  onChanged: (next) async {
                    final notifier = ref.read(
                      popupBlockDisabledDomainsProvider.notifier,
                    );
                    if (next) {
                      await notifier.removeDomain(normalizedHost);
                    } else {
                      await notifier.addDomain(normalizedHost);
                    }
                  },
                ),
              SwitchListTile.adaptive(
                key: const ValueKey('shields-toggle-tracking'),
                contentPadding: EdgeInsets.zero,
                value: stripTracking,
                title: Text(
                  l10n.shieldsTrackingParamsTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  l10n.shieldsTrackingParamsDesc,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                onChanged: (next) =>
                    ref.read(trackingParamStripProvider.notifier).toggle(next),
              ),
              SwitchListTile.adaptive(
                key: const ValueKey('shields-toggle-fingerprint'),
                contentPadding: EdgeInsets.zero,
                value: fingerprintProtection,
                title: Text(
                  l10n.shieldsFingerprintTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  l10n.shieldsFingerprintDesc,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                onChanged: (next) => ref
                    .read(fingerprintProtectionProvider.notifier)
                    .toggle(next),
              ),
            ],

            const SizedBox(height: UiSpacing.related),
            Container(
              padding: const EdgeInsets.all(UiSpacing.related),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(UiRadius.card),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.fact_check_outlined,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: UiSpacing.compact),
                      Expanded(
                        child: Text(
                          l10n.shieldsFilterListsStatus(
                            adBlockManager.blockedDomainCount,
                            adBlockManager.cosmeticRuleCount,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_updateMessage != null) ...[
                    const SizedBox(height: UiSpacing.compact),
                    Text(
                      _updateMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _updateFailed
                            ? colors.error
                            : VidKitColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: UiSpacing.related),
                  OutlinedButton.icon(
                    key: const ValueKey('shields-update-filters'),
                    onPressed: _isUpdatingFilters ? null : _forceUpdateFilters,
                    icon: _isUpdatingFilters
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l10n.shieldsUpdateFiltersAction),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShieldStatCard extends StatelessWidget {
  const _ShieldStatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(UiSpacing.related),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(UiRadius.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: accent,
              fontFamily: 'JetBrains Mono',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldModeButton extends StatelessWidget {
  const _ShieldModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;
    return Material(
      color: selected
          ? colors.primaryContainer.withValues(alpha: 0.45)
          : colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(UiRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(UiRadius.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: UiSpacing.related,
            vertical: UiSpacing.compact,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UiRadius.card),
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected ? colors.primary : colors.onSurface,
                    fontWeight: FontWeight.w600,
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
