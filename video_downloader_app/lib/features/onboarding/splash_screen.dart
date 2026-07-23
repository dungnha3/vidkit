import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/widgets/app_logo.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class SplashScreenWidget extends ConsumerStatefulWidget {
  const SplashScreenWidget({super.key});

  @override
  ConsumerState<SplashScreenWidget> createState() => _SplashScreenWidgetState();
}

class _SplashScreenWidgetState extends ConsumerState<SplashScreenWidget> with SingleTickerProviderStateMixin {
  late AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();

    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    // Xin quyền thông báo (cho chạy ngầm và tải nền)
    await FlutterForegroundTask.requestNotificationPermission();
    await Permission.notification.request();

    // Đợi hiệu ứng thanh tiến trình chạy xong
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    
    final isOnboardingCompleted = ref.read(onboardingCompletedProvider);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => 
            isOnboardingCompleted ? MainShell() : OnboardingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = Theme.of(context).colorScheme.primary;
    final subtitleColor = Theme.of(context).colorScheme.primary.withValues(alpha: 0.7);
    final progressColor = Theme.of(context).colorScheme.primary;
    final progressBgColor = Theme.of(context).colorScheme.primary.withValues(alpha: 0.2);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Main Content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                const AppLogo(),
                const SizedBox(height: 28),
                Text(
                  AppLocalizations.of(context)?.appTitle ?? 'Video Downloader',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)?.splashSubtitle ?? 'BROWSE · SAVE · ORGANIZE',
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),

          // Progress Bar
          Positioned(
            bottom: 56,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 112,
                height: 4,
                decoration: BoxDecoration(
                  color: progressBgColor,
                  borderRadius: BorderRadius.circular(2),
                ),
                clipBehavior: Clip.hardEdge,
                child: AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, child) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _progressController.value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: progressColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
