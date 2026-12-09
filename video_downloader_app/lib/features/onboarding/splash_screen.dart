import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/widgets/app_logo.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class SplashScreenWidget extends ConsumerStatefulWidget {
  const SplashScreenWidget({super.key});

  @override
  ConsumerState<SplashScreenWidget> createState() => _SplashScreenWidgetState();
}

class _SplashScreenWidgetState extends ConsumerState<SplashScreenWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _progressController;
  ProviderSubscription<AsyncValue<bool>>? _onboardingSubscription;
  bool _minSplashDurationElapsed = false;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();

    _onboardingSubscription = ref.listenManual<AsyncValue<bool>>(
      onboardingCompletedProvider,
      (previous, next) {
        if (mounted) {
          _checkAndNavigate();
        }
      },
      fireImmediately: true,
    );

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() {
          _minSplashDurationElapsed = true;
        });
        _checkAndNavigate();
      }
    });
  }

  void _checkAndNavigate() {
    if (!mounted || _isNavigating || !_minSplashDurationElapsed) return;

    final onboardingState = ref.read(onboardingCompletedProvider);
    if (onboardingState.isLoading || onboardingState.hasError) return;

    final isOnboardingCompleted = onboardingState.value ?? false;
    _isNavigating = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            isOnboardingCompleted ? const MainShell() : const OnboardingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _retryInitialization() {
    ref.read(onboardingCompletedProvider.notifier).reload();
  }

  @override
  void dispose() {
    _onboardingSubscription?.close();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final onboardingState = ref.watch(onboardingCompletedProvider);
    final hasError = onboardingState.hasError;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.4),
            radius: 1.2,
            colors: [
              Color(0xFF1E50E0),
              Color(0xFF0F1B3D),
            ],
            stops: [0.0, 0.7],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiSpacing.standard),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                const AppLogo(size: 104, withShadow: true),
                const SizedBox(height: 24),
                Text(
                  'VidKit',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n?.splashSubtitle ?? 'BROWSE · SAVE · ORGANIZE',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                if (hasError) ...[
                  Text(
                    l10n?.contentLoadFailed ?? 'Content could not be loaded.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.error,
                    ),
                  ),
                  const SizedBox(height: UiSpacing.compact),
                  TextButton.icon(
                    key: const ValueKey('splash-retry-button'),
                    onPressed: _retryInitialization,
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                    label: Text(
                      l10n?.pasteRetryAction ?? 'Retry',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 48),
                ] else ...[
                  SizedBox(
                    width: 160,
                    child: AnimatedBuilder(
                      animation: _progressController,
                      builder: (context, child) {
                        return LinearProgressIndicator(
                          value: _progressController.value,
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(2),
                          color: Colors.white.withValues(alpha: 0.8),
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
