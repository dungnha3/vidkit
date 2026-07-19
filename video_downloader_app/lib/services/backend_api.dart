import 'package:dio/dio.dart';
import '../config/app_config.dart';

/// A single format extracted from a page.
class ExtractFormat {
  final String quality;
  final String ext;
  final String url;
  final int? size;
  final bool isHLS;
  final Map<String, String>? replayHeaders;

  const ExtractFormat({
    required this.quality,
    required this.ext,
    required this.url,
    this.size,
    this.isHLS = false,
    this.replayHeaders,
  });

  factory ExtractFormat.fromJson(Map<String, dynamic> json) {
    return ExtractFormat(
      quality: json['quality'] as String? ?? 'source',
      ext: json['ext'] as String? ?? 'mp4',
      url: json['url'] as String,
      size: json['size'] as int?,
      isHLS: json['isHLS'] as bool? ?? false,
      replayHeaders: (json['replayHeaders'] as Map<String, dynamic>?)
          ?.map((k, v) => MapEntry(k, v as String)),
    );
  }
}

/// Result from the backend extract API (sync or polling).
class ExtractResult {
  final String? jobId;
  final String? title;
  final String? thumbnail;
  final List<ExtractFormat>? formats;
  final String? error;

  const ExtractResult({
    this.jobId,
    this.title,
    this.thumbnail,
    this.formats,
    this.error,
  });

  bool get isComplete => formats != null && formats!.isNotEmpty;
  bool get isFailed => error != null;
}

/// FIXED: Service for calling the backend extractor API with improved error handling.
class BackendApiService {
  final Dio _dio;
  final String _baseUrl;
  final Duration _pollInterval;
  
  // FIXED: Add retry configuration
  static const int _maxRetries = 3;
  static const int _maxPollAttempts = 30; // 30 attempts * 2 sec = 60 sec max

  BackendApiService({String? baseUrl, Dio? dio, Duration? pollInterval})
      : _baseUrl = baseUrl ?? AppConfig.backendBaseUrl,
        _pollInterval = pollInterval ?? const Duration(seconds: 2),
        _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: Duration(seconds: AppConfig.extractTimeout),
              headers: {'Content-Type': 'application/json'},
            ));

  /// FIXED: Submit a URL for extraction with retry logic.
  Future<ExtractResult> extract(String url, {String? referer, String? userAgent}) async {
    int retryCount = 0;
    
    while (retryCount < _maxRetries) {
      try {
        final response = await _dio.post(
          '\/api/v1/extract',
          data: {
            'url': url,
            if (referer != null) 'referer': referer,
            if (userAgent != null) 'userAgent': userAgent,
          },
        );

        final data = response.data as Map<String, dynamic>;

        if (response.statusCode == 200 && data['jobId'] == null) {
          // Synchronous result – formats ready
          final formats = (data['formats'] as List?)
              ?.cast<Map<String, dynamic>>()
              .map((f) => ExtractFormat.fromJson(f))
              .toList();
          return ExtractResult(
            title: data['title'] as String?,
            thumbnail: data['thumbnail'] as String?,
            formats: formats,
          );
        }

        if (response.statusCode == 202) {
          // Async – return jobId for polling
          return ExtractResult(jobId: data['jobId'] as String?);
        }

        return ExtractResult(error: 'Unexpected response: ${response.statusCode}');
        
      } on DioException catch (e) {
        retryCount++;
        
        // FIXED: Distinguish between retryable and non-retryable errors
        if (_isRetryableError(e) && retryCount < _maxRetries) {
          await Future.delayed(Duration(seconds: retryCount)); // Exponential backoff
          continue;
        }
        
        return ExtractResult(error: _getErrorMessage(e));
      }
    }
    
    return const ExtractResult(error: 'Max retries exceeded');
  }

  /// FIXED: Poll for a job result with timeout and error handling.
  Future<ExtractResult> pollResult(String jobId) async {
    int pollAttempts = 0;
    
    while (pollAttempts < _maxPollAttempts) {
      try {
        final response = await _dio.get(
          '$_baseUrl/api/v1/result/$jobId',
          options: Options(receiveTimeout: const Duration(seconds: 5)),
        );

        final data = response.data as Map<String, dynamic>;
        final status = data['status'] as String?;

        if (status == 'completed') {
          final formats = (data['formats'] as List?)
              ?.cast<Map<String, dynamic>>()
              .map((f) => ExtractFormat.fromJson(f))
              .toList();
          return ExtractResult(
            title: data['title'] as String?,
            thumbnail: data['thumbnail'] as String?,
            formats: formats,
          );
        }

        if (status == 'failed') {
          final errorMsg = data['error'] as String? ?? 'Extraction failed';
          return ExtractResult(error: errorMsg);
        }

        // 'waiting' or 'active' – keep polling
        pollAttempts++;
        await Future.delayed(_pollInterval);
        
      } on DioException catch (e) {
        // FIXED: Handle network errors during polling
        if (_isRetryableError(e) && pollAttempts < _maxPollAttempts) {
          pollAttempts++;
          await Future.delayed(_pollInterval);
          continue;
        }
        
        return ExtractResult(jobId: jobId, error: _getErrorMessage(e));
      }
    }
    
    // FIXED: Timeout after max poll attempts
    return ExtractResult(jobId: jobId, error: 'Polling timeout - job took too long');
  }

  /// FIXED: Helper to determine if error is retryable
  bool _isRetryableError(DioException e) {
    return e.type == DioExceptionType.connectionTimeout ||
           e.type == DioExceptionType.receiveTimeout ||
           e.type == DioExceptionType.sendTimeout ||
           (e.response?.statusCode ?? 0) >= 500;
  }

  /// FIXED: Helper to get user-friendly error message
  String _getErrorMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timeout - check your internet';
      case DioExceptionType.receiveTimeout:
        return 'Server took too long to respond';
      case DioExceptionType.connectionError:
        return 'Connection failed - check your internet';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode ?? 0;
        if (statusCode == 404) return 'Extraction service not found';
        if (statusCode == 429) return 'Too many requests - try again later';
        if (statusCode >= 500) return 'Server error - try again later';
        return 'Request failed (\)';
      default:
        return 'Network error - try again';
    }
  }
}
