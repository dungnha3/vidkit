import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

typedef FeedbackEmailLauncher = Future<bool> Function(Uri uri);

Future<bool> _launchFeedbackEmail(Uri uri) {
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

class FeedbackDialog extends StatefulWidget {
  const FeedbackDialog({super.key, this.launchEmail = _launchFeedbackEmail});

  final FeedbackEmailLauncher launchEmail;

  static Future<void> show(
    BuildContext context, {
    FeedbackEmailLauncher launchEmail = _launchFeedbackEmail,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => FeedbackDialog(launchEmail: launchEmail),
    );
  }

  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  static const _supportEmail = 'support@nltdstudio.com';

  final _descriptionController = TextEditingController();
  final Set<int> _selectedOptions = {};
  bool _isSubmitting = false;
  bool _launchFailed = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  bool get _isValid {
    final text = _descriptionController.text.trim();
    return _selectedOptions.isNotEmpty || text.length >= 6;
  }

  List<String> _options(AppLocalizations l10n) => [
    l10n.feedbackIssueMediaDetection,
    l10n.feedbackIssueBrowsing,
    l10n.feedbackIssueAds,
    l10n.feedbackIssueDownloadFailed,
    l10n.feedbackIssueSlowDownload,
    l10n.feedbackIssuePlayback,
    l10n.feedbackIssueVault,
    l10n.feedbackIssueOther,
  ];

  Future<void> _submit(AppLocalizations l10n) async {
    if (!_isValid || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _launchFailed = false;
    });

    final options = _options(l10n);
    final selected = _selectedOptions.map((index) => options[index]).toList();
    final description = _descriptionController.text.trim();
    final sections = <String>[];
    if (selected.isNotEmpty) {
      sections.add(
        '${l10n.feedbackEmailCategoriesLabel}:\n- ${selected.join('\n- ')}',
      );
    }
    if (description.isNotEmpty) {
      sections.add('${l10n.feedbackEmailDetailsLabel}:\n$description');
    }
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {
        'subject': l10n.feedbackEmailSubject,
        'body': sections.join('\n\n'),
      },
    );

    var launched = false;
    try {
      launched = await widget.launchEmail(uri);
    } catch (_) {
      launched = false;
    }
    if (!mounted) return;

    if (launched) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isSubmitting = false;
      _launchFailed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final options = _options(l10n);

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(UiSpacing.section),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.large),
        ),
        titlePadding: const EdgeInsets.fromLTRB(
          UiSpacing.content,
          UiSpacing.content,
          UiSpacing.related,
          UiSpacing.related,
        ),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(UiRadius.card),
              ),
              child: Icon(
                Icons.chat_bubble_outline,
                color: colors.onPrimaryContainer,
                size: 24,
              ),
            ),
            const SizedBox(width: UiSpacing.related),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.feedbackTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const Icon(Icons.close_rounded),
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(
          UiSpacing.content,
          0,
          UiSpacing.content,
          UiSpacing.content,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.feedbackIntro,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: UiSpacing.standard),
                for (var index = 0; index < options.length; index++) ...[
                  Material(
                    key: Key('feedback-option-$index'),
                    color: colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiRadius.card),
                      side: BorderSide(
                        color: _selectedOptions.contains(index)
                            ? colors.primary
                            : colors.outline,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: UiSpacing.related,
                        vertical: 2,
                      ),
                      title: Text(
                        options[index],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      value: _selectedOptions.contains(index),
                      controlAffinity: ListTileControlAffinity.leading,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(UiRadius.card),
                      ),
                      onChanged: _isSubmitting
                          ? null
                          : (selected) {
                              setState(() {
                                _launchFailed = false;
                                if (selected ?? false) {
                                  _selectedOptions.add(index);
                                } else {
                                  _selectedOptions.remove(index);
                                }
                              });
                            },
                    ),
                  ),
                  if (index != options.length - 1)
                    const SizedBox(height: UiSpacing.compact),
                ],
                const SizedBox(height: UiSpacing.standard),
                Text(
                  l10n.feedbackDescriptionLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: UiSpacing.compact),
                TextField(
                  controller: _descriptionController,
                  enabled: !_isSubmitting,
                  maxLines: 3,
                  onChanged: (_) => setState(() => _launchFailed = false),
                  decoration: InputDecoration(
                    hintText: l10n.feedbackDescriptionHint,
                  ),
                ),
                if (_launchFailed) ...[
                  const SizedBox(height: UiSpacing.related),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.feedbackEmailUnavailable,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: UiSpacing.standard),
                SizedBox(
                  key: const Key('feedback-primary-action'),
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: (_isValid && !_isSubmitting)
                        ? () => _submit(l10n)
                        : null,
                    child: _isSubmitting
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              color: colors.onPrimary,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(l10n.feedbackContinueEmail),
                  ),
                ),
                const SizedBox(height: UiSpacing.compact),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(l10n.actionCancel),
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
