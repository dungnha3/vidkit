import 'dart:async';
import 'dart:ui';
import 'dart:io';
import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:video_downloader_app/core/providers/theme_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_settings_provider.dart';
import 'package:video_downloader_app/core/providers/locale_provider.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/features/browser/history_screen.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/features/downloads/downloads_screen.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/downloads/paste_and_download_screen.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/onboarding/splash_screen.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/features/settings/help_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/services/social_features_service.dart';
import 'package:video_downloader_app/services/ad_service.dart';

part 'main_shell.dart';

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp(
      title: 'VideoDownloader',
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      themeMode: themeMode,
      theme: ThemeData.light().copyWith(
        primaryColor: const Color(0xFF101A31), // Logo Navy Blue
        scaffoldBackgroundColor: const Color(0xFFF6F8FF), // Logo Light Blue
        colorScheme: const ColorScheme.light().copyWith(
          primary: const Color(0xFF101A31),
          secondary: const Color(0xFF101A31), // Logo Navy Blue
          surface: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 8,
            shadowColor: const Color(0xFF101A31).withValues(alpha: 0.5),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          elevation: 12,
          focusElevation: 12,
          hoverElevation: 12,
        ),
      ),
      darkTheme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFF101A31),
        scaffoldBackgroundColor: const Color(0xFF0B0F19), // Deep dark navy
        colorScheme: const ColorScheme.dark().copyWith(
          primary: const Color(
            0xFFF6F8FF,
          ), // Light color for dark mode contrast
          secondary: const Color(0xFF3B82F6),
          surface: const Color(0xFF151B2C), // Darker surface
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 8,
            shadowColor: const Color(0xFFF6F8FF).withValues(alpha: 0.5),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          elevation: 12,
          focusElevation: 12,
          hoverElevation: 12,
        ),
      ),
      home: const SplashScreenWidget(),
      builder: (context, child) =>
          _VaultConcealment(child: child ?? const SizedBox.shrink()),
      // Define routes for navigation
      routes: {
        '/settings': (context) => const SettingsScreen(),
        '/subscription': (context) => const SubscriptionScreen(),
        '/history': (context) => const HistoryScreen(),
        '/bookmarks': (context) => const BookmarksScreen(),
        '/vault': (context) => const _VaultRouteGuard(),
        '/help': (context) => const HelpScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/paste-download') {
          final sharedUrl = settings.arguments as String?;
          return MaterialPageRoute(
            builder: (context) => PasteAndDownloadScreen(initialUrl: sharedUrl),
          );
        }
        if (settings.name == '/player') {
          final args = settings.arguments as Map<String, dynamic>? ?? {};
          final filePath = args['filePath'] as String?;
          final title = args['title'] as String? ?? 'Player';
          final playlistPaths = args['playlistPaths'] as List<String>?;
          final initialIndex = args['initialIndex'] as int? ?? 0;
          return MaterialPageRoute(
            builder: (context) => PlayerScreen(
              filePath: filePath,
              playlistPaths: playlistPaths,
              initialIndex: initialIndex,
              title: title,
            ),
          );
        }
        return null;
      },
    );
  }
}
