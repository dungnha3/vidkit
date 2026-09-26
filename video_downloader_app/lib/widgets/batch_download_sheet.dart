import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/features/browser/batch_download_coordinator.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

/// Bottom sheet listing scanned media with checkboxes for batch download.
class BatchDownloadSheet extends ConsumerStatefulWidget {
  const BatchDownloadSheet({
    required this.items,
    required this.onDownload,
    this.onViewProgress,
    this.onRescan,
    this.sourcePageLabel,
    super.key,
  });
  final List<MediaItem> items;

  /// Dynamic return keeps source compatibility with legacy void callbacks;
  /// production Browser returns [BatchQueueResult].
  final Future<dynamic> Function(List<MediaItem> selected) onDownload;
  final VoidCallback? onViewProgress;
  final VoidCallback? onRescan;
  final String? sourcePageLabel;

  @override
  ConsumerState<BatchDownloadSheet> createState() => _BatchDownloadSheetState();
}

class _BatchDownloadSheetState extends ConsumerState<BatchDownloadSheet> {
  late final Set<int> _selected = {};
  bool _isSubmitting = false;
  bool _preparationFailed = false;
  BatchQueueResult? _result;
  final List<MediaItem> _acceptedItems = [];

  bool get _allSelected => _selected.length == widget.items.length;

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selected.clear();
      } else {
        _selected.addAll(List.generate(widget.items.length, (i) => i));
      }
    });
  }

  IconData _iconFor(MediaType type) {
    switch (type) {
      case MediaType.video:
        return Icons.videocam;
      case MediaType.audio:
        return Icons.audiotrack;
      case MediaType.image:
        return Icons.image;
    }
  }

  Color _colorFor(MediaType type) {
    final colors = Theme.of(context).colorScheme;
    switch (type) {
      case MediaType.video:
        return colors.primary;
      case MediaType.audio:
        return colors.secondary;
      case MediaType.image:
        return colors.tertiary;
    }
  }

  Future<void> _downloadSelected() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _preparationFailed = false;
    });
    try {
      final selected = _selected.map((i) => widget.items[i]).toList();
      final subscription = ref.read(subscriptionProvider);
      if (!FeatureGate.canUseBatchGrab(subscription)) {
        final purchased = await FeatureGate.requestPurchase(context);
        if (!purchased || !mounted) return;
      }

      if (!mounted) return;
      try {
        final raw = await widget.onDownload(selected);
        if (!mounted) return;
        final result = raw is BatchQueueResult
            ? raw
            : BatchQueueResult(accepted: selected, failures: const []);
        if (result.cancelled) {
          setState(() => _result = null);
          return;
        }
        for (final item in result.accepted) {
          if (!_acceptedItems.any((accepted) => accepted.url == item.url)) {
            _acceptedItems.add(item);
          }
        }
        setState(() {
          _result = BatchQueueResult(
            accepted: List.unmodifiable(_acceptedItems),
            failures: result.failures,
          );
          _selected
            ..clear()
            ..addAll(
              result.failures
                  .map((failure) {
                    return widget.items.indexWhere(
                      (item) => item.url == failure.item.url,
                    );
                  })
                  .where((index) => index >= 0),
            );
        });
      } catch (_) {
        if (mounted) setState(() => _preparationFailed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _retryFailures() async {
    final failures = _result?.failures ?? const <BatchQueueFailure>[];
    if (failures.isEmpty || _isSubmitting) return;
    await _downloadSelected();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final useStackedHeader =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return PopScope(
      canPop: !_isSubmitting,
      child: SafeArea(
        top: false,
        child: Semantics(
          container: true,
          label: l10n.batchMediaSheetLabel,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: UiSpacing.related),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (widget.sourcePageLabel != null &&
                  widget.sourcePageLabel!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: UiSpacing.standard,
                  ),
                  child: Text(
                    widget.sourcePageLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              if (_result != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    UiSpacing.standard,
                    UiSpacing.compact,
                    UiSpacing.standard,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _result!.failures.isEmpty
                            ? l10n.batchQueueQueued(_result!.accepted.length)
                            : l10n.batchQueueSummary(
                                _result!.accepted.length,
                                _result!.failures.length,
                              ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _result!.failures.isEmpty
                              ? colors.primary
                              : colors.error,
                        ),
                      ),
                      for (final failure in _result!.failures)
                        Text(
                          failure.item.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              if (_preparationFailed)
                Padding(
                  padding: const EdgeInsets.all(UiSpacing.standard),
                  child: Text(l10n.operationFailed,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  UiSpacing.standard,
                  UiSpacing.standard,
                  UiSpacing.standard,
                  UiSpacing.compact,
                ),
                child: Flex(
                  direction: useStackedHeader ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: useStackedHeader
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  children: [
                    if (!useStackedHeader)
                      Expanded(
                        child: Text(
                          l10n.batchMediaFound(widget.items.length),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      Text(
                        l10n.batchMediaFound(widget.items.length),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (useStackedHeader)
                      const SizedBox(height: UiSpacing.compact),
                    TextButton(
                      onPressed: widget.items.isEmpty ||
                              _isSubmitting ||
                              _result != null
                          ? null
                          : _toggleAll,
                      child: Text(
                        _allSelected
                            ? l10n.batchDeselectAll
                            : l10n.batchSelectAll,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.items.isEmpty)
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(UiSpacing.section),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.batchEmptyState,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          if (widget.onRescan != null) ...[
                            const SizedBox(height: UiSpacing.standard),
                            OutlinedButton(
                              onPressed: widget.onRescan,
                              child: Text(l10n.batchRescan),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: UiSpacing.standard,
                      vertical: UiSpacing.compact,
                    ),
                    itemCount: widget.items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: UiSpacing.compact),
                    itemBuilder: (_, i) {
                      final item = widget.items[i];
                      final checked = _selected.contains(i);
                      return CheckboxListTile(
                        value: checked,
                        onChanged: _result == null && !_isSubmitting
                            ? (_) {
                                setState(() {
                                  checked
                                      ? _selected.remove(i)
                                      : _selected.add(i);
                                });
                              }
                            : null,
                        controlAffinity: ListTileControlAffinity.leading,
                        secondary: Icon(
                          _iconFor(item.type),
                          size: 20,
                          color: _colorFor(item.type),
                        ),
                        tileColor: colors.surfaceContainer,
                        selectedTileColor: colors.primaryContainer,
                        selected: checked,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(UiRadius.card),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: UiSpacing.related,
                          vertical: UiSpacing.compact,
                        ),
                        title: Text(
                          item.fileName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: checked
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  UiSpacing.standard,
                  UiSpacing.compact,
                  UiSpacing.standard,
                  UiSpacing.standard,
                ),
                child: _result == null
                    ? FilledButton.icon(
                        onPressed: (_selected.isEmpty || _isSubmitting)
                            ? null
                            : _downloadSelected,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download),
                        label: Text(
                          l10n.batchDownloadSelected(_selected.length),
                        ),
                      )
                    : Row(
                        children: [
                          if (_result!.failures.isNotEmpty)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : _retryFailures,
                                child: Text(l10n.batchQueueRetry),
                              ),
                            ),
                          if (_result!.failures.isNotEmpty)
                            const SizedBox(width: UiSpacing.compact),
                          if (_result!.failures.isEmpty &&
                              widget.onViewProgress != null)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  widget.onViewProgress!();
                                  Navigator.of(context).pop();
                                },
                                child: Text(l10n.batchViewProgress),
                              ),
                            ),
                          if ((_result!.failures.isEmpty &&
                                  widget.onViewProgress != null) ||
                              _result!.failures.isNotEmpty)
                            const SizedBox(width: UiSpacing.compact),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text(l10n.batchDone),
                            ),
                          ),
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
