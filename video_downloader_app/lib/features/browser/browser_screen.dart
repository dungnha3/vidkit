import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/browser/widgets/running_downloads_progress_bar.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/services/suggestion_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';

import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/models/tab_instance.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/feature_gate.dart';

part 'browser_tabs.dart';

bool _isAdBlockDisabledForHost(String host, List<String> disabledDomains) {
  host = host.toLowerCase().trim();
  if (host.startsWith('www.')) {
    host = host.substring(4);
  }
  for (final disabled in disabledDomains) {
    var d = disabled.toLowerCase().trim();
    if (d.startsWith('www.')) {
      d = d.substring(4);
    }
    if (host == d || host.endsWith('.$d') || d.endsWith('.$host')) {
      return true;
    }
  }
  return false;
}

// BrowserView - Widget trình duyệt thực tế với InAppWebView
class BrowserView extends ConsumerStatefulWidget {
  const BrowserView({required this.tabId, required this.initialUrl, super.key});
  final String tabId;
  final String initialUrl;

  @override
  ConsumerState<BrowserView> createState() => _BrowserViewState();
}

class _BrowserViewState extends ConsumerState<BrowserView> {
  final ValueNotifier<bool> _isLoading = ValueNotifier(true);
  final ValueNotifier<double> _progress = ValueNotifier(0);
  final LegalComplianceService _legalService = LegalComplianceService.instance;

  @override
  void dispose() {
    _isLoading.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final adBlockManager = ref.read(adBlockManagerProvider);
      if (!adBlockManager.isInitialized) {
        adBlockManager.initialize();
      }
    });
  }

  Future<void> _updateControllerAdBlockSettings(
    InAppWebViewController controller,
    bool isAdBlockGloballyEnabled,
    List<String> disabledDomains,
  ) async {
    final currentUrl = await controller.getUrl();
    final host = currentUrl?.host.toLowerCase() ?? '';
    final isAdBlockActiveForPage =
        isAdBlockGloballyEnabled &&
        host.isNotEmpty &&
        !_isAdBlockDisabledForHost(host, disabledDomains);

    final popupBlockDisabledDomains = ref.read(
      popupBlockDisabledDomainsProvider,
    );
    final isPopupBlockActiveForPage =
        host.isEmpty || !popupBlockDisabledDomains.contains(host);

    final adBlockManager = ref.read(adBlockManagerProvider);
    final blockers = isAdBlockActiveForPage
        ? [
            if (adBlockManager.getCssContentBlocker() != null)
              adBlockManager.getCssContentBlocker()!,
          ]
        : <ContentBlocker>[];

    await controller.setSettings(
      settings: InAppWebViewSettings(
        contentBlockers: blockers,
        supportMultipleWindows: !isPopupBlockActiveForPage,
        javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
      ),
    );

    await controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(adBlockerEnabledProvider, (previous, next) {
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(
          controller,
          next,
          ref.read(adBlockDisabledDomainsProvider),
        );
      }
    });

    ref.listen<List<String>>(adBlockDisabledDomainsProvider, (previous, next) {
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(
          controller,
          ref.read(adBlockerEnabledProvider),
          next,
        );
      }
    });

    final tabs = ref.watch(tabsProvider);
    final tab = tabs.firstWhere(
      (t) => t.id == widget.tabId,
      orElse: () => TabInstance(id: widget.tabId, url: widget.initialUrl),
    );

    if (tab.isSuspended) {
      return ColoredBox(
        color: const Color(0xFF0B0F19),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.circle_outlined,
                size: 64,
                color: Colors.white24,
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)?.tabSuspendedTitle ??
                    'Tab paused to save memory',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)?.tabSuspendedDesc ??
                    'Tap to automatically reload page',
                style: const TextStyle(color: Colors.white38, fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, color: Colors.black, size: 18),
                label: Text(
                  AppLocalizations.of(context)?.tabReloadAction ??
                      'Reload page',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  ref.read(tabsProvider.notifier).restoreTab(widget.tabId);
                },
              ),
            ],
          ),
        ),
      );
    }

    final host = Uri.tryParse(tab.url)?.host.toLowerCase() ?? '';

    final adBlockManager = ref.watch(adBlockManagerProvider);
    final isAdBlockGloballyEnabled = ref.watch(adBlockerEnabledProvider);
    final adBlockDisabledDomains = ref.watch(adBlockDisabledDomainsProvider);
    final popupBlockDisabledDomains = ref.watch(
      popupBlockDisabledDomainsProvider,
    );

    final isAdBlockActiveForPage =
        isAdBlockGloballyEnabled &&
        host.isNotEmpty &&
        !_isAdBlockDisabledForHost(host, adBlockDisabledDomains);

    final isPopupBlockActiveForPage =
        host.isEmpty || !popupBlockDisabledDomains.contains(host);
    final blockers = isAdBlockActiveForPage
        ? [
            if (adBlockManager.getCssContentBlocker() != null)
              adBlockManager.getCssContentBlocker()!,
          ]
        : <ContentBlocker>[];

    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(
            url: WebUri(
              NetworkDestinationPolicy.isSyntacticallyAllowed(
                    Uri.tryParse(widget.initialUrl) ?? Uri(),
                  )
                  ? widget.initialUrl
                  : 'https://www.google.com',
            ),
          ),
          initialSettings: InAppWebViewSettings(
            contentBlockers: blockers,
            mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
            allowsInlineMediaPlayback: true,
            mediaPlaybackRequiresUserGesture: false,
            supportMultipleWindows: !isPopupBlockActiveForPage,
            javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
            transparentBackground: false,
            cacheEnabled: true,
            hardwareAcceleration: true,
          ),
          onWebViewCreated: (controller) {
            ref
                .read(tabsProvider.notifier)
                .updateController(widget.tabId, controller);

            // Register JS handler for video detection
            controller.addJavaScriptHandler(
              handlerName: 'onVideoDetected',
              callback: (args) async {
                if (args.isNotEmpty && args[0] is String) {
                  final videoUrl = args[0] as String;
                  if (videoUrl.isNotEmpty &&
                      !videoUrl.startsWith('blob:') &&
                      !videoUrl.startsWith('data:')) {
                    final uri = Uri.tryParse(videoUrl);
                    if (uri != null) {
                      try {
                        await NetworkDestinationPolicy.validate(uri);
                        _notifyVideoDetected(videoUrl);
                      } on NetworkDestinationException {
                        // Ignore media candidates targeting local/private networks.
                      }
                    }
                  }
                }
                return null;
              },
            );

            // Also update the global controller if this is the active tab!
            final activeTabId = ref.read(activeTabIdProvider);
            if (widget.tabId == activeTabId) {
              ref
                  .read(webViewControllerProvider.notifier)
                  .setController(controller);
            }
          },
          shouldInterceptRequest: (controller, request) async {
            return _interceptRequest(controller, request);
          },
          onLoadStart: (controller, url) async {
            _isLoading.value = true;
            _progress.value = 0;
            ref
                .read(tabsProvider.notifier)
                .updateUrl(widget.tabId, url.toString());
            ref.read(tabsProvider.notifier).setLoading(widget.tabId, true);
            ref.read(tabsProvider.notifier).resetBlockedCount(widget.tabId);

            // CHECK: Block YouTube and restricted domains
            if (url != null &&
                _legalService.shouldBlockNavigation(url.toString())) {
              await controller.stopLoading();
              if (mounted) _legalService.showYouTubeBlockedDialog(context);
            }
          },
          onLoadStop: (controller, url) async {
            _isLoading.value = false;
            _progress.value = 1;
            ref.read(tabsProvider.notifier).setLoading(widget.tabId, false);

            // Inject CSS ẩn quảng cáo sau khi load xong
            if (isAdBlockActiveForPage) {
              final adBlockManager = ref.read(adBlockManagerProvider);
              if (adBlockManager.isInitialized) {
                final css = adBlockManager.getAdBlockingCSS();
                if (css.isNotEmpty) {
                  await controller.injectCSSCode(source: css);
                }
              }
            }

            // Inject JS script to monitor video play events and detect elements dynamically
            await controller.evaluateJavascript(
              source: '''
              (function() {
                function scanVideos() {
                  document.querySelectorAll('video').forEach(function(v) {
                    var src = v.currentSrc || v.src;
                    if (src && !src.startsWith('blob:') && !src.startsWith('data:')) {
                      window.flutter_inappwebview.callHandler('onVideoDetected', src);
                    }
                    
                    if (!v.hasVideoPlayListener) {
                      v.hasVideoPlayListener = true;
                      v.addEventListener('play', function() {
                        var pSrc = v.currentSrc || v.src;
                        if (pSrc && !pSrc.startsWith('blob:') && !pSrc.startsWith('data:')) {
                          window.flutter_inappwebview.callHandler('onVideoDetected', pSrc);
                        }
                      });
                    }
                  });

                  document.querySelectorAll('video source').forEach(function(s) {
                    if (s.src && !s.src.startsWith('blob:') && !s.src.startsWith('data:')) {
                      window.flutter_inappwebview.callHandler('onVideoDetected', s.src);
                    }
                  });

                  document.querySelectorAll('iframe').forEach(function(f) {
                    if (f.src && (f.src.contains('player.vimeo.com') || f.src.contains('youtube.com/embed'))) {
                      window.flutter_inappwebview.callHandler('onVideoDetected', f.src);
                    }
                  });
                }

                scanVideos();

                if (window.videoScanIntervalId) {
                  clearInterval(window.videoScanIntervalId);
                }
                window.videoScanIntervalId = setInterval(scanVideos, 2000);
              })();
            ''',
            );

            // Cập nhật title
            final title = await controller.getTitle();
            if (title != null && title.isNotEmpty) {
              ref.read(tabsProvider.notifier).updateTitle(widget.tabId, title);
            }
            if (url != null) {
              ref
                  .read(historyProvider.notifier)
                  .add(title ?? '', url.toString());
            }
          },
          onProgressChanged: (controller, progress) {
            _progress.value = progress / 100;
          },
          onReceivedError: (controller, request, error) {
            _isLoading.value = false;
          },
          shouldOverrideUrlLoading: (controller, navigationAction) async {
            final url = navigationAction.request.url?.toString() ?? '';
            final uri = Uri.tryParse(url);
            if (uri == null) return NavigationActionPolicy.CANCEL;
            try {
              await NetworkDestinationPolicy.validate(uri);
            } on NetworkDestinationException {
              return NavigationActionPolicy.CANCEL;
            }

            // CHECK: Block navigation to restricted domains
            if (_legalService.shouldBlockNavigation(url)) {
              if (mounted) _legalService.showYouTubeBlockedDialog(context);
              return NavigationActionPolicy.CANCEL;
            }

            // Kiểm tra chặn navigation đến trang cờ bạc
            if (isAdBlockActiveForPage) {
              final adBlockManager = ref.read(adBlockManagerProvider);
              if (adBlockManager.shouldBlockNavigation(url)) {
                return NavigationActionPolicy.CANCEL;
              }
            }

            return NavigationActionPolicy.ALLOW;
          },
        ),
        // Progress indicator
        ValueListenableBuilder<bool>(
          valueListenable: _isLoading,
          builder: (context, isLoading, child) {
            if (!isLoading) return const SizedBox.shrink();
            return ValueListenableBuilder<double>(
              valueListenable: _progress,
              builder: (context, progress, child) {
                return LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  /// Intercept request để phát hiện video (auto-detect) và chặn quảng cáo hiệu năng cao
  Future<WebResourceResponse?> _interceptRequest(
    InAppWebViewController controller,
    WebResourceRequest request,
  ) async {
    final url = request.url.toString();

    final urlLower = url.toLowerCase();

    // EARLY EXIT: Bỏ qua kiểm tra Adblock cho các file video chunks (HLS/DASH) để chống giật lag
    final isVideoChunk =
        urlLower.endsWith('.ts') ||
        urlLower.contains('.ts?') ||
        urlLower.endsWith('.m4s') ||
        urlLower.contains('.m4s?');

    if (!isVideoChunk) {
      final isAdBlockGloballyEnabled = ref.read(adBlockerEnabledProvider);
      final adBlockDisabledDomains = ref.read(adBlockDisabledDomainsProvider);

      // Check page domain synchronously from memory (avoiding async bridge call to controller.getUrl() which lags Webview)
      final tabs = ref.read(tabsProvider);
      final tabIndex = tabs.indexWhere((t) => t.id == widget.tabId);
      final pageHost = tabIndex != -1
          ? Uri.tryParse(tabs[tabIndex].url)?.host.toLowerCase() ?? ''
          : '';

      final isAdBlockActiveForPage =
          isAdBlockGloballyEnabled &&
          pageHost.isNotEmpty &&
          !_isAdBlockDisabledForHost(pageHost, adBlockDisabledDomains);

      // We still run Dart check for extra safety, but it's much faster now since video chunks are skipped.
      // (Native ContentBlockers handle the rest)
      if (isAdBlockActiveForPage) {
        final adBlockManager = ref.read(adBlockManagerProvider);
        if (adBlockManager.shouldBlockRequest(url)) {
          debugPrint('🚫 AdBlock blocked: $url');
          // Increment blocked count silently
          Future.microtask(() {
            ref.read(tabsProvider.notifier).incrementBlockedCount(widget.tabId);
          });
          return WebResourceResponse(
            contentType: 'text/plain',
            data: Uint8List.fromList([]),
          );
        }
      }
    }

    final contentType = request.headers?['Content-Type'] ?? '';

    // Kiểm tra nếu là video
    final isVideo = _isVideoContent(url, contentType, '');

    if (isVideo) {
      // Phát hiện video -> thêm vào detected media provider
      _notifyVideoDetected(request.url.toString());
    }

    return null; // null = không intercept, để WebView load bình thường
  }

  bool _isVideoContent(String url, String contentType, String resourceType) {
    final urlLower = url.toLowerCase();

    // Cấm nhận diện các file chunk (.ts, .m4s) là video tải về để tránh spam UI
    if (urlLower.endsWith('.ts') ||
        urlLower.contains('.ts?') ||
        urlLower.endsWith('.m4s') ||
        urlLower.contains('.m4s?')) {
      return false;
    }

    // Kiểm tra content type
    if (contentType.startsWith('video/') ||
        contentType.contains('mpeg') ||
        contentType.contains('mp4')) {
      // MPEG có thể bao gồm cả mp2t (.ts), nhưng đã bị chặn bởi check ở trên
      return true;
    }

    // Kiểm tra resource type
    if (resourceType == 'media' || resourceType == 'video') {
      return true;
    }

    // Kiểm tra URL pattern
    final videoPatterns = [
      r'\.mp4(\?|$)',
      r'\.m3u8(\?|$)',
      r'\.webm(\?|$)',
      r'\.mov(\?|$)',
      r'\.avi(\?|$)',
      r'\.mkv(\?|$)',
      r'googlevideo\.com',
      r'video\.twimg\.com',
      r'fbcdn\.net.*video',
    ];

    for (final pattern in videoPatterns) {
      if (RegExp(pattern, caseSensitive: false).hasMatch(url)) {
        return true;
      }
    }

    return false;
  }

  void _notifyVideoDetected(String videoUrl) {
    // Connect to detectedMediaProvider so the UI can react
    ref.read(detectedMediaProvider.notifier).add(videoUrl);
    debugPrint('🎬 Video auto-detected: $videoUrl');
  }
}

// BrowserScreen - Màn hình trình duyệt chính với multi-tab support
