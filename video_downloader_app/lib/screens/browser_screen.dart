import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../providers/app_providers.dart';
import '../services/backend_api.dart';

class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  static const _channel = MethodChannel('com.example.video_downloader_app/download');
  static const _progressChannel = EventChannel('com.example.video_downloader_app/progress');

  InAppWebViewController? _webViewController;
  final _urlController = TextEditingController();
  StreamSubscription? _progressSubscription;
  final BackendApiService _backendApi = BackendApiService();
  bool _backendExtractAttempted = false;

  @override
  void initState() {
    super.initState();
    _progressSubscription = _progressChannel.receiveBroadcastStream().listen((data) {
      if (data is Map) {
        final progress = (data['progress'] as num?)?.toDouble() ?? 0;
        final status = data['status'] as String? ?? '';
        ref.read(downloadProvider.notifier).update(progress, status);
        // Also update the downloads list (latest task gets progress)
        final tasks = ref.read(downloadsListProvider);
        if (tasks.isNotEmpty) {
          final last = tasks.last;
          if (progress >= 100) {
            ref.read(downloadsListProvider.notifier).markComplete(last.id);
          } else {
            ref.read(downloadsListProvider.notifier).updateProgress(last.id, progress);
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _progressSubscription?.cancel();
    super.dispose();
  }

  void _startDownload(String url) {
    final taskId = DateTime.now().millisecondsSinceEpoch.toString();
    final title = Uri.decodeComponent(url.split('/').last);
    ref.read(downloadsListProvider.notifier).add(DownloadTask(
      id: taskId, url: url, title: title, progress: 0, status: 'starting',
    ));
    _channel.invokeMethod('startDownload', {'url': url});
  }

  Future<void> _tryBackendExtract(String pageUrl) async {
    if (_backendExtractAttempted) return;
    _backendExtractAttempted = true;

    final detected = ref.read(detectedMediaProvider);
    if (detected.isNotEmpty) return; // already found media via interception

    final result = await _backendApi.extract(pageUrl, referer: pageUrl);

    if (result.formats != null && result.formats!.isNotEmpty) {
      for (final fmt in result.formats!) {
        ref.read(detectedMediaProvider.notifier).add(fmt.url);
      }
      return;
    }

    if (result.jobId != null) {
      // Poll for async result
      final start = DateTime.now();
      while (DateTime.now().difference(start).inMilliseconds < AppConfig.maxPollTimeMs) {
        await Future.delayed(const Duration(milliseconds: AppConfig.pollIntervalMs));
        final pollResult = await _backendApi.pollResult(result.jobId!);
        if (pollResult.formats != null && pollResult.formats!.isNotEmpty) {
          for (final fmt in pollResult.formats!) {
            ref.read(detectedMediaProvider.notifier).add(fmt.url);
          }
          return;
        }
        if (pollResult.jobId == null) return; // failed or completed without formats
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detectedMedia = ref.watch(detectedMediaProvider);
    final downloadState = ref.watch(downloadProvider);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _urlController,
          decoration: InputDecoration(
            hintText: 'Enter URL...',
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          textInputAction: TextInputAction.go,
          onSubmitted: (url) {
            _webViewController?.loadUrl(
              urlRequest: URLRequest(url: WebUri(url)),
            );
          },
        ),
      ),
      floatingActionButton: detectedMedia.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _showQualityPicker(context),
              icon: const Icon(Icons.download_for_offline),
              label: Text(detectedMedia.length.toString()),
            )
          : null,
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri('https://www.w3schools.com/html/html5_video.asp')),
              initialSettings: InAppWebViewSettings(useShouldInterceptRequest: true),
              onWebViewCreated: (controller) => _webViewController = controller,
              onLoadStop: (controller, url) {
                if (url != null) {
                  _urlController.text = url.toString();
                  _backendExtractAttempted = false;
                  Future.delayed(const Duration(seconds: 2), () {
                    _tryBackendExtract(url.toString());
                  });
                }
              },
              shouldInterceptRequest: (controller, request) async {
                final url = request.url.toString().toLowerCase();
                final contentType = request.headers?['Content-Type']?.toLowerCase() ?? '';

                final isMedia = url.endsWith('.mp4') || url.endsWith('.webm') || url.endsWith('.m3u8') || contentType.startsWith('video/') || contentType.startsWith('audio/');

                if (isMedia) {
                  final mediaUrl = request.url.toString();
                  ref.read(detectedMediaProvider.notifier).add(mediaUrl);
                }
                return null;
              },
            ),
          ),
          if (downloadState.status != 'Ready')
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.grey[900],
              child: Column(
                children: [
                  Text(downloadState.status),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(value: (downloadState.progress / 100).clamp(0, 1)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _extLabel(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (path.endsWith('.m3u8')) return 'M3U8';
    if (path.endsWith('.webm')) return 'WEBM';
    if (path.endsWith('.mp4')) return 'MP4';
    return 'MEDIA';
  }

  Color _badgeColor(String label) {
    switch (label) {
      case 'MP4':   return const Color(0xFF06B6D4); // cyan
      case 'WEBM':  return const Color(0xFF22C55E); // green
      case 'M3U8':  return const Color(0xFFF59E0B); // amber
      default:      return const Color(0xFF9CA3AF); // grey
    }
  }

  void _showQualityPicker(BuildContext context) {
    final mediaUrls = ref.read(detectedMediaProvider);
    if (mediaUrls.isEmpty) return;
    final pageUrl = _urlController.text;
    final domain = Uri.tryParse(mediaUrls.first)?.host ?? '';
    final title = pageUrl.isNotEmpty ? pageUrl : domain;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF293244),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFF9FAFB),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                domain,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: mediaUrls.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final url = mediaUrls[i];
                  return Material(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _startDownload(url);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _badgeColor(_extLabel(url)).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _extLabel(url),
                                style: TextStyle(
                                  color: _badgeColor(_extLabel(url)),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                Uri.decodeComponent(url.split('/').last.split('?').first),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFF9FAFB), fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.download, color: Color(0xFFFF3B30), size: 22),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
