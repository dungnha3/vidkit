import 'dart:io';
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
import 'providers/app_providers.dart';
import 'services/clipboard_service.dart';
import 'providers/tabs_provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables (API keys, ad unit IDs) before any service
  // that depends on them is initialized. In release, a missing .env would
  // cause ad/IAP services to throw — so load eagerly and fail loudly here.
  await dotenv.load(fileName: '.env');

  // Initialize MediaKit
  try {
    MediaKit.ensureInitialized();
  } catch (e) {
    debugPrint('MediaKit initialization error: $e');
  }

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Configure Crashlytics
  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Activate App Check
  // Use PlayIntegrity on Android and AppAttest on iOS for production.
  // Fall back to debug provider for local dev (non-profile, non-release).
  final isRelease = kReleaseMode || (Platform.isAndroid && !kDebugMode);
  await FirebaseAppCheck.instance.activate(
    androidProvider: isRelease ? AndroidProvider.playIntegrity : AndroidProvider.debug,
    appleProvider: isRelease ? AppleProvider.appAttest : AppleProvider.debug,
  );

  // Initialize Mobile Ads SDK
  await MobileAds.instance.initialize();

  final container = ProviderContainer();
  // Warm up PurchaseService eagerly so the customer info listener is attached
  // before the UI renders — otherwise Pro users are misclassified as Free
  // until the first screen happens to read the provider.
  final purchaseService = container.read(purchaseServiceProvider);

  runApp(ProviderScope(
    overrides: [
      purchaseServiceProvider.overrideWithValue(purchaseService),
    ],
    child: const VideoDowloadApp(),
  ));
}

class VideoDowloadApp extends ConsumerWidget {
  const VideoDowloadApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isProMode = ref.watch(chameleonModeProvider);

    return MaterialApp(
      title: 'VideoDowload',
      debugShowCheckedModeBanner: false,
      theme: isProMode ? _darkTheme : _lightTheme,
      home: const MainShell(),
    );
  }

  ThemeData get _lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF9FAFB),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF1A73E8), // Standard Browser Blue
        secondary: Color(0xFF34A853),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF1F2937),
        elevation: 0.5,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Color(0xFFE8F0FE),
      ),
    );
  }

  ThemeData get _darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0B0F19),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFFF3B30),
        secondary: Color(0xFF06B6D4),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF151B2C),
        foregroundColor: Color(0xFFF9FAFB),
        elevation: 0,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFF151B2C),
        indicatorColor: Color(0xFFFF3B30),
      ),
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late StreamSubscription _intentDataStreamSubscription;

  @override
  void initState() {
    super.initState();
    _checkClipboard();
    _initShareIntentListener();
    _requestNotificationPermission();
    _cleanupTempFiles();
  }

  Future<void> _cleanupTempFiles() async {
    try {
      final cacheDir = await getTemporaryDirectory();
      if (await cacheDir.exists()) {
        final List<FileSystemEntity> entities = cacheDir.listSync();
        for (final FileSystemEntity entity in entities) {
          if (entity is File && entity.uri.pathSegments.last.startsWith('temp_')) {
            await entity.delete();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _requestNotificationPermission() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  void _initShareIntentListener() {
    _intentDataStreamSubscription = ReceiveSharingIntent.instance.getMediaStream().listen((value) {
      if (value.isNotEmpty) {
        final url = value.first.path;
        _handleSharedUrl(url);
      }
    }, onError: (err) {
      debugPrint("getIntentDataStream error: $err");
    });

    ReceiveSharingIntent.instance.getInitialMedia().then((value) {
      if (value.isNotEmpty) {
        final url = value.first.path;
        _handleSharedUrl(url);
      }
    });
  }

  void _handleSharedUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      ref.read(tabIndexProvider.notifier).setIndex(0);
      final tabs = ref.read(tabsProvider);
      final activeTabId = ref.read(activeTabIdProvider);
      if (activeTabId != null) {
        final activeTab = tabs.firstWhere((t) => t.id == activeTabId, orElse: () => tabs.first);
        if (activeTab.controller != null) {
          activeTab.controller!.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
        } else {
          ref.read(tabsProvider.notifier).updateUrl(activeTabId, url);
        }
      } else {
        ref.read(tabsProvider.notifier).addTab(url: url);
      }
    }
  }

  @override
  void dispose() {
    _intentDataStreamSubscription.cancel();
    super.dispose();
  }

  Future<void> _checkClipboard() async {
    final text = await ClipboardService.getClipboardText();
    if (text != null && ClipboardService.hasVideoUrl(text) && mounted) {
      ClipboardService.showDownloadPrompt(context, text);
    }
  }

  static const _screens = [
    BrowserScreen(),
    DownloadsScreen(),
    FilesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);
    if (!onboardingCompleted) {
      // Import the OnboardingScreen dynamically or render it
      return const OnboardingScreen();
    }

    final isProMode = ref.watch(chameleonModeProvider);
    final currentIndex = ref.watch(tabIndexProvider);

    if (!isProMode) {
      // Decoy Mode: Only show Browser Screen, completely hide tab bars
      return const Scaffold(
        body: BrowserScreen(),
      );
    }

    return Scaffold(
      body: _screens[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) => ref.read(tabIndexProvider.notifier).setIndex(i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.language), label: 'Browser'),
          NavigationDestination(icon: Icon(Icons.download), label: 'Downloads'),
          NavigationDestination(icon: Icon(Icons.folder), label: 'Files'),
        ],
      ),
    );
  }
}
