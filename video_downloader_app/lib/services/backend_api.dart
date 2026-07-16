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

  const ExtractResult({this.jobId, this.title, this.thumbnail, this.formats});

  bool get isComplete => formats != null && formats!.isNotEmpty;
}

/// Service for calling the backend extractor API.
/// Falls back to polling when the backend returns a 202 (async job).
class BackendApiService {
  final Dio _dio;
  final String _baseUrl;

  BackendApiService({String? baseUrl, Dio? dio})
      : _baseUrl = baseUrl ?? AppConfig.backendBaseUrl,
        _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: Duration(seconds: AppConfig.extractTimeout),
              headers: {'Content-Type': 'application/json'},
            ));

  /// Submit a URL for extraction.
  /// Returns [ExtractResult] with either formats (sync) or a jobId (async).
  Future<ExtractResult> extract(String url, {String? referer, String? userAgent}) async {
    try {
      final response = await _dio.post(
        '$_baseUrl/api/v1/extract',
        data: {
          'url': url,
          if (referer != null) 'referer': referer,
          if (userAgent != null) 'userAgent': userAgent,
        },
      );

      final data = response.data as Map<String, dynamic>;

      if (response.statusCode == 200 && data['jobId'] == null) {
        // Synchronous result — formats ready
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
        // Async — return jobId for polling
        return ExtractResult(jobId: data['jobId'] as String?);
      }

      return const ExtractResult();
    } on DioException {
      return const ExtractResult();
    }
  }

  /// Poll for a job result by [jobId].
  /// Returns complete result when done, or a new [jobId] if still pending.
  Future<ExtractResult> pollResult(String jobId) async {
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
        return const ExtractResult();
      }

      // 'waiting' or 'active' — keep polling
      return ExtractResult(jobId: jobId);
    } on DioException {
      return ExtractResult(jobId: jobId);
    }
  }
}
