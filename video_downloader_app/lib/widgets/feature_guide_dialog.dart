import 'package:flutter/material.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class FeatureGuideDialog extends StatefulWidget {
  static final Set<String> _presentingGuideIds = <String>{};
  final FeatureGuideSet guideSet;

  const FeatureGuideDialog({super.key, required this.guideSet});

  static Future<void> show(BuildContext context, FeatureGuideSet guideSet) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => FeatureGuideDialog(guideSet: guideSet),
    );
  }

  static Future<void> showFirstTime(
    BuildContext context,
    FeatureGuideSet guideSet,
  ) async {
    if (_presentingGuideIds.contains(guideSet.id) ||
        await SettingsService.hasShownFeatureGuide(guideSet.id)) {
      return;
    }
    _presentingGuideIds.add(guideSet.id);
    await SettingsService.setFeatureGuideShown(guideSet.id);
    if (!context.mounted) {
      _presentingGuideIds.remove(guideSet.id);
      return;
    }
    try {
      await show(context, guideSet);
    } finally {
      _presentingGuideIds.remove(guideSet.id);
    }
  }

  @override
  State<FeatureGuideDialog> createState() => _FeatureGuideDialogState();
}

class _FeatureGuideDialogState extends State<FeatureGuideDialog> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < widget.guideSet.steps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.guideSet.steps;
    final l10n = AppLocalizations.of(context)!;
    final isLastPage = _currentPage == steps.length - 1;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final availableHeight = MediaQuery.sizeOf(context).height - 48;
    final dialogHeight = availableHeight.clamp(0.0, 620.0);

    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: UiSpacing.standard,
        vertical: UiSpacing.section,
      ),
      child: SizedBox(
        key: const Key('feature-guide-surface'),
        width: 380,
        height: dialogHeight,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(
                top: UiSpacing.compact,
                right: UiSpacing.compact,
                left: UiSpacing.standard,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(widget.guideSet.icon, size: 20, color: colors.primary),
                  const SizedBox(width: UiSpacing.compact),
                  Expanded(
                    child: Text(
                      widget.guideSet.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    icon: Icon(
                      Icons.close,
                      color: colors.onSurfaceVariant,
                      size: 22,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: steps.length,
                onPageChanged: (page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemBuilder: (context, index) {
                  final step = steps[index];
                  return Semantics(
                    container: true,
                    label: '${step.title}. ${step.description}',
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: UiSpacing.standard,
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: UiSpacing.compact),
                          SizedBox(
                            height: textScale > 1.3 ? 140 : 260,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                UiRadius.card,
                              ),
                              child: step.mockupWidget,
                            ),
                          ),
                          const SizedBox(height: UiSpacing.standard),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: FittedBox(
                                    child: Text(
                                      '${step.stepNumber}',
                                      style: textTheme.labelLarge?.copyWith(
                                        color: colors.onPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: UiSpacing.related),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      step.title,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: UiSpacing.compact),
                                    Text(
                                      step.description,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: UiSpacing.standard),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(
                left: UiSpacing.standard,
                right: UiSpacing.standard,
                bottom: UiSpacing.standard,
                top: UiSpacing.compact,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      steps.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? colors.primary
                              : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: UiSpacing.standard),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _onNext,
                      child: Text(
                        isLastPage ? l10n.guideDone : l10n.guideNext,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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
