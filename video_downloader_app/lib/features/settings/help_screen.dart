import 'package:flutter/material.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  var _stepIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final steps = [
      _GuideStep(
        title: l10n.guideBrowseStep1Title,
        description: l10n.guideBrowseStep1Description,
        artwork: _GuideArtworkType.browse,
      ),
      _GuideStep(
        title: l10n.guideBrowseStep2Title,
        description: l10n.guideBrowseStep2Description,
        artwork: _GuideArtworkType.play,
      ),
      _GuideStep(
        title: l10n.guideBrowseStep3Title,
        description: l10n.guideBrowseStep3Description,
        artwork: _GuideArtworkType.download,
      ),
      _GuideStep(
        title: l10n.guidePasteStep1Title,
        description: l10n.guidePasteStep1Description,
        artwork: _GuideArtworkType.copy,
      ),
      _GuideStep(
        title: l10n.guidePasteStep2Title,
        description: l10n.guidePasteStep2Description,
        artwork: _GuideArtworkType.saved,
      ),
    ];
    final step = steps[_stepIndex];
    final isLast = _stepIndex == steps.length - 1;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: UiSpacing.compact,
                  end: UiSpacing.related,
                ),
                child: IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  UiSpacing.section,
                  UiSpacing.compact,
                  UiSpacing.section,
                  UiSpacing.standard,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: Column(
                    key: ValueKey(_stepIndex),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Material(
                        key: const Key('guide-artwork'),
                        color: colors.surface,
                        elevation: 2,
                        shadowColor: VidKitColors.navy.withValues(alpha: 0.18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(UiRadius.large),
                          side: BorderSide(color: colors.outline),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SizedBox(
                          height: 230,
                          width: double.infinity,
                          child: MediaQuery(
                            data: MediaQuery.of(
                              context,
                            ).copyWith(textScaler: TextScaler.noScaling),
                            child: _GuideArtwork(type: step.artwork),
                          ),
                        ),
                      ),
                      const SizedBox(height: UiSpacing.spacious),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: VidKitColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${_stepIndex + 1}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: UiSpacing.related),
                          Expanded(
                            child: Text(
                              step.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: UiSpacing.related),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 48),
                        child: Text(
                          step.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                UiSpacing.section,
                UiSpacing.related,
                UiSpacing.section,
                UiSpacing.section,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var index = 0; index < steps.length; index++)
                        GestureDetector(
                          onTap: () => setState(() => _stepIndex = index),
                          child: AnimatedContainer(
                            key: Key('guide-page-indicator-$index'),
                            duration: const Duration(milliseconds: 150),
                            width: index == _stepIndex ? 22 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: index == _stepIndex
                                  ? colors.primary
                                  : VidKitColors.disabled,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: UiSpacing.section),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: () {
                        if (isLast) {
                          Navigator.maybePop(context);
                          return;
                        }
                        setState(() => _stepIndex++);
                      },
                      child: Text(isLast ? l10n.guideDone : l10n.guideNext),
                    ),
                  ),
                  if (isLast) ...[
                    const SizedBox(height: UiSpacing.compact),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(
                          context,
                          rootNavigator: true,
                        ).pushNamed('/paste-download'),
                        icon: const Icon(Icons.content_paste_rounded),
                        label: Text(l10n.pasteScreenTitle),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _GuideArtworkType { browse, play, download, copy, saved }

class _GuideStep {
  const _GuideStep({
    required this.title,
    required this.description,
    required this.artwork,
  });

  final String title;
  final String description;
  final _GuideArtworkType artwork;
}

class _GuideArtwork extends StatelessWidget {
  const _GuideArtwork({required this.type});

  final _GuideArtworkType type;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      _GuideArtworkType.browse => const _BrowserArtwork(),
      _GuideArtworkType.play => const _VideoArtwork(showDownload: false),
      _GuideArtworkType.download => const _VideoArtwork(showDownload: true),
      _GuideArtworkType.copy => const _PasteArtwork(showPreview: false),
      _GuideArtworkType.saved => const _PasteArtwork(showPreview: true),
    };
  }
}

class _BrowserArtwork extends StatelessWidget {
  const _BrowserArtwork();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ColoredBox(
      color: VidKitColors.navy,
      child: Padding(
        padding: const EdgeInsets.all(UiSpacing.standard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  l10n.guideMockupBrowserTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.more_horiz, color: Colors.white60),
              ],
            ),
            const SizedBox(height: UiSpacing.related),
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.related,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(UiRadius.large),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 18, color: VidKitColors.subtle),
                  const SizedBox(width: UiSpacing.compact),
                  Expanded(
                    child: Text(
                      l10n.browserSearchHint,
                      style: const TextStyle(color: VidKitColors.subtle),
                    ),
                  ),
                  const CircleAvatar(
                    radius: 16,
                    backgroundColor: VidKitColors.primary,
                    child: Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: UiSpacing.standard),
            Expanded(
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: UiSpacing.compact,
                crossAxisSpacing: UiSpacing.compact,
                children: List.generate(
                  6,
                  (_) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(UiRadius.card),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoArtwork extends StatelessWidget {
  const _VideoArtwork({required this.showDownload});

  final bool showDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(UiSpacing.standard),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 36,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: UiSpacing.related,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(UiRadius.control),
                  ),
                  child: Text(
                    l10n.guideMockupVideoSites,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
              ),
              const SizedBox(width: UiSpacing.compact),
              Icon(Icons.more_horiz, color: colors.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: UiSpacing.related),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: VidKitColors.ink,
                      borderRadius: BorderRadius.circular(UiRadius.card),
                      gradient: const LinearGradient(
                        colors: [VidKitColors.navyRaised, VidKitColors.ink],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Center(
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.black38,
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),
                if (showDownload)
                  const PositionedDirectional(
                    end: UiSpacing.related,
                    bottom: UiSpacing.related,
                    child: Material(
                      color: VidKitColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(UiRadius.overlay),
                        ),
                      ),
                      child: SizedBox.square(
                        dimension: 52,
                        child: Icon(
                          Icons.download_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PasteArtwork extends StatelessWidget {
  const _PasteArtwork({required this.showPreview});

  final bool showPreview;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(UiSpacing.standard),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(UiRadius.overlay),
            ),
            child: Icon(
              showPreview ? Icons.check_rounded : Icons.content_copy_rounded,
              color: showPreview ? VidKitColors.success : VidKitColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: UiSpacing.standard),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: UiSpacing.related),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(UiRadius.card),
              border: Border.all(color: colors.outline),
            ),
            child: Row(
              children: [
                Icon(Icons.link_rounded, color: colors.onSurfaceVariant),
                const SizedBox(width: UiSpacing.compact),
                Expanded(
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showPreview) ...[
            const SizedBox(height: UiSpacing.related),
            Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: VidKitColors.primary,
                borderRadius: BorderRadius.circular(UiRadius.card),
              ),
              child: const Icon(Icons.download_rounded, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }
}
