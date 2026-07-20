import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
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

    return MaterialApp(
      title: 'VideoDowload',
      theme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFFFF3B30),
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark().copyWith(
          primary: const Color(0xFFFF3B30),
          secondary: const Color(0xFF06B6D4),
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
    const activeColor = Color(0xFF06B6D4);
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
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? activeColor.withOpacity(0.12) 
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    color: isSelected ? activeColor : const Color(0xFF94A3B8),
                    size: 24,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? activeColor : const Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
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
                        color: activeColor.withOpacity(0.4),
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
                        color: Colors.white,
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
    
    return Scaffold(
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
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 16,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF151B2C).withOpacity(0.8),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.08),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      index: 0,
                      icon: Icons.public,
                      label: 'Trình duyệt',
                      isSelected: tabIndex == 0,
                      badgeCount: detectedCount,
                    ),
                    _buildNavItem(
                      index: 1,
                      icon: Icons.file_download,
                      label: 'Tải xuống',
                      isSelected: tabIndex == 1,
                      badgeCount: activeDownloads,
                    ),
                    _buildNavItem(
                      index: 2,
                      icon: Icons.folder,
                      label: 'Tệp tin',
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
