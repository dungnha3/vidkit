class ExtractFormat {
  const ExtractFormat({
    required this.quality,
    required this.ext,
    required this.url,
    this.size,
    this.isHLS = false,
    this.replayHeaders,
    this.isAuthoritative = true,
    this.displayHint,
  });

  factory ExtractFormat.fromJson(Map<String, dynamic> json) {
    return ExtractFormat(
      quality: json['quality'] as String? ?? 'source',
      ext: json['ext'] as String? ?? 'mp4',
      url: json['url'] as String,
      size: json['size'] as int?,
      isHLS: json['isHLS'] as bool? ?? false,
      isAuthoritative: json['isAuthoritative'] as bool? ?? true,
      displayHint: json['displayHint'] as String?,
      replayHeaders: (json['replayHeaders'] as Map<String, dynamic>?)
          ?.map((k, v) => MapEntry(k, v as String)),
    );
  }

  final String quality;
  final String ext;
  final String url;
  final int? size;
  final bool isHLS;
  final Map<String, String>? replayHeaders;
  final bool isAuthoritative;
  final String? displayHint;
}

class ExtractResult {
  const ExtractResult({
    this.jobId,
    this.title,
    this.thumbnail,
    this.formats,
    this.error,
  });
  final String? jobId;
  final String? title;
  final String? thumbnail;
  final List<ExtractFormat>? formats;
  final String? error;

  bool get isComplete => formats != null && formats!.isNotEmpty;
  bool get isFailed => error != null;
}
