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
      builder: (context, child) => _VaultConcealment(
        child: child ?? const SizedBox.shrink(),
      ),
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

class _VaultRouteGuard extends StatefulWidget {
  const _VaultRouteGuard();

  @override
  State<_VaultRouteGuard> createState() => _VaultRouteGuardState();
}

class _VaultRouteGuardState extends State<_VaultRouteGuard> {
  late final Future<bool> _authorization = VaultAccessController.instance
      .requireUnlocked(operation: VaultOperation.list);
  bool _handledDenial = false;

  void _returnToFiles() {
    if (_handledDenial) return;
    _handledDenial = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell(initialTabIndex: 2)),
        (_) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _authorization,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.data == true) return const VaultScreen();
          _returnToFiles();
        }
        return const Scaffold(
          backgroundColor: Color(0xFF090D14),
          body: Center(
            child: Icon(Icons.lock, color: Color(0xFFFF3B30), size: 48),
          ),
        );
      },
    );
  }
}

class _VaultConcealment extends StatefulWidget {
  const _VaultConcealment({required this.child});

  final Widget child;

  @override
  State<_VaultConcealment> createState() => _VaultConcealmentState();
}

class _VaultConcealmentState extends State<_VaultConcealment> {
  final _access = VaultAccessController.instance;

  @override
  void initState() {
    super.initState();
    _access.addListener(_onAccessChanged);
  }

  @override
  void dispose() {
    _access.removeListener(_onAccessChanged);
    super.dispose();
  }

  void _onAccessChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final conceal = _access.isConcealed && _access.hasSensitiveSurface;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (conceal) const ColoredBox(color: Color(0xFF090D14)),
      ],
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, this.initialTabIndex});

  final int? initialTabIndex;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  StreamSubscription? _intentDataStreamSubscription;
  final _navKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];
  final List<DownloadTask> _completedTasksQueue = [];
  Timer? _queueClearTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialTabIndex = widget.initialTabIndex;
    if (initialTabIndex != null) {
      ref.read(tabIndexProvider.notifier).setIndex(initialTabIndex);
    }

    if (!kIsWeb) {
      _intentDataStreamSubscription = ReceiveSharingIntent.instance
          .getMediaStream()
          .listen(
            (value) {
              if (value.isNotEmpty && mounted) {
                // Navigate to paste-download with shared URL
                final sharedUrl = value.first.path;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  Navigator.pushNamed(
                    context,
                    '/paste-download',
                    arguments: sharedUrl,
                  );
                });
              }
            },
            onError: (err) {
              debugPrint('getIntentDataStream error: $err');
            },
          );

      ReceiveSharingIntent.instance.getInitialMedia().then((value) {
        if (value.isNotEmpty && mounted) {
          final sharedUrl = value.first.path;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushNamed(
              context,
              '/paste-download',
              arguments: sharedUrl,
            );
          });
        }
      });
    }
  }

  @override
  void dispose() {
    // Remove observer
    WidgetsBinding.instance.removeObserver(this);
    _intentDataStreamSubscription?.cancel();
    super.dispose();
  }

  // FIXED: This method is called when app lifecycle changes (e.g., resume)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final vaultAccess = VaultAccessController.instance;
    final isExpectedBiometricPrompt =
        state == AppLifecycleState.inactive &&
        vaultAccess.isBiometricPromptActive;
    vaultAccess.handleLifecycleState(state);
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (!isExpectedBiometricPrompt) _dismissSensitiveVaultRoutes();
    } else if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  void _dismissSensitiveVaultRoutes() {
    final access = VaultAccessController.instance;
    if (!access.hasSensitiveSurface) return;
    Navigator.of(context, rootNavigator: true).popUntil(
      (route) => route.settings.name == '/vault' || route.isFirst,
    );
  }

  // FIXED: New helper method to check and show clipboard prompt
  Future<void> _checkClipboard() async {
    final enabled = ref.read(clipboardSniffingProvider);
    if (!enabled) return;

    final clipboardText = await ClipboardService.getClipboardText();
    if (clipboardText != null &&
        ClipboardService.hasVideoUrl(clipboardText) &&
        mounted) {
      final domain = Uri.tryParse(clipboardText)?.host ?? 'link';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1E293B),
          content: Text(
            'PhÃ¡t hiá»‡n liÃªn káº¿t trong bá»™ nhá»› táº¡m: $domain',
            style: const TextStyle(color: Colors.white),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(12),
          action: SnackBarAction(
            label: 'Má»ž',
            textColor: Theme.of(context).colorScheme.primary,
            onPressed: () {
              // Navigate to browser tab and load URL
              ref.read(tabIndexProvider.notifier).setIndex(0);
              final activeTabId = ref.read(activeTabIdProvider);
              final webViewController = ref.read(webViewControllerProvider);

              if (webViewController != null) {
                webViewController.loadUrl(
                  urlRequest: URLRequest(url: WebUri(clipboardText)),
                );
              } else if (activeTabId != null) {
                // If controller not ready, update the URL for when it is created
                ref
                    .read(tabsProvider.notifier)
                    .updateUrl(activeTabId, clipboardText);
              }
            },
          ),
        ),
      );
    }
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isSelected,
    required int badgeCount,
  }) {
    const activeColor = Color(0xFFA9BBFF);
    const inactiveColor = Color(0xFF717182);
    return GestureDetector(
      onTap: () => ref.read(tabIndexProvider.notifier).setIndex(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 80,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF1B2230)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: isSelected ? activeColor : inactiveColor,
                    size: 20,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? activeColor : inactiveColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (badgeCount > 0)
              Positioned(
                top: 4,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: activeColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.3),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Center(
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Color(0xFF090D14),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    final tabIndex = ref.watch(tabIndexProvider);
    final detectedCount = ref.watch(detectedMediaProvider).length;

    final downloads = ref.watch(downloadsListProvider);
    final activeDownloads = downloads
        .where(
          (d) =>
              d.status.value == DownloadStatus.running ||
              d.status.value == DownloadStatus.starting ||
              d.status.value == DownloadStatus.queued,
        )
        .length;

    // Listen for download completion
    ref.listen<List<DownloadTask>>(downloadsListProvider, (previous, next) {
      if (previous == null) return;
      var newlyCompleted = false;
      for (final nextTask in next) {
        final prevTask = previous.firstWhereOrNull((t) => t.id == nextTask.id);
        if (nextTask.status.value == DownloadStatus.completed &&
            (prevTask == null ||
                prevTask.status.value != DownloadStatus.completed)) {
          newlyCompleted = true;
          if (!_completedTasksQueue.any((t) => t.id == nextTask.id)) {
            _completedTasksQueue.add(nextTask);
          }
        }
      }
      if (newlyCompleted && _completedTasksQueue.isNotEmpty) {
        _showCompletionNotification(_completedTasksQueue.last);
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // 0. Check if root navigator can pop (like settings/history screens)
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }

        // 1. Check if nested navigator can pop
        final currentNavKey = _navKeys[tabIndex];
        if (currentNavKey.currentState?.canPop() == true) {
          currentNavKey.currentState?.pop();
          return;
        }

        // 2. Check if webview can go back
        if (tabIndex == 0) {
          final activeTabId = ref.read(activeTabIdProvider);
          if (activeTabId != null) {
            final controller = ref
                .read(tabsProvider.notifier)
                .getController(activeTabId);
            if (controller != null && await controller.canGoBack()) {
              controller.goBack();
              return;
            }
          }
        }

        // 3. Switch back to browser tab if in downloads/files tab
        if (tabIndex != 0) {
          ref.read(tabIndexProvider.notifier).setIndex(0);
          return;
        }

        // 4. Clean exit
        SystemNavigator.pop();
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: tabIndex,
          children: [
            Navigator(
              key: _navKeys[0],
              onGenerateRoute: (route) => MaterialPageRoute(
                settings: route,
                builder: (context) => const BrowserScreen(),
              ),
            ),
            Navigator(
              key: _navKeys[1],
              onGenerateRoute: (route) => MaterialPageRoute(
                settings: route,
                builder: (context) => const DownloadsScreen(),
              ),
            ),
            Navigator(
              key: _navKeys[2],
              onGenerateRoute: (route) => MaterialPageRoute(
                settings: route,
                builder: (context) => const FilesScreen(),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF101722).withValues(alpha: 0.96),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          child: ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: SafeArea(
                top: false,
                child: Container(
                  height: 72,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNavItem(
                        index: 0,
                        icon: Icons.home,
                        label: AppLocalizations.of(context)!.navBrowser,
                        isSelected: tabIndex == 0,
                        badgeCount: detectedCount,
                      ),
                      _buildNavItem(
                        index: 1,
                        icon: Icons.download,
                        label: AppLocalizations.of(context)!.navDownloads,
                        isSelected: tabIndex == 1,
                        badgeCount: activeDownloads,
                      ),
                      _buildNavItem(
                        index: 2,
                        icon: Icons.folder,
                        label: AppLocalizations.of(context)!.navVault,
                        isSelected: tabIndex == 2,
                        badgeCount: 0,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCompletionNotification(DownloadTask task) {
    _queueClearTimer?.cancel();
    _queueClearTimer = Timer(
      const Duration(seconds: 11),
      _completedTasksQueue.clear,
    );

    final additionalCount = _completedTasksQueue.length - 1;
    final displayText = additionalCount > 0
        ? 'Đã tải xong: ${task.title}\nvà +$additionalCount video khác'
        : 'Đã tải xong: ${task.title}';

    // Show interstitial ad if applicable
    final subscription = ref.read(subscriptionProvider);
    AdService.instance.showInterstitialAfterDownload(
      subscription: subscription,
    );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
        padding: const EdgeInsets.all(16),
        duration: const Duration(seconds: 10),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Color(0xFF10B981),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    displayText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildNotificationButton(
                  icon: Icons.play_arrow,
                  label: 'PhÃ¡t',
                  onTap: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    _completedTasksQueue.clear();
                    if (task.filePath != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PlayerScreen(
                            filePath: task.filePath!,
                            title: task.title,
                          ),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(width: 8),
                _buildNotificationButton(
                  icon: Icons.share,
                  label: 'Chia sáº»',
                  onTap: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    _completedTasksQueue.clear();
                    if (task.filePath != null) {
                      SocialFeaturesService.instance.showShareSheet(
                        context,
                        filePath: task.filePath!,
                        title: task.title,
                      );
                    }
                  },
                ),
                const SizedBox(width: 8),
                _buildNotificationButton(
                  icon: Icons.lock,
                  label: 'Báº£o máº­t',
                  onTap: () async {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    final subscription = ref.read(subscriptionProvider);
                    if (FeatureGate.canUseVault(subscription)) {
                      if (task.filePath != null) {
                        final file = File(task.filePath!);
                        if (await file.exists()) {
                          final pinConfigured = await VaultService.hasPin();
                          if (pinConfigured) {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: const Color(0xFF1E293B),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Text(
                                  'Di chuyá»ƒn vÃ o Vault',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                content: const Text(
                                  'Di chuyá»ƒn vÃ o Vault sáº½ mÃ£ hÃ³a video vÃ  xÃ³a báº£n cÃ´ng khai khá»i Files.',
                                  style: TextStyle(color: Colors.white70),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text(
                                      'Há»§y',
                                      style: TextStyle(color: Colors.white54),
                                    ),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _completedTasksQueue.clear();
                                      _moveFileToVaultDirectly(context, file);
                                    },
                                    child: const Text(
                                      'Di chuyá»ƒn',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Vui lÃ²ng vÃ o CÃ i Ä‘áº·t Ä‘á»ƒ thiáº¿t láº­p mÃ£ PIN cho ThÆ° má»¥c báº£o máº­t trÆ°á»›c.',
                                ),
                              ),
                            );
                          }
                        }
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'TÃ­nh nÄƒng báº£o máº­t Vault yÃªu cáº§u kÃ­ch hoáº¡t VIP/Pro.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _moveFileToVaultDirectly(BuildContext context, File file) async {
    try {
      if (!await VaultAccessController.instance.authenticateForOperation(
        context,
        operation: VaultOperation.move,
        title: 'Xác thực di chuyển vào Vault',
        routeName: '/vault/move-auth',
      )) {
        return;
      }
      await VaultService.moveToVault(file);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'ÄÃ£ di chuyá»ƒn video vÃ o ThÆ° má»¥c báº£o máº­t thÃ nh cÃ´ng!',
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('KhÃ´ng thá»ƒ mÃ£ hÃ³a file: $e')));
    }
  }
}
