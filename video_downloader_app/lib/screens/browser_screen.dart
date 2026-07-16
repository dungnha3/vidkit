import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../providers/app_providers.dart';
import '../services/adblock_manager.dart';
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

  bool _canGoBack = false;
  bool _canGoForward = false;
  bool _isLoading = false;
  bool _isDesktopMode = false;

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

  void _loadUrl(String value) {
    String targetUrl = value.trim();
    if (targetUrl.isEmpty) return;
    if (!targetUrl.startsWith('http://') && !targetUrl.startsWith('https://')) {
      if (targetUrl.contains('.') && !targetUrl.contains(' ')) {
        targetUrl = 'https://$targetUrl';
      } else {
        targetUrl = 'https://www.google.com/search?q=${Uri.encodeComponent(targetUrl)}';
      }
    }
    _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(targetUrl)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detectedMedia = ref.watch(detectedMediaProvider);
    final downloadState = ref.watch(downloadProvider);

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 84,
        leading: Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_back,
                size: 20,
                color: _canGoBack ? Colors.white : Colors.grey[700],
              ),
              onPressed: _canGoBack
                  ? () => _webViewController?.goBack()
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.home, size: 20),
              onPressed: () {
                _webViewController?.loadUrl(
                  urlRequest: URLRequest(url: WebUri('https://www.google.com')),
                );
              },
            ),
          ],
        ),
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 10, right: 6),
                child: Icon(Icons.lock, size: 14, color: Color(0xFF9CA3AF)),
              ),
              Expanded(
                child: TextField(
                  controller: _urlController,
                  style: const TextStyle(fontSize: 14, color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Search or enter URL...',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  textInputAction: TextInputAction.go,
                  onSubmitted: _loadUrl,
                ),
              ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
                  ),
                )
              else
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.refresh, size: 18, color: Color(0xFF9CA3AF)),
                  onPressed: () {
                    _webViewController?.reload();
                  },
                ),
              const SizedBox(width: 8),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.arrow_forward,
              size: 20,
              color: _canGoForward ? Colors.white : Colors.grey[700],
            ),
            onPressed: _canGoForward
                ? () => _webViewController?.goForward()
                : null,
          ),
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Multi-tab is locked for Free users')),
              );
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFF9FAFB), width: 1.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '1',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFFF9FAFB)),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            color: const Color(0xFF151B2C),
            onSelected: (value) async {
              if (value == 'clear') {
                await InAppWebViewController.clearAllCache();
                final cookieManager = CookieManager.instance();
                await cookieManager.deleteAllCookies();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cache & cookies cleared successfully')),
                  );
                }
              } else if (value == 'desktop') {
                setState(() {
                  _isDesktopMode = !_isDesktopMode;
                });
                final desktopUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";
                await _webViewController?.setSettings(
                  settings: InAppWebViewSettings(
                    userAgent: _isDesktopMode ? desktopUA : "",
                    preferredContentMode: _isDesktopMode ? UserPreferredContentMode.DESKTOP : UserPreferredContentMode.MOBILE,
                  ),
                );
                _webViewController?.reload();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'desktop',
                child: Row(
                  children: [
                    Icon(
                      _isDesktopMode ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 18,
                      color: const Color(0xFF9CA3AF),
                    ),
                    const SizedBox(width: 8),
                    const Text('Desktop site', style: TextStyle(color: Color(0xFFF9FAFB))),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: Color(0xFF9CA3AF)),
                    SizedBox(width: 8),
                    Text('Clear cache', style: TextStyle(color: Color(0xFFF9FAFB))),
                  ],
                ),
              ),
            ],
          ),
        ],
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
              initialUrlRequest: URLRequest(url: WebUri('https://www.google.com')),
              initialSettings: InAppWebViewSettings(useShouldInterceptRequest: true),
              onWebViewCreated: (controller) {
                _webViewController = controller;
                ref.read(webViewControllerProvider.notifier).setController(controller);
              },
              onLoadStart: (controller, url) {
                setState(() {
                  _isLoading = true;
                });
              },
              onLoadStop: (controller, url) async {
                if (url != null) {
                  _urlController.text = url.toString();
                  _backendExtractAttempted = false;
                  Future.delayed(const Duration(seconds: 2), () {
                    _tryBackendExtract(url.toString());
                  });
                }
                final canBack = await controller.canGoBack();
                final canForward = await controller.canGoForward();
                setState(() {
                  _isLoading = false;
                  _canGoBack = canBack;
                  _canGoForward = canForward;
                });
              },
              shouldInterceptRequest: (controller, request) async {
                // AdBlock: block known ad domains
                if (AdBlockManager.isBlocked(request.url.toString())) return null;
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
