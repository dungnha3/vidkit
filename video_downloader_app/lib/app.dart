import 'dart:async';
import 'dart:io';
import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_downloader_app/widgets/file_mutation_recovery_banner.dart';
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
import 'package:video_downloader_app/features/player/providers/player_provider.dart';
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
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/transient_notice.dart';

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
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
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
      onGenerateRoute: onGenerateAppRoute,
    );
  }
}

Route<dynamic>? onGenerateAppRoute(RouteSettings settings) {
  switch (settings.name) {
    case '/settings':
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => const SettingsScreen(),
      );
    case '/subscription':
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => const SubscriptionScreen(),
      );
    case '/history':
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => const HistoryScreen(),
      );
    case '/bookmarks':
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => const BookmarksScreen(),
      );
    case '/vault':
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => const _VaultRouteGuard(),
      );
    case '/help':
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => const HelpScreen(),
      );
    case '/paste-download':
      final sharedUrl = settings.arguments as String?;
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => PasteAndDownloadScreen(initialUrl: sharedUrl),
      );
    case '/player':
      final args = settings.arguments as Map<String, dynamic>? ?? {};
      final filePath = args['filePath'] as String?;
      final title = args['title'] as String? ?? 'Player';
      final playlistPaths = args['playlistPaths'] as List<String>?;
      final initialIndex = args['initialIndex'] as int? ?? 0;
      return MaterialPageRoute(
        settings: settings,
        builder: (context) => PlayerScreen(
          filePath: filePath,
          playlistPaths: playlistPaths,
          initialIndex: initialIndex,
          title: title,
        ),
      );
    default:
      return null;
  }
}
