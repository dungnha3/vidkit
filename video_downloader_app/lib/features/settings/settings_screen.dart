import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:video_downloader_app/core/providers/theme_provider.dart';
import 'package:video_downloader_app/core/providers/persisted_preference_state.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_settings_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/download_settings_provider.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/browser/history_screen.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/widgets/feedback_dialog.dart';
import 'package:video_downloader_app/widgets/flat_ui.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import 'package:video_downloader_app/services/default_browser_service.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/review_service.dart';
import 'package:video_downloader_app/services/browser_cache_service.dart';
import 'package:video_downloader_app/services/browser_cookie_service.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/download_notification_permission_prompt.dart';

part 'settings_sections.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';
  String _saveLocation = '';
  bool _hasCustomSaveDir = false;
  bool _showAdPrivacyOptions = false;
  bool _isShowingAdPrivacyOptions = false;
  bool _isOpeningBatterySettings = false;
  bool _isRetryingFailedDownloads = false;
  bool _isClearingCompletedDownloads = false;
  bool _isUpdatingDiagnosticSharing = false;
  bool _isUpdatingNotificationPermission = false;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _loadSaveLocation();
    _loadAdPrivacyOptionsAvailability();
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
      });
    } catch (_) {}
  }

  Future<void> _loadSaveLocation() async {
    var saveLocation = '';
    var hasCustomSaveDir = false;
    try {
      final directories = await downloadFileStore.directories();
      saveLocation = directories
          .map((directory) => directory.path)
          .join(' • ');
    } catch (_) {
      saveLocation = '';
    }
    try {
      final customDir = await SettingsService.getCustomDownloadDir();
      hasCustomSaveDir = customDir != null && customDir.trim().isNotEmpty;
    } catch (_) {
      hasCustomSaveDir = false;
    }
    if (!mounted) return;
    setState(() {
      _saveLocation = saveLocation;
      _hasCustomSaveDir = hasCustomSaveDir;
    });
  }

  Future<void> _resetSaveLocation() async {
    await SettingsService.setCustomDownloadDir(null);
    await _loadSaveLocation();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settingsSaveLocationResetSuccess)),
    );
  }

  Future<void> _loadAdPrivacyOptionsAvailability() async {
    final isRequired = await AdService.instance.arePrivacyOptionsRequired();
    if (!mounted) return;
    setState(() => _showAdPrivacyOptions = isRequired);
  }

  Future<void> _showAdPrivacyOptionsForm() async {
    if (_isShowingAdPrivacyOptions) return;
    setState(() => _isShowingAdPrivacyOptions = true);

    try {
      final result = await AdService.instance.showPrivacyOptionsForm();
      if (!mounted) return;

      final l10n = AppLocalizations.of(context)!;
      final message = switch (result) {
        PrivacyOptionsFormResult.completed => l10n.adPrivacyOptionsUpdated,
        PrivacyOptionsFormResult.unavailable =>
          l10n.adPrivacyOptionsUnavailable,
        PrivacyOptionsFormResult.failed => l10n.adPrivacyOptionsError,
      };
      final backgroundColor = switch (result) {
        PrivacyOptionsFormResult.completed => const Color(0xFF22C55E),
        PrivacyOptionsFormResult.unavailable => const Color(0xFFF59E0B),
        PrivacyOptionsFormResult.failed => const Color(0xFFEF4444),
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: backgroundColor),
      );
      await _loadAdPrivacyOptionsAvailability();
    } finally {
      if (mounted) {
        setState(() => _isShowingAdPrivacyOptions = false);
      }
    }
  }

  Future<void> _clearCache() async {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: Semantics(
            label: l10n.cacheCleanupInProgress,
            child: const CircularProgressIndicator(),
          ),
        ),
      ),
    );
    try {
      await ref.read(browserCacheServiceProvider).clear();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.cacheCleanupSuccess),
            backgroundColor: const Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.cacheCleanupFailed),
          ),
        );
      }
    }
  }

  void _showClearHistoryDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => HistoryClearDialog(
        onCancel: () => Navigator.pop(dialogContext),
        onClear: () async {
          await ref.read(historyProvider.notifier).clear();
          if (!dialogContext.mounted) return;
          Navigator.pop(dialogContext);
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.browserHistoryCleared)));
        },
      ),
    );
  }

  void _showClearCookiesDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => SettingsCookieClearDialog(
        onCancel: () => Navigator.pop(dialogContext),
        onClear: () async {
          await ref.read(browserCookieServiceProvider).clear();
          if (!dialogContext.mounted) return;
          Navigator.pop(dialogContext);
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.clearCookiesSuccess)));
        },
      ),
    );
  }

  Future<void> _openBatteryOptimizationSettings() async {
    if (_isOpeningBatterySettings) return;
    setState(() => _isOpeningBatterySettings = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      final result = await ref
          .read(batteryOptimizationServiceProvider)
          .openSettingsIfNeeded();
      if (!mounted) return;
      final message = switch (result) {
        BatteryOptimizationAction.alreadyEnabled =>
          l10n.batteryOptimizationAlreadyEnabled,
        BatteryOptimizationAction.settingsOpened =>
          l10n.batteryOptimizationSettingsOpened,
        BatteryOptimizationAction.unsupported =>
          l10n.batteryOptimizationUnsupported,
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.batteryOptimizationOpenFailed)),
      );
    } finally {
      if (mounted) setState(() => _isOpeningBatterySettings = false);
    }
  }

  Future<void> _retryAllFailedDownloads() async {
    if (_isRetryingFailedDownloads) return;
    setState(() => _isRetryingFailedDownloads = true);
    final l10n = AppLocalizations.of(context)!;

    try {
      final result = await ref
          .read(downloadsListProvider.notifier)
          .retryAllFailed();
      if (!mounted) return;

      final message = switch ((result.retriedCount, result.failedCount)) {
        (0, 0) => l10n.settingsRetryFailedNone,
        (> 0, 0) => l10n.settingsRetryFailedSuccess(result.retriedCount),
        (0, > 0) => l10n.settingsRetryFailedError,
        _ => l10n.settingsRetryFailedPartial(
          result.retriedCount,
          result.failedCount,
        ),
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.settingsRetryFailedError)));
    } finally {
      if (mounted) setState(() => _isRetryingFailedDownloads = false);
    }
  }

  Future<void> _setDownloadNotifications(bool value) async {
    if (_isUpdatingNotificationPermission) return;
    if (!value) {
      await ref
          .read(persistentNotificationEnabledProvider.notifier)
          .toggle(false);
      return;
    }

    setState(() => _isUpdatingNotificationPermission = true);
    try {
      final granted = await DownloadNotificationPermissionPrompt.request(
        context,
        ref,
      );
      if (!mounted) return;
      if (granted) {
        await ref
            .read(persistentNotificationEnabledProvider.notifier)
            .toggle(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.notificationPermissionDenied,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingNotificationPermission = false);
      }
    }
  }

  Future<void> _clearCompletedDownloads() async {
    if (_isClearingCompletedDownloads) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirmIrreversibleAction(
      title: l10n.settingsClearCompletedDialogTitle,
      description: l10n.settingsClearCompletedDialogDescription,
      confirmLabel: l10n.settingsClearCompletedConfirm,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isClearingCompletedDownloads = true);
    try {
      final result = await ref
          .read(downloadsListProvider.notifier)
          .clearCompleted();
      if (!mounted) return;

      final message = switch ((result.clearedCount, result.failedCount)) {
        (0, 0) => l10n.settingsClearCompletedNone,
        (> 0, 0) => l10n.settingsClearCompletedSuccess(result.clearedCount),
        (0, > 0) => l10n.settingsClearCompletedError,
        _ => l10n.settingsClearCompletedPartial(
          result.clearedCount,
          result.failedCount,
        ),
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.settingsClearCompletedError)));
    } finally {
      if (mounted) setState(() => _isClearingCompletedDownloads = false);
    }
  }

  Future<void> _updateDiagnosticSharing(bool value) async {
    if (_isUpdatingDiagnosticSharing) return;
    setState(() => _isUpdatingDiagnosticSharing = true);
    try {
      await ref.read(analyticsEnabledProvider.notifier).toggle(value);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.settingsDiagnosticsUpdateFailed,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingDiagnosticSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final subscription = ref.watch(subscriptionProvider);
    final clipboardSniffing = ref.watch(clipboardSniffingProvider);
    final adBlockerEnabled = ref.watch(adBlockerEnabledProvider);
    final analyticsEnabled = ref.watch(analyticsEnabledProvider);
    final persistentNotificationEnabled = ref.watch(
      persistentNotificationEnabledProvider,
    );

    // New providers linking
    final wifiOnlyDownload = ref.watch(wifiOnlyDownloadProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: SafeArea(
          bottom: false,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                bottom: BorderSide(color: colors.outlineVariant),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Tooltip(
                  message: MaterialLocalizations.of(context).backButtonTooltip,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      icon: IconTheme(
                        data: IconThemeData(color: colors.onSurface),
                        child: const Icon(Icons.arrow_back),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.navSettings,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: ListView(
        key: const Key('settings-surface-list'),
        children: [
          const SizedBox(height: UiSpacing.standard),
          _buildSubscriptionCard(subscription, context),
          _buildSectionHeader(l10n.settingsTheme),
          _buildThemeSelector(),
          _buildSettingTile(
            icon: Icons.language_outlined,
            iconColor: colors.onSurfaceVariant,
            title: l10n.settingsLanguage,
            subtitle: _settingsLanguageName(l10n, ref.watch(localeProvider)),
            trailing: null,
            onTap: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (sheetContext) => FractionallySizedBox(
                  heightFactor: 0.75,
                  child: Consumer(
                    builder: (context, ref, _) {
                      final preference = ref.watch(localePreferenceProvider);
                      final l10n = AppLocalizations.of(context)!;
                      return SettingsLanguageSelectorSheet(
                        currentLocale: preference.value,
                        isSaving: preference.isSaving,
                        failureMessage: preference.failure == null
                            ? null
                            : preference.failure == PreferenceFailure.load
                            ? l10n.settingsPreferenceLoadFailed
                            : l10n.settingsPreferenceSaveFailed,
                        onRetry: preference.failure == PreferenceFailure.load
                            ? () => ref
                                  .read(localePreferenceProvider.notifier)
                                  .retryLoad()
                            : preference.pendingValue == null
                            ? null
                            : () async {
                                try {
                                  await ref
                                      .read(localePreferenceProvider.notifier)
                                      .setLocale(preference.pendingValue!);
                                  if (context.mounted) {
                                    Navigator.pop(sheetContext);
                                  }
                                } catch (_) {
                                  // Keep the failed choice and retry affordance.
                                }
                              },
                        onSelected: (locale) async {
                          try {
                            await ref
                                .read(localePreferenceProvider.notifier)
                                .setLocale(locale);
                            if (context.mounted) Navigator.pop(sheetContext);
                          } catch (_) {
                            // The detailed provider state keeps the sheet open
                            // and exposes the localized retry affordance.
                          }
                        },
                      );
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: UiSpacing.section),

          _buildSectionHeader(l10n.settingsHelpAboutSection),

          _buildSettingTile(
            icon: Icons.public,
            iconColor: VidKitColors.success,
            title: FeatureGuidesData.browseDownloadGuide(l10n).title,
            subtitle: FeatureGuidesData.browseDownloadGuide(l10n).subtitle,
            trailing: null,
            onTap: () {
              FeatureGuideDialog.show(
                context,
                FeatureGuidesData.browseDownloadGuide(l10n),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.lock_outline,
            iconColor: colors.primary,
            title: FeatureGuidesData.vaultGuide(l10n).title,
            subtitle: FeatureGuidesData.vaultGuide(l10n).subtitle,
            trailing: null,
            onTap: () {
              FeatureGuideDialog.show(
                context,
                FeatureGuidesData.vaultGuide(l10n),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.music_note,
            iconColor: colors.tertiary,
            title: FeatureGuidesData.audioGuide(l10n).title,
            subtitle: FeatureGuidesData.audioGuide(l10n).subtitle,
            trailing: null,
            onTap: () {
              FeatureGuideDialog.show(
                context,
                FeatureGuidesData.audioGuide(l10n),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.content_paste_go,
            iconColor: colors.primary,
            title: FeatureGuidesData.pasteLinkGuide(l10n).title,
            subtitle: FeatureGuidesData.pasteLinkGuide(l10n).subtitle,
            trailing: null,
            onTap: () {
              FeatureGuideDialog.show(
                context,
                FeatureGuidesData.pasteLinkGuide(l10n),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.chat_bubble_outline,
            iconColor: VidKitColors.success,
            title: l10n.settingsFeedbackTitle,
            subtitle: l10n.settingsFeedbackSubtitle,
            trailing: null,
            onTap: () => FeedbackDialog.show(context),
          ),
          _buildSettingTile(
            icon: Icons.info,
            iconColor: Theme.of(context).colorScheme.primary,
            title: l10n.settingsAppVersion,
            subtitle: _appVersion.isEmpty ? l10n.settingsLoading : _appVersion,
            trailing: null,
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.code,
            iconColor: colors.onSurfaceVariant,
            title: l10n.settingsOpenSourceLicenses,
            subtitle: l10n.settingsOpenSourceLicensesSubtitle,
            trailing: null,
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: l10n.appTitle,
                applicationVersion: _appVersion,
              );
            },
          ),
          const SizedBox(height: UiSpacing.section),

          _buildSectionHeader(l10n.settingsBrowserSection),
          _buildSettingTile(
            icon: Icons.content_paste_search,
            iconColor: const Color(0xFF10B981),
            title: l10n.clipboardTitle,
            subtitle: l10n.clipboardSub,
            trailing: FlatToggle(
              value: clipboardSniffing,
              onChanged: (value) {
                ref.read(clipboardSniffingProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.block,
            iconColor: const Color(0xFFEF4444),
            title: l10n.browserAdblockTitle,
            subtitle: l10n.browserAdblockDesc,
            trailing: FlatToggle(
              value: adBlockerEnabled,
              onChanged: (value) {
                ref.read(adBlockerEnabledProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.open_in_browser,
            iconColor: const Color(0xFF3B82F6),
            title: l10n.settingsDefaultBrowserTitle,
            subtitle: l10n.settingsDefaultBrowserSubtitle,
            trailing: null,
            onTap: () {
              DefaultBrowserService.openDefaultBrowserSettings();
            },
          ),
          _buildSettingTile(
            icon: Icons.delete_outline,
            iconColor: const Color(0xFFF59E0B),
            title: l10n.settingsClearCacheTitle,
            subtitle: l10n.settingsClearCacheSubtitle,
            trailing: null,
            onTap: _confirmClearCache,
          ),
          _buildSettingTile(
            icon: Icons.history_rounded,
            iconColor: const Color(0xFFEF4444),
            title: l10n.browserHistoryClearAction,
            subtitle: l10n.settingsBrowserHistorySubtitle,
            trailing: null,
            onTap: _showClearHistoryDialog,
          ),
          _buildSettingTile(
            icon: Icons.cookie_outlined,
            iconColor: const Color(0xFF3B82F6),
            title: l10n.settingsClearCookiesTitle,
            subtitle: l10n.settingsClearCookiesSubtitle,
            trailing: null,
            onTap: _showClearCookiesDialog,
          ),
          const SizedBox(height: UiSpacing.section),

          _buildSectionHeader(l10n.settingsDownloadsStorageSection),
          _buildSettingTile(
            icon: Icons.folder_open,
            iconColor: colors.primary,
            title: l10n.settingsSaveLocationTitle,
            subtitle: _saveLocation.isEmpty
                ? l10n.settingsLoading
                : _saveLocation,
            trailing: _hasCustomSaveDir
                ? IconButton(
                    key: const ValueKey('settings-save-location-reset'),
                    tooltip: l10n.settingsSaveLocationResetTooltip,
                    icon: Icon(
                      Icons.restore_rounded,
                      color: colors.onSurfaceVariant,
                    ),
                    onPressed: _resetSaveLocation,
                  )
                : null,
            onTap: () async {
              final selectedPath = await FilePicker.platform.getDirectoryPath();
              if (selectedPath == null || selectedPath.trim().isEmpty) return;
              final probe = File(
                '$selectedPath${Platform.pathSeparator}.vidkit_write_probe_${DateTime.now().microsecondsSinceEpoch}',
              );
              var writable = false;
              try {
                final dir = Directory(selectedPath);
                if (!await dir.exists()) {
                  await dir.create(recursive: true);
                }
                await probe.writeAsBytes(const [0], flush: true);
                await probe.delete();
                writable = true;
              } catch (_) {
                try {
                  if (await probe.exists()) await probe.delete();
                } catch (_) {}
              }
              if (!context.mounted) return;
              if (!writable) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.operationFailed)),
                );
                return;
              }
              await SettingsService.setCustomDownloadDir(selectedPath);
              await _loadSaveLocation();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      l10n.settingsSaveLocationChanged(selectedPath),
                    ),
                  ),
                );
              }
            },
          ),
          _buildSettingTile(
            icon: Icons.wifi,
            iconColor: const Color(0xFF3B82F6),
            title: l10n.wifiOnlyDownloadTitle,
            subtitle: l10n.wifiOnlyDownloadSubtitle,
            trailing: FlatToggle(
              value: wifiOnlyDownload.value ?? false,
              onChanged: (value) {
                if (wifiOnlyDownload.isLoading) return;
                ref.read(wifiOnlyDownloadProvider.notifier).toggle(value);
              },
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.notifications_active_outlined,
            iconColor: const Color(0xFFF59E0B),
            title: l10n.settingsDownloadNotificationsTitle,
            subtitle: l10n.settingsDownloadNotificationsSubtitle,
            trailing: FlatToggle(
              value: persistentNotificationEnabled,
              onChanged: _setDownloadNotifications,
            ),
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.battery_saver,
            iconColor: const Color(0xFFF59E0B),
            title: l10n.settingsBackgroundDownloadsTitle,
            subtitle: l10n.settingsBackgroundDownloadsSubtitle,
            trailing: _isOpeningBatterySettings
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
            onTap: _isOpeningBatterySettings
                ? null
                : _openBatteryOptimizationSettings,
          ),

          _buildSettingTile(
            icon: Icons.refresh_rounded,
            iconColor: const Color(0xFF10B981),
            title: l10n.settingsRetryFailedTitle,
            subtitle: l10n.settingsRetryFailedSubtitle,
            trailing: _isRetryingFailedDownloads
                ? Semantics(
                    label: l10n.settingsRetryFailedInProgress,
                    child: const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
            onTap: _isRetryingFailedDownloads ? null : _retryAllFailedDownloads,
          ),
          _buildSettingTile(
            icon: Icons.clear_all_rounded,
            iconColor: colors.error,
            title: l10n.settingsClearCompletedTitle,
            subtitle: l10n.settingsClearCompletedSubtitle,
            trailing: _isClearingCompletedDownloads
                ? Semantics(
                    label: l10n.settingsClearCompletedInProgress,
                    child: const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
            onTap: _isClearingCompletedDownloads
                ? null
                : _clearCompletedDownloads,
          ),
          const SizedBox(height: UiSpacing.section),

          _buildSectionHeader(l10n.settingsPrivacySecuritySection),

          _buildSettingTile(
            icon: Icons.analytics_outlined,
            iconColor: const Color(0xFF8B5CF6),
            title: l10n.diagnosticsConsentTitle,
            subtitle: l10n.settingsDiagnosticsSubtitle,
            trailing: _isUpdatingDiagnosticSharing
                ? Semantics(
                    label: l10n.settingsDiagnosticsUpdating,
                    child: const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : FlatToggle(
                    value: analyticsEnabled,
                    onChanged: _updateDiagnosticSharing,
                  ),
            onTap: null,
          ),
          if (_showAdPrivacyOptions)
            _buildSettingTile(
              icon: Icons.ads_click_outlined,
              iconColor: const Color(0xFF0EA5E9),
              title: l10n.adPrivacyOptionsTitle,
              subtitle: l10n.adPrivacyOptionsSubtitle,
              trailing: _isShowingAdPrivacyOptions
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
              onTap: _showAdPrivacyOptionsForm,
            ),
          _buildSettingTile(
            icon: Icons.gavel,
            iconColor: const Color(0xFF6366F1),
            title: l10n.legalTermsTitle,
            subtitle: l10n.legalTermsSubtitle,
            trailing: null,
            onTap: () =>
                LegalComplianceService.instance.showTermsOfService(context),
          ),
          _buildSettingTile(
            icon: Icons.privacy_tip_outlined,
            iconColor: const Color(0xFF10B981),
            title: l10n.legalPrivacyTitle,
            subtitle: l10n.legalPrivacySubtitle,
            trailing: null,
            onTap: () =>
                LegalComplianceService.instance.showPrivacyPolicy(context),
          ),
          _buildSettingTile(
            icon: Icons.star_outline_rounded,
            iconColor: VidKitColors.pro,
            title: l10n.settingsRateAppTitle,
            subtitle: l10n.settingsRateAppSubtitle,
            trailing: null,
            onTap: ReviewService.openStoreListing,
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
