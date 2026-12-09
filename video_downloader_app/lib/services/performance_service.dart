import 'package:flutter/painting.dart';

/// Lightweight image-cache helper bounded for low memory overhead.
class PerformanceService {
  PerformanceService._();
  static PerformanceService? _instance;
  static PerformanceService get instance {
    _instance ??= PerformanceService._();
    return _instance!;
  }

  /// Constrains Flutter's global [ImageCache] to safe mobile bounds.
  void configureImageCache({
    int maximumSize = 80,
    int maximumSizeBytes = 64 << 20,
  }) {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = maximumSize;
    cache.maximumSizeBytes = maximumSizeBytes;
  }

  /// Releases decoded image memory during pressure or library reset.
  void clearImageCache() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }
}
