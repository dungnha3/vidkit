import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.isTutorialOnly = false});
  final bool isTutorialOnly;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _agreedToTerms = false;
  bool _shareDiagnostics = false;
  bool _isSubmitting = false;

  late AnimationController _bgAnimationController;

  @override
  void initState() {
    super.initState();
    _bgAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bgAnimationController.dispose();
    super.dispose();
  }

  List<_SlideData> _getSlides(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      _SlideData(
        title: l10n.slide1Title,
        description: l10n.slide1Desc,
        icon: Icons.language_rounded,
        color: const Color(0xFF2F6BFF),
      ),
      _SlideData(
        title: l10n.slide2Title,
        description: l10n.slide2Desc,
        icon: Icons.play_circle_outline_rounded,
        color: const Color(0xFF17A673),
      ),
      _SlideData(
        title: l10n.slide3Title,
        description: l10n.slide3Desc,
        icon: Icons.download_for_offline_rounded,
        color: const Color(0xFFD9A441),
      ),
    ];
  }

  Future<void> _completeOnboarding() async {
    if (_isSubmitting) return;

    if (widget.isTutorialOnly) {
      Navigator.of(context).pop();
      return;
    }

    if (!_agreedToTerms) {
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.onboardingAgreePrompt,
            style: TextStyle(color: colors.onError),
          ),
          backgroundColor: colors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ref.read(analyticsEnabledProvider.notifier).toggle(_shareDiagnostics);
      await ref.read(onboardingCompletedProvider.notifier).setCompleted(true);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (context) => const MainShell()),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final colors = Theme.of(context).colorScheme;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.operationFailed,
            style: TextStyle(color: colors.onError),
          ),
          backgroundColor: colors.error,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: l10n.pasteRetryAction,
            textColor: colors.onError,
            onPressed: () => _completeOnboarding(),
          ),
        ),
      );
    }
  }

  void _showFinalStep() {
    _pageController.animateToPage(
      _getSlides(context).length - 1,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final slides = _getSlides(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: _currentPage < slides.length - 1
                        ? TextButton(
                            key: const ValueKey('onboarding-skip'),
                            onPressed: _isSubmitting ? null : _showFinalStep,
                            style: TextButton.styleFrom(
                              foregroundColor:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            child: Text(l10n.onboardingSkip),
                          )
                        : const SizedBox(width: 48),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemCount: slides.length,
                  itemBuilder: (context, index) => _buildSlide(slides[index]),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * 0.62,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    28,
                    UiSpacing.compact,
                    28,
                    UiSpacing.spacious,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        container: true,
                        label: l10n.onboardingStepProgress(
                          _currentPage + 1,
                          slides.length,
                        ),
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              slides.length,
                              (index) => AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                height: 6,
                                width: _currentPage == index ? 22 : 6,
                                decoration: BoxDecoration(
                                  color: _currentPage == index
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).colorScheme.outline,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: UiSpacing.section),
                      if (!widget.isTutorialOnly &&
                          _currentPage == slides.length - 1)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: UiSpacing.standard,
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Semantics(
                                    label: l10n.onboardingTermsAgree.trim(),
                                    child: Checkbox(
                                      value: _agreedToTerms,
                                      onChanged: _isSubmitting
                                          ? null
                                          : (val) => setState(
                                              () => _agreedToTerms = val ?? false,
                                            ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      runSpacing: 2,
                                      children: [
                                        Text(
                                          l10n.onboardingTermsAgree,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 2,
                                            ),
                                            minimumSize: const Size(0, 36),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          onPressed: () =>
                                              LegalComplianceService.instance
                                                  .showTermsOfService(context),
                                          child: Text(l10n.onboardingTerms),
                                        ),
                                        Text(
                                          l10n.onboardingTermsConnector,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 2,
                                            ),
                                            minimumSize: const Size(0, 36),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          onPressed: () =>
                                              LegalComplianceService.instance
                                                  .showPrivacyPolicy(context),
                                          child: Text(l10n.onboardingPrivacy),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _shareDiagnostics,
                                onChanged: _isSubmitting
                                    ? null
                                    : (value) =>
                                        setState(() => _shareDiagnostics = value),
                                title: Text(l10n.diagnosticsConsentTitle),
                                subtitle: Text(l10n.diagnosticsConsentSubtitle),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor:
                                Theme.of(context).colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () {
                                  if (_currentPage == slides.length - 1) {
                                    _completeOnboarding();
                                  } else {
                                    _pageController.nextPage(
                                      duration: const Duration(milliseconds: 400),
                                      curve: Curves.easeInOut,
                                    );
                                  }
                                },
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _currentPage == slides.length - 1
                                      ? l10n.onboardingStart
                                      : l10n.onboardingNext,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(_SlideData slide) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight > UiSpacing.section * 2
                ? constraints.maxHeight
                : 0,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                key: const ValueKey('onboarding-icon-tile'),
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: slide.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Center(
                  child: Icon(slide.icon, size: 52, color: slide.color),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                  height: 1.2,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                slide.description,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  _SlideData({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}
