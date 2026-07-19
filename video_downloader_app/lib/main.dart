import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:media_kit/media_kit.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'firebase_options.dart';
import 'screens/browser_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/files_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/subscription_screen.dart';
import 'screens/history_screen.dart';
import 'screens/paste_and_download_screen.dart';
import 'screens/vault_screen.dart';
import 'providers/app_providers.dart';
import 'services/clipboard_service.dart';
import 'providers/tabs_provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'config/env_config.dart';
import 'services/ad_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: '.env');
  
  // Print environment config
  EnvConfig.instance.printConfig();

  try {
    MediaKit.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await FirebaseAppCheck.instance.activate(
      webProvider: ReCaptchaV3Provider('recaptcha-v3-site-key'),
      androidProvider: AndroidProvider.playIntegrity,
    );

    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint('Initialization error: $e');
  }

  final container = ProviderContainer();
  await container.read(adBlockManagerProvider).initialize();
  
  // Initialize Ad Service
  await AdService.instance.initialize();
  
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
  late StreamSubscription _intentDataStreamSubscription;
  final _navKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // FIXED: Check clipboard only after the first frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkClipboard());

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

  @override
  void dispose() {
    // Remove observer
    WidgetsBinding.instance.removeObserver(this);
    _intentDataStreamSubscription.cancel();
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
    final clipboardText = await ClipboardService.getClipboardText();
    if (clipboardText != null && ClipboardService.hasVideoUrl(clipboardText) && mounted) {
      final domain = Uri.tryParse(clipboardText)?.host ?? 'link';
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1E293B),
          content: Text('Link detected in clipboard: $domain', style: const TextStyle(color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(12),
          action: SnackBarAction(
            label: 'GO',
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
  
  @override
  Widget build(BuildContext context) {
    final tabIndex = ref.watch(tabIndexProvider);
    
    return Scaffold(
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tabIndex,
        onTap: (index) {
          ref.read(tabIndexProvider.notifier).setIndex(index);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.public), label: 'Browser'),
          BottomNavigationBarItem(icon: Icon(Icons.file_download), label: 'Downloads'),
          BottomNavigationBarItem(icon: Icon(Icons.folder), label: 'Files'),
        ],
        backgroundColor: const Color(0xFF151B2C),
        selectedItemColor: const Color(0xFFFF3B30),
        unselectedItemColor: const Color(0xFF6B7280),
      ),
    );
  }
}
