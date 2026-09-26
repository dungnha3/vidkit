import 'package:flutter/foundation.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/direct_media_policy.dart';

enum PasteLinkStatus {
  initial,
  resolving,
  previewReady,
  mediaReady,
  noMedia,
  downloadStarted,
  error,
}

@immutable
class PasteLinkState {
  const PasteLinkState({
    this.status = PasteLinkStatus.initial,
    this.pageUrl = '',
    this.title,
    this.thumbnailUrl,
    this.mediaUrls = const [],
    this.errorMessage,
  });

  final PasteLinkStatus status;
  final String pageUrl;
  final String? title;
  final String? thumbnailUrl;
  final List<String> mediaUrls;
  final String? errorMessage;
}

class PasteLinkController extends ValueNotifier<PasteLinkState> {
  PasteLinkController() : super(const PasteLinkState());

  var _generation = 0;

  int beginResolution(String pageUrl) {
    final session = ++_generation;
    value = PasteLinkState(
      status: PasteLinkStatus.resolving,
      pageUrl: _normalizePageUrl(pageUrl),
    );
    return session;
  }

  int beginPage(String pageUrl) {
    final session = ++_generation;
    value = PasteLinkState(
      status: PasteLinkStatus.previewReady,
      pageUrl: _normalizePageUrl(pageUrl),
    );
    return session;
  }

  void start(String pageUrl) => beginResolution(pageUrl);

  void pageLoaded({
    int? session,
    String? pageUrl,
    String? title,
    String? thumbnailUrl,
  }) {
    if (!_ownsOptional(session, pageUrl)) return;
    final currentStatus = value.status;
    value = PasteLinkState(
      status:
          currentStatus == PasteLinkStatus.downloadStarted ||
              currentStatus == PasteLinkStatus.error
          ? currentStatus
          : value.mediaUrls.isEmpty
          ? PasteLinkStatus.previewReady
          : PasteLinkStatus.mediaReady,
      pageUrl: value.pageUrl,
      title: _nonEmpty(title) ?? value.title,
      thumbnailUrl: _nonEmpty(thumbnailUrl) ?? value.thumbnailUrl,
      mediaUrls: value.mediaUrls,
      errorMessage: value.errorMessage,
    );
  }

  void addMediaUrl(
    String url, {
    int? session,
    String? pageUrl,
    String contentType = '',
    String resourceType = '',
  }) {
    if (!_ownsOptional(session, pageUrl) ||
        value.status == PasteLinkStatus.downloadStarted) {
      return;
    }
    if (!isDownloadableMediaUrl(
          url,
          contentType: contentType,
          resourceType: resourceType,
        ) ||
        value.mediaUrls.contains(url)) {
      return;
    }

    value = PasteLinkState(
      status: PasteLinkStatus.mediaReady,
      pageUrl: value.pageUrl,
      title: value.title,
      thumbnailUrl: value.thumbnailUrl,
      mediaUrls: [...value.mediaUrls, url],
    );
  }

  void markNoMedia() {
    if (value.status != PasteLinkStatus.previewReady ||
        value.mediaUrls.isNotEmpty) {
      return;
    }
    value = PasteLinkState(
      status: PasteLinkStatus.noMedia,
      pageUrl: value.pageUrl,
      title: value.title,
      thumbnailUrl: value.thumbnailUrl,
      mediaUrls: value.mediaUrls,
    );
  }

  void downloadStarted() {
    if (value.status != PasteLinkStatus.mediaReady) return;
    value = PasteLinkState(
      status: PasteLinkStatus.downloadStarted,
      pageUrl: value.pageUrl,
      title: value.title,
      thumbnailUrl: value.thumbnailUrl,
      mediaUrls: value.mediaUrls,
    );
  }

  void fail(
    String? legacyMessage, {
    int? session,
    String? pageUrl,
    String? message,
  }) {
    if (!_ownsOptional(session, pageUrl)) return;
    final actualMessage = message ?? legacyMessage;
    if (actualMessage == null) return;
    value = PasteLinkState(
      status: PasteLinkStatus.error,
      pageUrl: value.pageUrl,
      title: value.title,
      thumbnailUrl: value.thumbnailUrl,
      mediaUrls: value.mediaUrls,
      errorMessage: actualMessage,
    );
  }

  void invalidate() {
    _generation++;
    value = const PasteLinkState();
  }

  void reset() => invalidate();

  bool owns({required int session, required String pageUrl}) {
    return session == _generation &&
        _normalizePageUrl(pageUrl) == value.pageUrl;
  }

  List<ExtractFormat> get formats => value.mediaUrls
      .map(
        (url) {
          final hint = FeatureGate.inferQualityFromUrl(url);
          final pageUri = Uri.tryParse(value.pageUrl);
          return ExtractFormat(
            quality: hint,
            isAuthoritative: false,
            displayHint: hint,
            ext: _extensionFor(url),
            url: url,
            size: null,
            isHLS: false,
            replayHeaders: pageUri == null
                ? null
                : {'Referer': pageUri.origin},
          );
        },
      )
      .toList(growable: false);

  bool _ownsOptional(int? session, String? pageUrl) {
    if (session == null && pageUrl == null) return true;
    if (session == null || pageUrl == null) return false;
    return owns(session: session, pageUrl: pageUrl);
  }

  static String _normalizePageUrl(String pageUrl) {
    final parsed = Uri.tryParse(pageUrl.trim());
    return parsed?.toString() ?? pageUrl.trim();
  }

  static String? _nonEmpty(String? text) {
    final normalized = text?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  static bool isDownloadableMediaUrl(
    String url, {
    required String contentType,
    required String resourceType,
  }) {
    return DirectMediaPolicy.isDirectVideo(
      url,
      contentType: contentType,
      resourceType: resourceType,
    );
  }

  static String extensionFor(String url) => _extensionFor(url);

  static String _extensionFor(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final extension in const ['mp4', 'webm', 'mov', 'avi', 'mkv']) {
      if (path.endsWith('.$extension')) return extension;
    }
    final lower = url.toLowerCase();
    if (lower.contains('video_mp4') || lower.contains('mime=video')) {
      return 'mp4';
    }
    return 'unknown';
  }
}
