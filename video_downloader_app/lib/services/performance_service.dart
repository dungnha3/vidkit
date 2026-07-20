import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'dart:async';
import 'package:battery_plus/battery_plus.dart';

/// NEW: Performance Optimization Service
/// 
/// FEATURES:
/// - Memory management for multi-tab
/// - WebView lifecycle optimization
/// - Battery consumption monitoring
/// - Image caching and lazy loading
/// - Background task optimization
class PerformanceService with WidgetsBindingObserver {
  static PerformanceService? _instance;
  static PerformanceService get instance {
    _instance ??= PerformanceService._();
    return _instance!;
  }

  PerformanceService._();

  final Battery _battery = Battery();
  
  // Memory tracking
  final Map<String, InAppWebViewController> _activeControllers = {};
  final List<String> _suspendedTabIds = [];
  String? _activeTabId;
  
  // Configuration
  static const int maxActiveWebViews = 3;
  static const int memoryWarningThresholdMB = 300;
  static const Duration inactiveTabSuspendDelay = Duration(minutes: 5);

  // ==========================================
  // INITIALIZATION
  // ==========================================

  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);
    _startBatteryMonitoring();
    _startMemoryMonitoring();
    debugPrint('\u2705 Performance service initialized');
  }

  // ==========================================
  // WEBVIEW MEMORY MANAGEMENT
  // ==========================================

  /// Register a WebView controller for management
  void registerWebView(String tabId, InAppWebViewController controller) {
    _activeControllers[tabId] = controller;
    _checkMemoryPressure();
  }

  /// Unregister and cleanup WebView controller
  Future<void> unregisterWebView(String tabId) async {
    final controller = _activeControllers.remove(tabId);
    if (controller != null) {
      try {
        await controller.clearCache();
        await controller.clearHistory();
      } catch (e) {
        debugPrint('Error cleaning up WebView: $e');
      }
    }
    _suspendedTabIds.remove(tabId);
  }

  /// Suspend inactive tab to save memory
  Future<void> suspendTab(String tabId) async {
    if (_suspendedTabIds.contains(tabId)) return;

    final controller = _activeControllers[tabId];
    if (controller != null) {
      try {
        // Stop loading and clear resources
        await controller.stopLoading();
        await controller.pauseTimers();
        _suspendedTabIds.add(tabId);
        debugPrint('\uD83D\uDECC Tab $tabId suspended');
      } catch (e) {
        debugPrint('Error suspending tab: $e');
      }
    }
  }

  /// Resume suspended tab
  Future<void> resumeTab(String tabId) async {
    if (!_suspendedTabIds.contains(tabId)) return;

    final controller = _activeControllers[tabId];
    if (controller != null) {
      try {
        await controller.resumeTimers();
        _suspendedTabIds.remove(tabId);
        debugPrint('\uD83D\uDD04 Tab $tabId resumed');
      } catch (e) {
        debugPrint('Error resuming tab: $e');
      }
    }
  }

  void setActiveTab(String tabId) {
    _activeTabId = tabId;
    resumeTab(tabId);
  }

  @override
  void didHaveMemoryPressure() {
    debugPrint('🚨 OS Low Memory Signal (didHaveMemoryPressure) detected! Freeing background tabs.');
    _suspendAllInactiveTabs();
  }

  Future<void> _suspendAllInactiveTabs() async {
    final tabsToSuspend = _activeControllers.keys
        .where((id) => id != _activeTabId && !_suspendedTabIds.contains(id))
        .toList();

    for (final tabId in tabsToSuspend) {
      await suspendTab(tabId);
    }
  }

  /// Check if we have too many active WebViews
  void _checkMemoryPressure() {
    final activeCount = _activeControllers.length - _suspendedTabIds.length;
    
    if (activeCount > maxActiveWebViews) {
      debugPrint('\u26A0\uFE0F Memory pressure detected ($activeCount active tabs)');
      _suspendOldestInactiveTabs();
    }
  }

  /// Suspend oldest inactive tabs to free memory
  Future<void> _suspendOldestInactiveTabs() async {
    // Find tabs that haven't been used recently
    final tabsToSuspend = _activeControllers.keys
        .where((id) => !_suspendedTabIds.contains(id))
        .take(2)
        .toList();

    for (final tabId in tabsToSuspend) {
      await suspendTab(tabId);
    }
  }

  /// Clear all WebView caches
  Future<void> clearAllWebViewCaches() async {
    for (final controller in _activeControllers.values) {
      try {
        await controller.clearCache();
      } catch (e) {
        debugPrint('Error clearing cache: $e');
      }
    }
    debugPrint('\uD83D\uDDD9\uFE0F All WebView caches cleared');
  }

  // ==========================================
  // MEMORY MONITORING
  // ==========================================

  Timer? _memoryMonitoringTimer;

  void _startMemoryMonitoring() {
    _memoryMonitoringTimer?.cancel();
    _memoryMonitoringTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkMemoryUsage(),
    );
  }

  Future<void> _checkMemoryUsage() async {
    // In production, use platform channels to get actual memory usage
    // For now, just check tab count
    final activeCount = _activeControllers.length - _suspendedTabIds.length;
    
    if (activeCount > maxActiveWebViews) {
      debugPrint('\u26A0\uFE0F High memory usage: $activeCount active tabs');
      await _suspendOldestInactiveTabs();
    }
  }

  void stopMemoryMonitoring() {
    _memoryMonitoringTimer?.cancel();
    _memoryMonitoringTimer = null;
  }

  // ==========================================
  // BATTERY OPTIMIZATION
  // ==========================================

  Timer? _batteryMonitoringTimer;
  BatteryState? _currentBatteryState;
  int? _currentBatteryLevel;

  void _startBatteryMonitoring() {
    // Monitor battery state
    _battery.onBatteryStateChanged.listen((state) {
      _currentBatteryState = state;
      _onBatteryStateChanged(state);
    });

    // Monitor battery level
    _batteryMonitoringTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkBatteryLevel(),
    );
  }

  Future<void> _checkBatteryLevel() async {
    try {
      _currentBatteryLevel = await _battery.batteryLevel;
      
      if (_currentBatteryLevel != null && _currentBatteryLevel! < 20) {
        debugPrint('\uD83D\uDD0B Low battery ($_currentBatteryLevel%), enabling power save mode');
        enablePowerSaveMode();
      }
    } catch (e) {
      debugPrint('Error checking battery level: $e');
    }
  }

  void _onBatteryStateChanged(BatteryState state) {
    switch (state) {
      case BatteryState.charging:
        debugPrint('\uD83D\uDD0C Device charging, disabling power save');
        disablePowerSaveMode();
        break;
      case BatteryState.discharging:
        if (_currentBatteryLevel != null && _currentBatteryLevel! < 30) {
          enablePowerSaveMode();
        }
        break;
      default:
        break;
    }
  }

  /// Enable power save mode
  void enablePowerSaveMode() {
    // Reduce refresh rates, suspend inactive tabs, etc.
    _suspendOldestInactiveTabs();
    debugPrint('\uD83D\uDCA1 Power save mode enabled');
  }

  /// Disable power save mode
  void disablePowerSaveMode() {
    debugPrint('\uD83D\uDCA1 Power save mode disabled');
  }

  void stopBatteryMonitoring() {
    _batteryMonitoringTimer?.cancel();
    _batteryMonitoringTimer = null;
  }

  BatteryState? get batteryState => _currentBatteryState;
  int? get batteryLevel => _currentBatteryLevel;

  // ==========================================
  // IMAGE CACHING & LAZY LOADING
  // ==========================================

  final Map<String, ImageProvider> _imageCache = {};
  static const int maxCachedImages = 50;

  /// Get cached image or load from network
  ImageProvider getCachedImage(String url) {
    if (_imageCache.containsKey(url)) {
      return _imageCache[url]!;
    }

    final provider = NetworkImage(url);
    
    // Add to cache
    if (_imageCache.length >= maxCachedImages) {
      // Remove oldest entry
      final firstKey = _imageCache.keys.first;
      _imageCache.remove(firstKey);
    }
    
    _imageCache[url] = provider;
    return provider;
  }

  /// Clear image cache
  void clearImageCache() {
    _imageCache.clear();
    debugPrint('\uD83D\uDDD9\uFE0F Image cache cleared');
  }

  // ==========================================
  // DOWNLOAD OPTIMIZATION
  // ==========================================

  /// Get optimal chunk size based on network and battery
  int getOptimalChunkSize({
    required bool isPro,
    required int defaultChunks,
  }) {
    // Reduce chunks if battery is low
    if (_currentBatteryLevel != null && _currentBatteryLevel! < 20) {
      return (defaultChunks / 2).floor().clamp(1, 8);
    }

    // Use default
    return defaultChunks;
  }

  /// Check if should allow background downloads based on battery
  bool shouldAllowBackgroundDownload() {
    if (_currentBatteryState == BatteryState.charging) {
      return true;
    }

    if (_currentBatteryLevel != null && _currentBatteryLevel! < 15) {
      return false;
    }

    return true;
  }

  // ==========================================
  // STATS & DEBUGGING
  // ==========================================

  Map<String, dynamic> getPerformanceStats() {
    return {
      'activeWebViews': _activeControllers.length,
      'suspendedTabs': _suspendedTabIds.length,
      'cachedImages': _imageCache.length,
      'batteryLevel': _currentBatteryLevel,
      'batteryState': _currentBatteryState?.toString(),
    };
  }

  void printPerformanceStats() {
    final stats = getPerformanceStats();
    debugPrint('\uD83D\uDCCA Performance Stats:');
    stats.forEach((key, value) {
      debugPrint('  $key: $value');
    });
  }

  // ==========================================
  // CLEANUP
  // ==========================================

  Future<void> dispose() async {
    stopMemoryMonitoring();
    stopBatteryMonitoring();
    
    for (final tabId in _activeControllers.keys.toList()) {
      await unregisterWebView(tabId);
    }
    
    clearImageCache();
    debugPrint('\uD83D\uDDD9\uFE0F Performance service disposed');
  }
}

// ==========================================
// WIDGET: LAZY LOADING IMAGE
// ==========================================

class LazyLoadImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const LazyLoadImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  @override
  State<LazyLoadImage> createState() => _LazyLoadImageState();
}

class _LazyLoadImageState extends State<LazyLoadImage> {
  bool _isVisible = false;

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key(widget.imageUrl),
      onVisibilityChanged: (info) {
        if (info.visibleFraction > 0.1 && !_isVisible) {
          setState(() {
            _isVisible = true;
          });
        }
      },
      child: _isVisible
          ? Image(
              image: PerformanceService.instance.getCachedImage(widget.imageUrl),
              width: widget.width,
              height: widget.height,
              fit: widget.fit,
              errorBuilder: (context, error, stackTrace) {
                return widget.errorWidget ??
                    Container(
                      width: widget.width,
                      height: widget.height,
                      color: const Color(0xFF151B2C),
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    );
              },
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                
                return widget.placeholder ??
                    Container(
                      width: widget.width,
                      height: widget.height,
                      color: const Color(0xFF151B2C),
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                          strokeWidth: 2,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF06B6D4),
                          ),
                        ),
                      ),
                    );
              },
            )
          : widget.placeholder ??
              Container(
                width: widget.width,
                height: widget.height,
                color: const Color(0xFF151B2C),
              ),
    );
  }
}

// Placeholder for VisibilityDetector (needs visibility_detector package)
class VisibilityDetector extends StatelessWidget {
  final Key key;
  final Widget child;
  final Function(VisibilityInfo) onVisibilityChanged;

  const VisibilityDetector({
    required this.key,
    required this.child,
    required this.onVisibilityChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Simplified version - in production use visibility_detector package
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onVisibilityChanged(VisibilityInfo(visibleFraction: 1.0));
    });
    return child;
  }
}

class VisibilityInfo {
  final double visibleFraction;
  VisibilityInfo({required this.visibleFraction});
}

// ==========================================
// PERFORMANCE MONITORING WIDGET
// ==========================================

class PerformanceMonitorWidget extends StatefulWidget {
  final Widget child;

  const PerformanceMonitorWidget({super.key, required this.child});

  @override
  State<PerformanceMonitorWidget> createState() => _PerformanceMonitorWidgetState();
}

class _PerformanceMonitorWidgetState extends State<PerformanceMonitorWidget> {
  Timer? _updateTimer;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _updateTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      setState(() {
        _stats = PerformanceService.instance.getPerformanceStats();
      });
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        
        // Debug overlay (only show in debug mode)
        if (const bool.fromEnvironment('dart.vm.product') == false)
          Positioned(
            top: 40,
            right: 10,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\uD83D\uDD27 Performance',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ..._stats.entries.map((e) => Text(
                        '${e.key}: ${e.value}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                        ),
                      )),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
