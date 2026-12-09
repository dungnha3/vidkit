import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/services/task_id_generator.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/widgets/download_notification_permission_prompt.dart';

class QualityPickerSheet extends ConsumerStatefulWidget {
  final List<ExtractFormat> formats;
  final String? videoTitle;
  final String? thumbnailUrl;
  final Duration? duration;
  final String siteName;
  @visibleForTesting
  final Widget Function(
    BuildContext context,
    String url,
    String title,
    Map<String, String>? headers,
  )?
  playerBuilder;
  @visibleForTesting
  final Future<void> Function(BuildContext context, ExtractFormat format)?
  onPlay;
  final VoidCallback? onViewProgress;

  const QualityPickerSheet({
    super.key,
    required this.formats,
    this.videoTitle,
    this.thumbnailUrl,
    this.duration,
    required this.siteName,
    this.initialTabIndex = 0,
    this.playerBuilder,
    this.onPlay,
    this.onViewProgress,
  });

  final int initialTabIndex;

  @override
  ConsumerState<QualityPickerSheet> createState() => QualityPickerSheetState();
}

class QualityPickerSheetState extends ConsumerState<QualityPickerSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<ExtractFormat> _videoFormats;
  late List<ExtractFormat> _audioFormats;
  bool _isSubmitting = false;
  bool _isPlaying = false;
  bool _isRetryingEntitlement = false;
  ExtractFormat? _submittingFormat;
  bool? _submittingIsAudio;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );

    _videoFormats = widget.formats.where((f) {
      final q = f.quality.toLowerCase();
      return !q.contains('audio') &&
          f.ext != 'm4a' &&
          f.ext != 'mp3' &&
          f.ext != 'opus';
    }).toList();

    // Always provide our own MP3 extraction options based on the best available format
    final bestSource = widget.formats.isNotEmpty ? widget.formats.first : null;
    if (bestSource != null) {
      _audioFormats = [
        ExtractFormat(
          url: bestSource.url,
          ext: 'mp3',
          quality: '128k',
          size: null,
          replayHeaders: bestSource.replayHeaders,
        ),
        ExtractFormat(
          url: bestSource.url,
          ext: 'mp3',
          quality: '256k',
          size: null,
          replayHeaders: bestSource.replayHeaders,
        ),
        ExtractFormat(
          url: bestSource.url,
          ext: 'mp3',
          quality: '320k',
          size: null,
          replayHeaders: bestSource.replayHeaders,
        ),
      ];
    } else {
      _audioFormats = [];
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _startDownload(ExtractFormat fmt, bool isAudio) async {
    if (_isSubmitting || _isPlaying) return;

    if (File(fmt.url).isAbsolute) {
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

    setState(() {
      _isSubmitting = true;
      _submittingFormat = fmt;
      _submittingIsAudio = isAudio;
    });

    final l10n = AppLocalizations.of(context)!;
    try {
      final hasAccess = await _ensureDownloadAccess(fmt, isAudio);
      if (!hasAccess || !mounted) return;

      final bool consentOk;
      try {
        consentOk = await LegalComplianceService.instance
            .checkAndShowCopyrightConsent(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.operationFailed),
              action: SnackBarAction(
                label: l10n.pasteRetryAction,
                onPressed: () => _startDownload(fmt, isAudio),
              ),
            ),
          );
        }
        return;
      }
      if (!consentOk || !mounted) return;

      try {
        await DownloadNotificationPermissionPrompt.prepareForDownload(
          context,
          ref,
        );
      } catch (_) {}
      if (!mounted) return;

      final taskId = TaskIdGenerator.generateId();
      final oneVideoProAccess = await _reserveAccessForDownload(
        fmt,
        isAudio,
        taskId,
      );
      if (oneVideoProAccess == null || !mounted) return;

      final subscriptionNotifier = ref.read(subscriptionProvider.notifier);
      try {
        await ref
            .read(downloadsListProvider.notifier)
            .add(
              DownloadTask(
                id: taskId,
                url: fmt.url,
                title:
                    widget.videoTitle != null && widget.videoTitle!.isNotEmpty
                    ? widget.videoTitle!
                    : l10n.browserVideoFrom(widget.siteName),
                httpHeaders: fmt.replayHeaders,
                mediaType: isAudio
                    ? DownloadMediaType.audio
                    : DownloadMediaType.video,
                audioBitrate: isAudio ? fmt.quality : '128k',
                hasOneVideoProAccess: oneVideoProAccess,
              ),
            );
        if (oneVideoProAccess) {
          await subscriptionNotifier.resolveVideoProPassReservation(
            taskId: taskId,
            taskExists: true,
          );
        }
      } catch (e, st) {
        debugPrint('Download insertion failed: $e\n$st');
        if (oneVideoProAccess) {
          await subscriptionNotifier.resolveVideoProPassReservation(
            taskId: taskId,
            taskExists: false,
          );
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.downloadsFailed),
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final navigatorContext = navigator.context;
      navigator.pop(true);

      if (navigatorContext.mounted) {
        BatteryOptimizationService.instance.showDialogIfNeeded(
          navigatorContext,
          fileSizeMb: fmt.size,
        );
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isAudio
                ? l10n.downloadOptionsAudioStarted
                : l10n.downloadOptionsVideoStarted,
          ),
          action: SnackBarAction(
            label: l10n.downloadOptionsViewProgress,
            onPressed: () {
              ScaffoldMessenger.of(navigatorContext).hideCurrentSnackBar();
              final onViewProgress = widget.onViewProgress;
              if (onViewProgress != null) {
                onViewProgress();
              } else {
                ref.read(tabIndexProvider.notifier).setIndex(1);
              }
            },
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submittingFormat = null;
          _submittingIsAudio = null;
        });
      }
    }
  }

  Future<bool> _ensureDownloadAccess(ExtractFormat format, bool isAudio) async {
    var subscription = ref.read(subscriptionProvider);
    if (!subscription.isEntitlementLoaded || subscription.entitlementLoadFailed) {
      return false;
    }
    final requiresPro = isAudio
        ? FeatureGate.isPremiumAudioQuality(format.quality)
        : FeatureGate.isProVideoFormat(format);

    if (requiresPro && !subscription.isPro && !subscription.hasVideoProPass) {
      final acquired = await FeatureGate.requestVideoDownloadAccess(context);
      if (!acquired || !mounted) return false;
      subscription = ref.read(subscriptionProvider);
    }

    if (subscription.isPro || subscription.hasVideoProPass) return true;

    return isAudio
        ? FeatureGate.canUseAudioQuality(subscription, format.quality)
        : FeatureGate.canUseVideoFormat(subscription, format);
  }

  Future<bool?> _reserveAccessForDownload(
    ExtractFormat format,
    bool isAudio,
    String taskId,
  ) async {
    var subscription = ref.read(subscriptionProvider);
    if (!subscription.isEntitlementLoaded || subscription.entitlementLoadFailed) {
      return null;
    }
    if (subscription.isPro) return false;

    if (subscription.hasVideoProPass) {
      final consumed = await ref
          .read(subscriptionProvider.notifier)
          .reserveVideoProPass(taskId);
      if (consumed) return true;
      subscription = ref.read(subscriptionProvider);
    }

    final allowed = isAudio
        ? FeatureGate.canUseAudioQuality(subscription, format.quality)
        : FeatureGate.canUseVideoFormat(subscription, format);
    return allowed ? false : null;
  }

  Future<void> _retryEntitlementLoad() async {
    if (_isRetryingEntitlement) return;
    setState(() => _isRetryingEntitlement = true);
    try {
      await ref.read(purchaseServiceProvider).initialize();
    } catch (_) {
      // PurchaseService records the failed reconciliation in subscription
      // state; this surface only needs to remain retryable.
    } finally {
      if (mounted) setState(() => _isRetryingEntitlement = false);
    }
  }

  @visibleForTesting
  bool get isPlayingForTesting => _isPlaying;

  @visibleForTesting
  Future<void> playDirectlyForTesting(ExtractFormat fmt) => _playDirectly(fmt);

  Future<void> _playDirectly(ExtractFormat fmt) async {
    if (_isSubmitting || _isPlaying) return;
    setState(() => _isPlaying = true);
    try {
      if (widget.onPlay != null) {
        await widget.onPlay!(context, fmt);
      } else {
        final l10n = AppLocalizations.of(context)!;
        final rootNavigator = Navigator.of(context, rootNavigator: true);
        Navigator.of(context).pop();
        await rootNavigator.push(
          MaterialPageRoute<void>(
            builder: (routeContext) => widget.playerBuilder != null
                ? widget.playerBuilder!(
                    routeContext,
                    fmt.url,
                    widget.videoTitle ?? l10n.downloadOptionsStreamingTitle,
                    fmt.replayHeaders,
                  )
                : PlayerScreen(
                    filePath: fmt.url, // MediaKit supports network URL
                    title:
                        widget.videoTitle ?? l10n.downloadOptionsStreamingTitle,
                    httpHeaders: fmt.replayHeaders,
                  ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPlaying = false);
      }
    }
  }

  Widget _buildList(List<ExtractFormat> list, bool isAudio) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final subscription = ref.watch(subscriptionProvider);
    if (!subscription.isEntitlementLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (subscription.entitlementLoadFailed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(UiSpacing.standard),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.operationFailed,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: UiSpacing.related),
              OutlinedButton(
                onPressed: _isRetryingEntitlement
                    ? null
                    : _retryEntitlementLoad,
                child: _isRetryingEntitlement
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.actionRetry),
              ),
            ],
          ),
        ),
      );
    }
    if (list.isEmpty) {
      return Center(
        child: Text(
          l10n.downloadOptionsNoFormats,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: UiSpacing.compact),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: UiSpacing.related),
      itemBuilder: (ctx, idx) {
        final fmt = list[idx];
        final isProFormat = isAudio
            ? FeatureGate.isPremiumAudioQuality(fmt.quality)
            : FeatureGate.isProVideoFormat(fmt);
        final hasProFormatAccess =
            subscription.isPro || subscription.hasVideoProPass;
        String displayTitle;
        if (isAudio) {
          if (fmt.quality == '128k') {
            displayTitle = l10n.downloadOptionsAudioStandard;
          } else if (fmt.quality == '256k') {
            displayTitle = l10n.downloadOptionsAudioHigh;
          } else {
            displayTitle = l10n.downloadOptionsAudioStudio;
          }
        } else {
          final hint = fmt.displayHint ?? fmt.quality;
          final resolution = _resolutionLabel(hint);
          final format = _formatLabel(fmt.ext);
          displayTitle = resolution == null
              ? format ?? l10n.downloadOptionsDetectedStream
              : format == null
              ? resolution
              : '$resolution ($format)';
        }

        final details = <String>[
          if (!isAudio && _formatLabel(fmt.ext) != null)
            l10n.downloadOptionsFormat(_formatLabel(fmt.ext)!),
          if (!isAudio &&
              _resolutionLabel(fmt.displayHint ?? fmt.quality) != null)
            l10n.downloadOptionsResolution(
              _resolutionLabel(fmt.displayHint ?? fmt.quality)!,
            ),
          if (fmt.size != null && fmt.size! > 0)
            l10n.downloadOptionsEstimatedSize(fmt.size!),
          isProFormat && !hasProFormatAccess
              ? l10n.downloadOptionsRequiresAccess
              : l10n.downloadOptionsIncluded,
        ];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: UiSpacing.standard),
          child: Material(
            key: ValueKey('quality-option-${isAudio ? 'audio' : 'video'}-$idx'),
            color: isProFormat && !hasProFormatAccess
                ? VidKitColors.proSurface
                : colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UiRadius.card),
              side: BorderSide(
                color: isProFormat && !hasProFormatAccess
                    ? VidKitColors.pro
                    : colors.outline,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          displayTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ),
                      if (isProFormat) ...[
                        const SizedBox(width: UiSpacing.compact),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: VidKitColors.pro,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'PRO',
                            style: TextStyle(
                              color: VidKitColors.ink,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: UiSpacing.compact),
                  Text(
                    details.join(' • '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: UiSpacing.related),
                  Builder(
                    builder: (context) {
                      final isBusy = _isSubmitting || _isPlaying;
                      final isSubmittingThis =
                          _isSubmitting &&
                          _submittingFormat == fmt &&
                          _submittingIsAudio == isAudio;
                      return Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: UiSpacing.compact,
                          runSpacing: UiSpacing.compact,
                          children: [
                            OutlinedButton.icon(
                              onPressed: isBusy
                                  ? null
                                  : () => _playDirectly(fmt),
                              icon: const Icon(Icons.play_circle_outline),
                              label: Text(l10n.actionPlay),
                            ),
                            FilledButton.icon(
                              onPressed: isBusy
                                  ? null
                                  : () => _startDownload(fmt, isAudio),
                              icon: isSubmittingThis
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.download),
                              label: Text(l10n.pasteDownloadAction),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String? _formatLabel(String ext) {
    final normalized = ext.trim().toLowerCase();
    if (normalized.isEmpty || normalized == 'unknown') return null;
    return normalized.toUpperCase();
  }

  String? _resolutionLabel(String quality) {
    final normalized = quality.trim();
    if (normalized.isEmpty || normalized.toLowerCase() == 'unknown') {
      return null;
    }
    return normalized;
  }

  String _durationLabel(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0
        ? '$hours:$minutes:$seconds'
        : '${duration.inMinutes}:$seconds';
  }

  Widget _buildMediaSummary() {
    final title = widget.videoTitle?.trim();
    final details = <String>[
      if (widget.duration != null) _durationLabel(widget.duration!),
      widget.siteName,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        UiSpacing.standard,
        0,
        UiSpacing.standard,
        UiSpacing.related,
      ),
      child: Row(
        children: [
          if (widget.thumbnailUrl?.isNotEmpty ?? false) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(UiRadius.control),
              child: Image.network(
                widget.thumbnailUrl!,
                width: 72,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: UiSpacing.related),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null && title.isNotEmpty)
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                Text(
                  details.join(' • '),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SafeArea(
      child: Material(
        color: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UiRadius.large),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              Text(
                AppLocalizations.of(context)!.browserDownloadOptionsTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: UiSpacing.compact),
              _buildMediaSummary(),
              TabBar(
                controller: _tabController,
                labelColor: colors.primary,
                unselectedLabelColor: colors.onSurfaceVariant,
                indicatorColor: colors.primary,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.video_library),
                    text: AppLocalizations.of(context)!.downloadOptionsVideoTab,
                  ),
                  Tab(
                    icon: const Icon(Icons.audiotrack),
                    text: AppLocalizations.of(context)!.downloadOptionsAudioTab,
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(_videoFormats, false),
                    _buildList(_audioFormats, true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

