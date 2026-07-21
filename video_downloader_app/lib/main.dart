import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_downloader/flutter_downloader.dart' hide DownloadTask;
import 'package:media_kit/media_kit.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:path_provider/path_provider.dart';
import 'firebase_options.dart';
import 'screens/browser_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/files_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/subscription_screen.dart';
import 'screens/history_screen.dart';
import 'screens/bookmarks_screen.dart';
import 'screens/paste_and_download_screen.dart';
import 'screens/vault_screen.dart';
import 'screens/help_screen.dart';
import 'providers/app_providers.dart';
import 'services/clipboard_service.dart';
import 'providers/tabs_provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'services/vault_service.dart';
import 'screens/player_screen.dart';
import 'services/feature_gate.dart';
import 'providers/subscription_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:collection/collection.dart';
import 'config/env_config.dart';
import 'services/ad_service.dart';
import 'services/vault_security_service.dart';
import 'package:workmanager/workmanager.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await FlutterDownloader.initialize(debug: false, ignoreSsl: false);
      final tasks = await FlutterDownloader.loadTasks();
      if (tasks != null) {
        for (final t in tasks) {
          if (t.status == DownloadTaskStatus.failed || t.status == DownloadTaskStatus.paused) {
            await FlutterDownloader.resume(taskId: t.taskId);
          }
        }
      }
    } catch (_) {}
    return Future.value(true);
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    // Clean up any remaining temp files in cache directory from previous sessions
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        final files = tempDir.listSync();
        for (final file in files) {
          if (file is File) {
            final name = file.uri.pathSegments.last;
            if (name.startsWith('temp_') || name.startsWith('dec_')) {
              await file.delete();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error cleaning up temp cache: $e');
    }
  }

  // Load environment variables
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Could not load .env: $e');
  }
  
  // Print environment config
  EnvConfig.instance.printConfig();

  try {
    if (!kIsWeb) MediaKit.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await FirebaseAppCheck.instance.activate(
      webProvider: ReCaptchaV3Provider('recaptcha-v3-site-key'),
      androidProvider: AndroidProvider.playIntegrity,
    );

    if (!kIsWeb) {
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  } catch (e) {
    debugPrint('Initialization error: $e');
  }

  final container = ProviderContainer();

  // Start AdBlocker initialization in background to speed up startup
  unawaited(container.read(adBlockManagerProvider).initialize().catchError((e) {
    debugPrint('AdBlocker initialization error: $e');
  }));

  if (!kIsWeb) {
    // Initialize Ad Service in background (AdMob is Android/iOS only)
    unawaited(AdService.instance.initialize().catchError((e) {
      debugPrint('Ad Service initialization error: $e');
    }));

    // Initialize flutter_downloader (must be before runApp, native only)
    await FlutterDownloader.initialize(
      debug: kDebugMode,
      ignoreSsl: false,
    );

    // Initialize Workmanager for automatic retry/resume downloads when connection restored
    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: kDebugMode,
      );
      await Workmanager().registerPeriodicTask(
        "1",
        "autoResumeFailedDownloads",
        frequency: const Duration(minutes: 15),
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
      );
    } catch (e) {
      debugPrint('Workmanager initialization error: $e');
    }

    // Initialize Vault Security Service in background
    unawaited(VaultSecurityService.instance.initialize().catchError((e) {
      debugPrint('Vault Security initialization error: $e');
    }));
  }

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnboardingCompleted = ref.watch(onboardingCompletedProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'VideoDowload',
      themeMode: themeMode,
      theme: ThemeData.light().copyWith(
        primaryColor: const Color(0xFF4F46E5),
        scaffoldBackgroundColor: const Color(0xFFE7EBF2),
        colorScheme: const ColorScheme.light().copyWith(
          primary: const Color(0xFF4F46E5),
          secondary: const Color(0xFF06B6D4),
          surface: Colors.white,
        ),
      ),
      darkTheme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFFA9BBFF),
        scaffoldBackgroundColor: const Color(0xFF090D14),
        colorScheme: const ColorScheme.dark().copyWith(
          primary: const Color(0xFFA9BBFF),
          secondary: const Color(0xFF06B6D4),
          surface: const Color(0xFF101722),
        ),
      ),
      home: isOnboardingCompleted ? const MainShell() : const OnboardingScreen(),
      // Define routes for navigation
      routes: {
        '/settings': (context) => const SettingsScreen(),
        '/subscription': (context) => const SubscriptionScreen(),
        '/history': (context) => const HistoryScreen(),
        '/bookmarks': (context) => const BookmarksScreen(),
        '/vault': (context) => const VaultScreen(),
        '/help': (context) => const HelpScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/paste-download') {
          final sharedUrl = settings.arguments as String?;
          return MaterialPageRoute(
            builder: (context) => PasteAndDownloadScreen(initialUrl: sharedUrl),
          );
        }
        return null;
      },
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

// FIXED: Add WidgetsBindingObserver to listen for app lifecycle changes
class _MainShellState extends ConsumerState<MainShell> with WidgetsBindingObserver {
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
    
    if (!kIsWeb) {
      _intentDataStreamSubscription = ReceiveSharingIntent.instance
          .getMediaStream()
          .listen((List<SharedMediaFile> value) {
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
      }, onError: (err) {
        debugPrint("getIntentDataStream error: $err");
      });

      ReceiveSharingIntent.instance
          .getInitialMedia()
          .then((List<SharedMediaFile> value) {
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
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  // FIXED: New helper method to check and show clipboard prompt
  Future<void> _checkClipboard() async {
    final enabled = ref.read(clipboardSniffingProvider);
    if (!enabled) return;

    final clipboardText = await ClipboardService.getClipboardText();
    if (clipboardText != null && ClipboardService.hasVideoUrl(clipboardText) && mounted) {
      final domain = Uri.tryParse(clipboardText)?.host ?? 'link';
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1E293B),
          content: Text('Phát hiện liên kết trong bộ nhớ tạm: $domain', style: const TextStyle(color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(12),
          action: SnackBarAction(
            label: 'MỞ',
            textColor: const Color(0xFF06B6D4),
            onPressed: () {
              // Navigate to browser tab and load URL
              ref.read(tabIndexProvider.notifier).setIndex(0);
              final activeTabId = ref.read(activeTabIdProvider);
              final webViewController = ref.read(webViewControllerProvider);

              if (webViewController != null) {
                 webViewController.loadUrl(urlRequest: URLRequest(url: WebUri(clipboardText)));
              } else if (activeTabId != null) {
                // If controller not ready, update the URL for when it is created
                ref.read(tabsProvider.notifier).updateUrl(activeTabId, clipboardText);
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
      child: Container(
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                        color: activeColor.withOpacity(0.3),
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
    final activeDownloads = downloads.where((d) => 
      d.status.value == DownloadStatus.running || 
      d.status.value == DownloadStatus.starting ||
      d.status.value == DownloadStatus.queued
    ).length;

    // Listen for download completion
    ref.listen<List<DownloadTask>>(downloadsListProvider, (previous, next) {
      if (previous == null) return;
      bool newlyCompleted = false;
      for (final nextTask in next) {
        final prevTask = previous.firstWhereOrNull((t) => t.id == nextTask.id);
        if (nextTask.status.value == DownloadStatus.completed &&
            (prevTask == null || prevTask.status.value != DownloadStatus.completed)) {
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
            final controller = ref.read(tabsProvider.notifier).getController(activeTabId);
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
            color: const Color(0xFF101722).withOpacity(0.96),
            border: Border(
              top: BorderSide(
                color: Colors.white.withOpacity(0.08),
                width: 1.0,
              ),
            ),
          ),
          child: ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: SafeArea(
                top: false,
                child: Container(
                  height: 72,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNavItem(
                        index: 0,
                        icon: Icons.language,
                        label: 'Duyệt web',
                        isSelected: tabIndex == 0,
                        badgeCount: detectedCount,
                      ),
                      _buildNavItem(
                        index: 1,
                        icon: Icons.download,
                        label: 'Tải xuống',
                        isSelected: tabIndex == 1,
                        badgeCount: activeDownloads,
                      ),
                      _buildNavItem(
                        index: 2,
                        icon: Icons.video_library,
                        label: 'Thư viện',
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
    _queueClearTimer = Timer(const Duration(seconds: 11), () {
      _completedTasksQueue.clear();
    });

    final int additionalCount = _completedTasksQueue.length - 1;
    final String displayText = additionalCount > 0
        ? 'Đã tải xong: ${task.title}\nvà +$additionalCount video khác'
        : 'Đã tải xong: ${task.title}';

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
                const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    displayText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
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
                  label: 'Phát',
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
                  label: 'Chia sẻ',
                  onTap: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    _completedTasksQueue.clear();
                    if (task.filePath != null) {
                      Share.shareXFiles([XFile(task.filePath!)], text: task.title);
                    }
                  },
                ),
                const SizedBox(width: 8),
                _buildNotificationButton(
                  icon: Icons.lock,
                  label: 'Bảo mật',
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
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                title: const Text('Di chuyển vào Vault', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                content: const Text(
                                  'Di chuyển vào Vault sẽ mã hóa video và xóa bản công khai khỏi Files.',
                                  style: TextStyle(color: Colors.white70),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF06B6D4),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _completedTasksQueue.clear();
                                      _moveFileToVaultDirectly(context, file);
                                    },
                                    child: const Text('Di chuyển', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Vui lòng vào Cài đặt để thiết lập mã PIN cho Thư mục bảo mật trước.')),
                            );
                          }
                        }
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tính năng bảo mật Vault yêu cầu kích hoạt VIP/Pro.')),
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
          border: Border.all(color: const Color(0xFF334155), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: const Color(0xFF06B6D4)),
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
      await VaultService.moveToVault(file);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã di chuyển video vào Thư mục bảo mật thành công!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể mã hóa file: $e')),
      );
    }
  }
}
