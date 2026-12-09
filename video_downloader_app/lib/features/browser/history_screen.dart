import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class HistoryClearDialog extends StatefulWidget {
  const HistoryClearDialog({
    required this.onCancel,
    required this.onClear,
    super.key,
  });

  final VoidCallback onCancel;
  final Future<void> Function() onClear;

  @override
  State<HistoryClearDialog> createState() => _HistoryClearDialogState();
}

class _HistoryClearDialogState extends State<HistoryClearDialog> {
  var _isClearing = false;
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
        _errorMessage = AppLocalizations.of(context)!.operationFailed;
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
        scrollable: true,
        title: Text(l10n.browserHistoryClearTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.browserHistoryClearConfirmation),
            if (_errorMessage != null) ...[
              const SizedBox(height: UiSpacing.related),
              Text(_errorMessage!, style: TextStyle(color: colors.error)),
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
            onPressed: _isClearing ? null : _clear,
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
              minimumSize: const Size(48, 48),
            ),
            child: _isClearing
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onError,
                    ),
                  )
                : Text(l10n.browserHistoryClearAction),
          ),
        ],
      ),
    );
  }
}

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<bool> _removeHistoryItem(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    try {
      await ref.read(historyProvider.notifier).remove(id);
      return true;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.operationFailed),
          ),
        );
      }
      return false;
    }
  }

  void _showClearDialog(BuildContext context, WidgetRef ref) {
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
          if (!context.mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.browserHistoryCleared)));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final historyAsync = ref.watch(historyProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.browserHistory,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          historyAsync.maybeWhen(
            data: (history) => history.isNotEmpty
                ? TextButton(
                    key: const Key('history-clear-button'),
                    onPressed: () => _showClearDialog(context, ref),
                    style: TextButton.styleFrom(foregroundColor: colors.error),
                    child: Text(l10n.browserHistoryClearShort),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: historyAsync.when(
        loading: () => Center(
          child: Semantics(
            label: l10n.browserHistoryLoading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(UiSpacing.section),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.contentLoadFailed,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: UiSpacing.related),
                FilledButton.icon(
                  key: const Key('history-retry-button'),
                  onPressed: () => ref.read(historyProvider.notifier).reload(),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.tabReloadAction),
                ),
              ],
            ),
          ),
        ),
        data: (history) {
          if (history.isEmpty) {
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
                      Icons.history_rounded,
                      size: 56,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    Text(
                      l10n.browserHistoryEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    FilledButton.icon(
                      key: const ValueKey('history-empty-browse'),
                      onPressed: () {
                        ref.read(tabIndexProvider.notifier).setIndex(0);
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      icon: const Icon(Icons.public),
                      label: Text(l10n.guideBrowseAction),
                    ),
                  ],
                ),
              ),
            );
          }

          final groups = groupBrowserHistoryByLocalDate(history);
          final today = DateUtils.dateOnly(DateTime.now());
          final yesterday = today.subtract(const Duration(days: 1));
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              UiSpacing.content,
              UiSpacing.content,
              UiSpacing.content,
              UiSpacing.section,
            ),
            children: [
              for (final group in groups) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    top: UiSpacing.compact,
                    bottom: UiSpacing.related,
                  ),
                  child: Text(
                    group.date == today
                        ? l10n.browserHistoryToday
                        : group.date == yesterday
                        ? l10n.browserHistoryYesterday
                        : MaterialLocalizations.of(context).formatMediumDate(
                            group.date,
                          ),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (final item in group.items) ...[
                  _buildHistoryCard(context, ref, item, l10n, colors),
                  const SizedBox(height: UiSpacing.compact),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    WidgetRef ref,
    BrowserHistoryItem item,
    AppLocalizations l10n,
    ColorScheme colors,
  ) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiRadius.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        background: Semantics(
          label: l10n.browserHistoryRemoveAction,
          child: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: UiSpacing.standard),
            color: colors.error,
            child: Icon(Icons.delete_outline, color: colors.onError),
          ),
        ),
        confirmDismiss: (_) => _removeHistoryItem(context, ref, item.id),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: UiSpacing.related,
            vertical: UiSpacing.compact,
          ),
          title: Text(
            item.title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            item.url,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          leading: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(UiRadius.control),
            ),
            child: SizedBox.square(
              dimension: 32,
              child: Icon(
                Icons.language,
                color: colors.onSurfaceVariant,
                size: 20,
              ),
            ),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close),
            tooltip: l10n.browserHistoryRemoveAction,
            onPressed: () => _removeHistoryItem(context, ref, item.id),
          ),
          onTap: () {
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
        ),
      ),
    );
  }
}
