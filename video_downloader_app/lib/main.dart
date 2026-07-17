import 'dart:io' show Platform;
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
import 'providers/app_providers.dart';
import 'services/clipboard_service.dart';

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

class VideoDowloadApp extends StatelessWidget {
  const VideoDowloadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VideoDowload',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF3B30),
          secondary: Color(0xFF06B6D4),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF151B2C),
          foregroundColor: Color(0xFFF9FAFB),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFF151B2C),
          indicatorColor: Color(0xFFFF3B30),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    _checkClipboard();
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
    final currentIndex = ref.watch(tabIndexProvider);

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
