import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'screens/browser_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/files_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    MediaKit.ensureInitialized();
  } catch (e) {
    debugPrint('MediaKit initialization error: $e');
  }
  runApp(const ProviderScope(child: VideoDowloadApp()));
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

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final _screens = const [
    BrowserScreen(),
    DownloadsScreen(),
    FilesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.language), label: 'Browser'),
          NavigationDestination(icon: Icon(Icons.download), label: 'Downloads'),
          NavigationDestination(icon: Icon(Icons.folder), label: 'Files'),
        ],
      ),
    );
  }
}
