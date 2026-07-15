import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';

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

  void _showQualityPicker(BuildContext context) {
    final mediaUrls = ref.read(detectedMediaProvider);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Detected Media', style: Theme.of(context).textTheme.titleLarge),
            ),
            ...mediaUrls.map((url) => ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: Text(Uri.decodeComponent(url.split('/').last), maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.download),
              onTap: () {
                Navigator.of(ctx).pop();
                _startDownload(url);
              },
            )),
          ],
        ),
      ),
    );
  }
}
