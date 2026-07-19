import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';

/// IMPROVED Backend Service with Fallback Mechanism
/// 
/// CHANGES:
/// - Add health check before extraction
/// - Implement retry logic with exponential backoff
/// - Cache successful extractions
/// - Fallback to alternative extractors
/// - Better error messages for users
class BackendService {
  static BackendService? _instance;
  static BackendService get instance {
    _instance ??= BackendService._();
    return _instance!;
  }

  BackendService._();

  final Dio _dio = Dio(BaseOptions(
    baseUrl: AppConfig.backendBaseUrl,
    connectTimeout: Duration(seconds: AppConfig.extractTimeout),
    receiveTimeout: Duration(seconds: AppConfig.extractTimeout),
  ));

  // Cache for successful extractions
  final Map<String, ExtractResult> _cache = {};
  
  // Backend health status
  BackendHealthStatus _healthStatus = BackendHealthStatus.unknown;
  DateTime? _lastHealthCheck;

  // ==========================================
  // HEALTH CHECK
  // ==========================================

  Future<BackendHealthStatus> checkHealth() async {
    try {
      final response = await _dio.get('/api/v1/health');
      if (response.statusCode == 200) {
        _healthStatus = BackendHealthStatus.healthy;
        _lastHealthCheck = DateTime.now();
        debugPrint('✅ Backend is healthy');
        return BackendHealthStatus.healthy;
      }
    } catch (e) {
      debugPrint('❌ Backend health check failed: $e');
      _healthStatus = BackendHealthStatus.unhealthy;
      _lastHealthCheck = DateTime.now();
    }
    
    return _healthStatus;
  }

  bool get isHealthy => _healthStatus == BackendHealthStatus.healthy;

  // ==========================================
  // EXTRACTION WITH FALLBACK
  // ==========================================

  /// Extract video URL with intelligent fallback strategy
  Future<ExtractResult> extractVideo(String url) async {
    // Check cache first
    if (_cache.containsKey(url)) {
      final cached = _cache[url]!;
      if (DateTime.now().difference(cached.timestamp).inHours < 1) {
        debugPrint('✅ Using cached extraction for $url');
        return cached;
      }
    }

    // Strategy 1: Try backend API
    try {
      final result = await _extractViaBackend(url);
      _cache[url] = result; // Cache successful extraction
      return result;
    } catch (e) {
      debugPrint('❌ Backend extraction failed: $e');
    }

    // Strategy 2: Try direct URL extraction (for simple cases)
    try {
      final result = await _extractDirectUrl(url);
      if (result.videoUrl.isNotEmpty) {
        _cache[url] = result;
        return result;
      }
    } catch (e) {
      debugPrint('❌ Direct extraction failed: $e');
    }

    // Strategy 3: Try alternative extractors (community mirrors)
    try {
      final result = await _extractViaAlternative(url);
      _cache[url] = result;
      return result;
    } catch (e) {
      debugPrint('❌ Alternative extraction failed: $e');
    }

    // All strategies failed
    throw ExtractionFailedException(
      'Unable to extract video. Please try again later or contact support.',
      url: url,
      reason: ExtractionFailureReason.allStrategiesFailed,
    );
  }

  // ==========================================
  // STRATEGY 1: BACKEND API
  // ==========================================

  Future<ExtractResult> _extractViaBackend(String url) async {
    // Check health first
    if (_healthStatus == BackendHealthStatus.unhealthy) {
      final shouldCheck = _lastHealthCheck == null ||
          DateTime.now().difference(_lastHealthCheck!).inMinutes > 5;
      
      if (shouldCheck) {
        await checkHealth();
      }
      
      if (_healthStatus == BackendHealthStatus.unhealthy) {
        throw BackendUnavailableException();
      }
    }

    // Retry logic with exponential backoff
    int retries = 0;
    const maxRetries = 3;
    
    while (retries < maxRetries) {
      try {
        final response = await _dio.post(
          '/api/v1/extract',
          data: {'url': url},
        );

        if (response.statusCode == 200) {
          return ExtractResult.fromJson(response.data);
        } else if (response.statusCode == 202) {
          // Polling for result
          final taskId = response.data['taskId'];
          return await _pollForResult(taskId);
        }
      } on DioException catch (e) {
        retries++;
        
        if (retries >= maxRetries) {
          rethrow;
        }
        
        // Exponential backoff: 1s, 2s, 4s
        final delaySeconds = (1 << retries);
        debugPrint('Retry $retries/$maxRetries after ${delaySeconds}s');
        await Future.delayed(Duration(seconds: delaySeconds));
      }
    }

    throw Exception('Max retries exceeded');
  }

  Future<ExtractResult> _pollForResult(String taskId) async {
    int attempts = 0;
    const maxAttempts = 30; // 30 * 1.5s = 45s max

    while (attempts < maxAttempts) {
      try {
        final response = await _dio.get('/api/v1/result/$taskId');
        
        if (response.statusCode == 200) {
          return ExtractResult.fromJson(response.data);
        } else if (response.statusCode == 202) {
          // Still processing
          await Future.delayed(const Duration(milliseconds: 1500));
          attempts++;
        } else {
          throw Exception('Unexpected status code: ${response.statusCode}');
        }
      } catch (e) {
        attempts++;
        if (attempts >= maxAttempts) {
          throw Exception('Polling timeout');
        }
      }
    }

    throw Exception('Extraction timeout');
  }

  // ==========================================
  // STRATEGY 2: DIRECT URL EXTRACTION
  // ==========================================

  Future<ExtractResult> _extractDirectUrl(String url) async {
    // For simple cases where video URL is directly accessible
    // e.g., direct MP4 links, some CDN URLs
    
    final uri = Uri.parse(url);
    
    // Check if URL ends with video extensions
    final videoExtensions = ['.mp4', '.webm', '.m3u8', '.mkv', '.avi'];
    final hasVideoExtension = videoExtensions.any(
      (ext) => uri.path.toLowerCase().endsWith(ext)
    );

    if (hasVideoExtension) {
      return ExtractResult(
        videoUrl: url,
        title: uri.pathSegments.last,
        thumbnail: '',
        source: 'direct',
        timestamp: DateTime.now(),
      );
    }

    throw Exception('Not a direct video URL');
  }

  // ==========================================
  // STRATEGY 3: ALTERNATIVE EXTRACTORS
  // ==========================================

  Future<ExtractResult> _extractViaAlternative(String url) async {
    // Try community-hosted extractors or mirrors
    final alternativeHosts = [
      'https://alternative-api-1.example.com',
      'https://alternative-api-2.example.com',
    ];

    for (final host in alternativeHosts) {
      try {
        final dio = Dio(BaseOptions(
          baseUrl: host,
          connectTimeout: const Duration(seconds: 10),
        ));

        final response = await dio.post(
          '/extract',
          data: {'url': url},
        );

        if (response.statusCode == 200) {
          return ExtractResult.fromJson(response.data);
        }
      } catch (e) {
        debugPrint('Alternative host $host failed: $e');
        continue;
      }
    }

    throw Exception('All alternative extractors failed');
  }

  // ==========================================
  // CACHE MANAGEMENT
  // ==========================================

  void clearCache() {
    _cache.clear();
    debugPrint('Extraction cache cleared');
  }

  void removeCacheEntry(String url) {
    _cache.remove(url);
  }

  int get cacheSize => _cache.length;

  // ==========================================
  // USER-FRIENDLY ERROR MESSAGES
  // ==========================================

  String getErrorMessage(Exception e) {
    if (e is BackendUnavailableException) {
      return 'Our servers are temporarily unavailable. Please try again in a few minutes.';
    } else if (e is ExtractionFailedException) {
      switch (e.reason) {
        case ExtractionFailureReason.unsupportedWebsite:
          return 'This website is not supported yet. We\'re constantly adding new sites!';
        case ExtractionFailureReason.videoNotFound:
          return 'No video found on this page. Make sure the video is playing.';
        case ExtractionFailureReason.geoRestricted:
          return 'This video is geo-restricted and cannot be downloaded.';
        case ExtractionFailureReason.allStrategiesFailed:
          return 'Unable to extract video. Please try again or contact support.';
        default:
          return 'An error occurred while extracting the video.';
      }
    } else if (e is DioException) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timeout. Please check your internet connection.';
        case DioExceptionType.badResponse:
          return 'Server error. Please try again later.';
        default:
          return 'Network error. Please check your internet connection.';
      }
    }

    return 'An unexpected error occurred. Please try again.';
  }
}

// ==========================================
// DATA MODELS
// ==========================================

enum BackendHealthStatus {
  unknown,
  healthy,
  unhealthy,
}

enum ExtractionFailureReason {
  unsupportedWebsite,
  videoNotFound,
  geoRestricted,
  allStrategiesFailed,
}

class ExtractResult {
  final String videoUrl;
  final String title;
  final String thumbnail;
  final String source;
  final DateTime timestamp;
  final Map<String, String>? qualities; // Multiple quality options

  ExtractResult({
    required this.videoUrl,
    required this.title,
    required this.thumbnail,
    required this.source,
    required this.timestamp,
    this.qualities,
  });

  factory ExtractResult.fromJson(Map<String, dynamic> json) {
    return ExtractResult(
      videoUrl: json['videoUrl'] ?? '',
      title: json['title'] ?? 'Untitled',
      thumbnail: json['thumbnail'] ?? '',
      source: json['source'] ?? 'unknown',
      timestamp: DateTime.now(),
      qualities: json['qualities'] != null
          ? Map<String, String>.from(json['qualities'])
          : null,
    );
  }
}

class BackendUnavailableException implements Exception {
  @override
  String toString() => 'Backend is currently unavailable';
}

class ExtractionFailedException implements Exception {
  final String message;
  final String url;
  final ExtractionFailureReason reason;

  ExtractionFailedException(this.message, {
    required this.url,
    required this.reason,
  });

  @override
  String toString() => 'ExtractionFailedException: $message (url: $url)';

}
