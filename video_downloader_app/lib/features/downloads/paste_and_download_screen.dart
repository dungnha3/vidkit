import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/downloads/paste_link_controller.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/browser_cookie_service.dart';
import 'package:video_downloader_app/services/clipboard_service.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import 'package:video_downloader_app/widgets/no_ads_button.dart';

class PasteAndDownloadScreen extends ConsumerStatefulWidget {
  const PasteAndDownloadScreen({
    super.key,
    this.siteName = 'Video',
    this.siteIcon = Icons.video_library,
    this.siteColor,
    this.initialUrl,
    this.preferAudio = false,
    this.onLocalMedia,
    this.fileExists,
    this.validateDestination,
  });

  final String siteName;
  final IconData siteIcon;
  final Color? siteColor;
  final String? initialUrl;
  final bool preferAudio;
  @visibleForTesting
  final Future<void> Function(BuildContext context, File file)? onLocalMedia;
  @visibleForTesting
  final Future<bool> Function(String path)? fileExists;
  @visibleForTesting
  final Future<Uri> Function(Uri uri)? validateDestination;

  @override
  ConsumerState<PasteAndDownloadScreen> createState() =>
      _PasteAndDownloadScreenState();
}

class _PasteAndDownloadScreenState
    extends ConsumerState<PasteAndDownloadScreen> {
  late final TextEditingController _urlController;
  final PasteLinkController _resolution = PasteLinkController();
  final ValueNotifier<double> _progress = ValueNotifier(0);
  InAppWebViewController? _webViewController;
  String? _resolvedUrl;
  String? _previewInitialUrl;
  String? _activeNavigationUrl;
  var _resolutionSession = 0;
  var _isResolving = false;
  String? _resolvingInputUrl;
  final Map<String, Map<String, String>> _capturedReplayHeaders = {};

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initialUrl = widget.initialUrl?.trim() ?? '';
      if (initialUrl.startsWith('/') || File(initialUrl).isAbsolute) {
        _processLocalFile(initialUrl);
      } else if (initialUrl.isNotEmpty) {
        _resolveLink();
      } else {
        _initPasteScreen();
      }
    });
  }

  Future<void> _initPasteScreen() async {
    final pasted = await _pasteFromClipboard();
    if (!mounted || pasted) return;
    await FeatureGuideDialog.showFirstTime(
      context,
      FeatureGuidesData.pasteLinkGuide(AppLocalizations.of(context)!),
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _resolution.invalidate();
    _resolution.dispose();
    _progress.dispose();
    super.dispose();
  }

  Future<void> _processLocalFile(String path) async {
    final file = File(path);
    final exists = widget.fileExists == null
        ? await file.exists()
        : await widget.fileExists!(path);
    if (!exists) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.downloadsPlaybackFileMissing,
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    final onLocalMedia = widget.onLocalMedia;
    if (onLocalMedia != null) {
      await onLocalMedia(context, file);
      return;
    }
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(
          filePath: file.path,
          title: file.uri.pathSegments.last,
        ),
      ),
    );
  }

  Future<void> _pickLocalVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    final path = result?.files.firstOrNull?.path;
    if (path != null) await _processLocalFile(path);
  }

  Future<bool> _pasteFromClipboard() async {
    final text = (await ClipboardService.getClipboardText())?.trim();
    if (text == null || text.isEmpty || !mounted) return false;
    if (!ClipboardService.hasVideoUrl(text) ||
        LegalComplianceService.instance.shouldBlockNavigation(text)) {
      return false;
    }
    _urlController.text = text;
    _urlController.selection = TextSelection.collapsed(offset: text.length);
    return true;
  }

  Future<void> _resolveLink() async {
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context)!;
    final url = _urlController.text.trim();
    if (_isResolving && url == _resolvingInputUrl) return;
    if (_isResolving) _resolution.invalidate();
    final uri = Uri.tryParse(url);
    final session = _resolution.beginResolution(url);
    _resolutionSession = session;
    _resolvingInputUrl = url;
    _progress.value = 0;
    setState(() => _isResolving = true);

    try {
      if (uri == null) {
        throw const NetworkDestinationException(
          'Invalid URL.',
          kind: NetworkDestinationFailure.invalid,
        );
      }
      final validate = widget.validateDestination ??
          NetworkDestinationPolicy.validate;
      await validate(uri);
      if (!mounted || !_resolution.owns(session: session, pageUrl: url)) {
        return;
      }
    } on NetworkDestinationException catch (error) {
      if (!mounted) return;
      if (!_resolution.owns(session: session, pageUrl: url)) return;
      setState(() => _isResolving = false);
      _resolvingInputUrl = null;
      _resolution.fail(
        null,
        session: session,
        pageUrl: url,
        message: switch (error.kind) {
          NetworkDestinationFailure.invalid => l10n.pasteInvalidLink,
          NetworkDestinationFailure.privateAddress =>
            l10n.pastePrivateAddressBlocked,
          NetworkDestinationFailure.unavailable => l10n.pasteNetworkUnavailable,
        },
      );
      return;
    } on SocketException {
      if (!mounted || !_resolution.owns(session: session, pageUrl: url)) return;
      setState(() => _isResolving = false);
      _resolvingInputUrl = null;
      _resolution.fail(
        null,
        session: session,
        pageUrl: url,
        message: l10n.pasteNetworkUnavailable,
      );
      return;
    } catch (_) {
      if (!mounted || !_resolution.owns(session: session, pageUrl: url)) return;
      setState(() => _isResolving = false);
      _resolvingInputUrl = null;
      _resolution.fail(
        null,
        session: session,
        pageUrl: url,
        message: l10n.pasteOpenError,
      );
      return;
    }

    if (LegalComplianceService.instance.shouldBlockNavigation(url)) {
      if (mounted) {
        await LegalComplianceService.instance.showYouTubeBlockedDialog(context);
      }
      if (mounted && _resolution.owns(session: session, pageUrl: url)) {
        setState(() => _isResolving = false);
        _resolvingInputUrl = null;
        _resolution.fail(
          null,
          session: session,
          pageUrl: url,
          message: l10n.pasteOpenError,
        );
      }
      return;
    }

    if (!mounted || !_resolution.owns(session: session, pageUrl: url)) return;
    final pageSession = _resolution.beginPage(url);
    _resolutionSession = pageSession;
    _progress.value = 0;
    setState(() {
      _isResolving = false;
      _resolvedUrl = url;
      _previewInitialUrl = url;
    });
    _resolvingInputUrl = null;
  }

  Future<void> _inspectMediaCandidate(
    String url, {
    int? session,
    String? pageUrl,
    String contentType = '',
    String resourceType = '',
    Map<String, String>? requestHeaders,
    int? videoWidth,
    int? videoHeight,
  }) async {
    if (!PasteLinkController.isDownloadableMediaUrl(
      url,
      contentType: contentType,
      resourceType: resourceType,
    )) {
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await NetworkDestinationPolicy.validate(uri);
    } on NetworkDestinationException {
      return;
    }
    if (mounted &&
        (session == null ||
            pageUrl == null ||
            _resolution.owns(session: session, pageUrl: pageUrl))) {
      final sanitized = BrowserCookieService.sanitizeReplayHeaders(
        requestHeaders,
      );
      if (sanitized != null) {
        _capturedReplayHeaders[url] = sanitized;
      }
      _resolution.addMediaUrl(
        url,
        session: session,
        pageUrl: pageUrl,
        contentType: contentType,
        resourceType: resourceType,
        videoWidth: videoWidth,
        videoHeight: videoHeight,
      );
    }
  }

  Future<void> _capturePageMetadata(
    InAppWebViewController controller, {
    required int session,
    required String pageUrl,
  }) async {
    final title = await controller.getTitle();
    if (!mounted || !_resolution.owns(session: session, pageUrl: pageUrl)) {
      return;
    }
    final thumbnail = await controller.evaluateJavascript(
      source: '''
        (function() {
          var node = document.querySelector(
            'meta[property="og:image"], meta[name="twitter:image"]'
          );
          return node ? (node.content || '') : '';
        })();
      ''',
    );
    if (!mounted || !_resolution.owns(session: session, pageUrl: pageUrl)) {
      return;
    }
    _resolution.pageLoaded(
      session: session,
      pageUrl: pageUrl,
      title: title,
      thumbnailUrl: thumbnail is String ? thumbnail : null,
    );
  }

  Future<void> _injectMediaObserver(InAppWebViewController controller) async {
    await controller.evaluateJavascript(
      source: '''
        (function() {
          function notifyMedia(v, src) {
            if (src && !src.startsWith('blob:') && !src.startsWith('data:')) {
              window.flutter_inappwebview.callHandler(
                'pasteLinkMedia',
                window.location.href,
                src,
                v ? (v.videoWidth || 0) : 0,
                v ? (v.videoHeight || 0) : 0
              );
            }
          }
          function reportMedia() {
            document.querySelectorAll('video').forEach(function(v) {
              notifyMedia(v, v.currentSrc || v.src);
              if (!v.__vidkitDimsListener) {
                v.__vidkitDimsListener = true;
                v.addEventListener('loadedmetadata', function() {
                  notifyMedia(v, v.currentSrc || v.src);
                });
              }
            });
            document.querySelectorAll('video source').forEach(function(s) {
              var parentVideo = s.closest ? s.closest('video') : s.parentElement;
              notifyMedia(parentVideo, s.src);
            });
          }
          reportMedia();
          if (!window.__vidkitPasteObserver) {
            window.__vidkitPasteObserver = new MutationObserver(reportMedia);
            window.__vidkitPasteObserver.observe(document.documentElement, {
              childList: true,
              subtree: true,
              attributes: true,
              attributeFilter: ['src']
            });
            document.addEventListener('play', reportMedia, true);
          }
        })();
      ''',
    );
  }

  void _retry() {
    final url = _resolution.value.pageUrl;
    if (url.isEmpty) return;
    final session = _resolution.beginPage(url);
    _resolutionSession = session;
    _progress.value = 0;
    if (_webViewController == null) {
      _urlController.text = url;
      unawaited(_resolveLink());
      return;
    }
    unawaited(
      _webViewController!.loadUrl(
        urlRequest: URLRequest(url: WebUri(url)),
      ),
    );
  }

  Future<void> _cancelResolution() async {
    await _webViewController?.stopLoading();
    if (mounted) _changeLink();
  }

  void _changeLink() {
    _resolution.invalidate();
    _capturedReplayHeaders.clear();
    _webViewController = null;
    _activeNavigationUrl = null;
    if (mounted) {
      setState(() {
        _resolvedUrl = null;
        _previewInitialUrl = null;
        _isResolving = false;
        _resolvingInputUrl = null;
      });
    }
  }

  Future<void> _showQualityPicker(
    List<ExtractFormat> formats,
    String? videoTitle, {
    String? thumbnailUrl,
  }) async {
    final pageUrl = _resolution.value.pageUrl;
    final session = _resolutionSession;
    final cookieService = ref.read(browserCookieServiceProvider);
    final replayFormats = await Future.wait(
      formats.map((format) async {
        final replayHeaders = await cookieService.buildReplayHeaders(
          mediaUrl: format.url,
          pageUrl: pageUrl,
          capturedHeaders: _capturedReplayHeaders[format.url],
        );
        return ExtractFormat(
          quality: format.quality,
          ext: format.ext,
          url: format.url,
          size: format.size,
          isHLS: format.isHLS,
          replayHeaders: replayHeaders ?? format.replayHeaders,
          isAuthoritative: format.isAuthoritative,
          displayHint: format.displayHint,
        );
      }),
    );
    if (!mounted || !_resolution.owns(session: session, pageUrl: pageUrl)) {
      return;
    }
    final started = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => QualityPickerSheet(
        formats: replayFormats,
        videoTitle: videoTitle,
        thumbnailUrl: thumbnailUrl,
        siteName: _sourceHost,
        initialTabIndex: widget.preferAudio ? 1 : 0,
        onViewProgress: () {
          if (!mounted) return;
          ref.read(tabIndexProvider.notifier).setIndex(1);
          Navigator.of(context).maybePop();
        },
      ),
    );
    if (started == true && mounted) _resolution.downloadStarted();
  }

  String get _sourceHost {
    final url = _resolution.value.pageUrl;
    return Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? widget.siteName;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final linkEntry = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.pasteScreenPrompt.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
            fontFamily: 'JetBrains Mono',
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: UiSpacing.compact),
        TextField(
          key: const ValueKey('paste-url-field'),
          controller: _urlController,
          enabled: _resolvedUrl == null,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => _resolveLink(),
          decoration: InputDecoration(
            hintText: l10n.pasteUrlHint,
            prefixIcon: Icon(widget.siteIcon),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: _resolvedUrl == null ? _pasteFromClipboard : null,
                  tooltip: l10n.pasteClipboardAction,
                  icon: const Icon(Icons.content_paste_rounded),
                ),
                IconButton(
                  onPressed: _resolvedUrl == null ? _pickLocalVideo : null,
                  tooltip: l10n.pasteLocalVideoAction,
                  icon: const Icon(Icons.video_library_outlined),
                ),
              ],
            ),
          ),
        ),
        if (_resolvedUrl == null) ...[
          const SizedBox(height: UiSpacing.related),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('paste-resolve-button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
               onPressed: _isResolving ? null : _resolveLink,
              icon: const Icon(Icons.manage_search_rounded),
               label: Text(l10n.pasteResolveAction),
             ),
           ),
          ValueListenableBuilder<PasteLinkState>(
            valueListenable: _resolution,
            builder: (context, state, child) {
              if (state.status == PasteLinkStatus.resolving) {
                return Padding(
                  padding: const EdgeInsets.only(top: UiSpacing.related),
                  child: Row(
                    children: [
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: UiSpacing.compact),
                      Expanded(child: Text(l10n.pasteResolving)),
                      TextButton(
                        onPressed: _cancelResolution,
                        child: Text(l10n.pasteCancelAction),
                      ),
                    ],
                  ),
                );
              }
              if (state.status == PasteLinkStatus.error) {
                return Padding(
                  padding: const EdgeInsets.only(top: UiSpacing.related),
                  child: _StatusCard(
                    icon: Icons.error_outline_rounded,
                    iconColor: colors.error,
                    title: state.errorMessage ?? l10n.pasteOpenError,
                    subtitle: state.pageUrl,
                    actions: [
                      TextButton(
                        onPressed: _changeLink,
                        child: Text(l10n.pasteChangeLinkAction),
                      ),
                      FilledButton(
                        onPressed: _retry,
                        child: Text(l10n.pasteRetryAction),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.pasteScreenTitle),
        actions: const [NoAdsButton(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            UiSpacing.content,
            UiSpacing.related,
            UiSpacing.content,
            UiSpacing.content,
          ),
          child: _resolvedUrl == null
              ? SingleChildScrollView(child: linkEntry)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    linkEntry,
                    const SizedBox(height: UiSpacing.related),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                UiRadius.overlay,
                              ),
                              child: Stack(
                                children: [
                                  InAppWebView(
                                     key: ValueKey(_previewInitialUrl),
                                    initialUrlRequest: URLRequest(
                                      url: WebUri(_resolvedUrl!),
                                    ),
                                    initialSettings: InAppWebViewSettings(
                                      allowsInlineMediaPlayback: true,
                                      mediaPlaybackRequiresUserGesture: true,
                                      useShouldInterceptRequest: true,
                                      supportMultipleWindows: false,
                                      javaScriptCanOpenWindowsAutomatically:
                                          false,
                                    ),
                                     onWebViewCreated: (controller) {
                                      _webViewController = controller;
                                      controller.addJavaScriptHandler(
                                        handlerName: 'pasteLinkMedia',
                                        callback: (arguments) {
                                           if (arguments.length >= 2 &&
                                               arguments.first is String &&
                                               arguments[1] is String) {
                                             final width =
                                                 arguments.length > 2 &&
                                                     arguments[2] is num
                                                 ? (arguments[2] as num).toInt()
                                                 : null;
                                             final height =
                                                 arguments.length > 3 &&
                                                     arguments[3] is num
                                                 ? (arguments[3] as num).toInt()
                                                 : null;
                                             _inspectMediaCandidate(
                                               arguments[1] as String,
                                               session: _resolutionSession,
                                               pageUrl: arguments.first as String,
                                               resourceType: 'media',
                                               videoWidth: width,
                                               videoHeight: height,
                                            );
                                          }
                                          return null;
                                        },
                                      );
                                    },
                                    shouldInterceptRequest:
                                        (controller, request) async {
                                          final contentType = _headerValue(
                                                request.headers,
                                                'content-type',
                                              ) ??
                                              '';
                                           _inspectMediaCandidate(
                                             request.url.toString(),
                                             session: _resolutionSession,
                                             pageUrl: _resolution.value.pageUrl,
                                            contentType: contentType,
                                            requestHeaders: request.headers,
                                          );
                                          return null;
                                        },
                                      onLoadStop: (controller, url) async {
                                        _progress.value = 1;
                                        final pageUrl = url?.toString() ??
                                            _resolution.value.pageUrl;
                                        if (_activeNavigationUrl != null &&
                                            pageUrl != _activeNavigationUrl) {
                                          return;
                                        }
                                        final session = _resolution.owns(
                                             session: _resolutionSession,
                                             pageUrl: pageUrl,
                                           )
                                           ? _resolutionSession
                                           : _resolution.beginPage(pageUrl);
                                       _resolutionSession = session;
                                        await _capturePageMetadata(
                                         controller,
                                         session: session,
                                          pageUrl: pageUrl,
                                        );
                                        if (!mounted ||
                                            !_resolution.owns(
                                              session: session,
                                              pageUrl: pageUrl,
                                            )) {
                                          return;
                                        }
                                        await _injectMediaObserver(controller);
                                     },
                                     onLoadStart: (controller, url) {
                                       final pageUrl = url?.toString();
                                        if (pageUrl == null || pageUrl.isEmpty) {
                                          return;
                                        }
                                        _activeNavigationUrl = pageUrl;
                                        _resolutionSession =
                                            _resolution.beginPage(pageUrl);
                                     },
                                    onProgressChanged: (controller, progress) {
                                      _progress.value = progress / 100;
                                    },
                                    onReceivedError:
                                        (controller, request, error) {
                                          if (request.isForMainFrame == true) {
                                            _resolution.fail(
                                              null,
                                              session: _resolutionSession,
                                              pageUrl: request.url.toString(),
                                              message: l10n.pasteOpenError,
                                            );
                                          }
                                        },
                                    shouldOverrideUrlLoading:
                                        (controller, navigationAction) async {
                                          final target =
                                              navigationAction.request.url;
                                          if (target == null) {
                                            return NavigationActionPolicy
                                                .CANCEL;
                                          }
                                          try {
                                            await NetworkDestinationPolicy.validate(
                                              Uri.parse(target.toString()),
                                            );
                                          } on NetworkDestinationException {
                                            return NavigationActionPolicy
                                                .CANCEL;
                                          }
                                          if (LegalComplianceService.instance
                                              .shouldBlockNavigation(
                                                target.toString(),
                                              )) {
                                            return NavigationActionPolicy
                                                .CANCEL;
                                          }
                                          return NavigationActionPolicy.ALLOW;
                                        },
                                  ),
                                  ValueListenableBuilder<double>(
                                    valueListenable: _progress,
                                    builder: (context, progress, child) =>
                                        progress < 1
                                        ? LinearProgressIndicator(
                                            value: progress,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: UiSpacing.related),
                          _buildResolutionCard(l10n, colors),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildResolutionCard(AppLocalizations l10n, ColorScheme colors) {
    return ValueListenableBuilder<PasteLinkState>(
      valueListenable: _resolution,
      builder: (context, state, child) {
        if (state.status == PasteLinkStatus.error) {
          return _StatusCard(
            icon: Icons.error_outline_rounded,
            iconColor: colors.error,
            title: state.errorMessage ?? l10n.pasteOpenError,
            subtitle: _sourceHost,
            actions: [
              TextButton(
                onPressed: _changeLink,
                child: Text(l10n.pasteChangeLinkAction),
              ),
              FilledButton(
                onPressed: _retry,
                child: Text(l10n.pasteRetryAction),
              ),
            ],
          );
        }

        if (state.status == PasteLinkStatus.mediaReady) {
          return _StatusCard(
            thumbnailUrl: state.thumbnailUrl,
            icon: Icons.video_file_rounded,
            iconColor: colors.primary,
            title: state.title ?? l10n.pastePreviewReady,
            subtitle: l10n.pasteMediaDetected(
              state.mediaUrls.length,
              _sourceHost,
            ),
            actions: [
              TextButton(
                onPressed: _changeLink,
                child: Text(l10n.pasteChangeLinkAction),
              ),
              FilledButton.icon(
                onPressed: () => _showQualityPicker(
                  _resolution.formats,
                  state.title,
                  thumbnailUrl: state.thumbnailUrl,
                ),
                icon: const Icon(Icons.download_rounded),
                label: Text(l10n.pasteDownloadAction),
              ),
            ],
          );
        }

        if (state.status == PasteLinkStatus.noMedia) {
          return _StatusCard(
            thumbnailUrl: state.thumbnailUrl,
            icon: Icons.videocam_off_outlined,
            iconColor: colors.error,
            title: l10n.pasteNoMediaTitle,
            subtitle: l10n.pasteNoMediaDescription,
            actions: [
              TextButton(
                onPressed: _changeLink,
                child: Text(l10n.pasteChangeLinkAction),
              ),
              FilledButton(
                onPressed: _retry,
                child: Text(l10n.pasteRetryAction),
              ),
            ],
          );
        }

        if (state.status == PasteLinkStatus.downloadStarted) {
          return _StatusCard(
            thumbnailUrl: state.thumbnailUrl,
            icon: Icons.downloading_rounded,
            iconColor: colors.primary,
            title: l10n.pasteDownloadStarted,
            subtitle: l10n.pasteDownloadStartedDescription,
            actions: [
              FilledButton(
                onPressed: _changeLink,
                child: Text(l10n.pasteChangeLinkAction),
              ),
            ],
          );
        }

        final isResolving = state.status == PasteLinkStatus.resolving;
        return _StatusCard(
          icon: isResolving
              ? Icons.manage_search_rounded
              : Icons.play_circle_outline_rounded,
          iconColor: colors.primary,
          title: isResolving ? l10n.pasteResolving : l10n.pastePreviewReady,
          subtitle: isResolving ? _sourceHost : l10n.pastePlayToDetect,
          actions: isResolving
              ? [
                  TextButton(
                    onPressed: _cancelResolution,
                    child: Text(l10n.pasteCancelAction),
                  ),
                ]
              : [
                  TextButton(
                    onPressed: _changeLink,
                    child: Text(l10n.pasteChangeLinkAction),
                  ),
                  TextButton(
                    onPressed: _retry,
                    child: Text(l10n.pasteRetryAction),
                  ),
                  TextButton(
                    onPressed: _resolution.markNoMedia,
                    child: Text(l10n.pasteNoMediaAction),
                  ),
                ],
        );
      },
    );
  }

  String? _headerValue(Map<String, String>? headers, String name) {
    if (headers == null || headers.isEmpty) return null;
    final lower = name.toLowerCase();
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return null;
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.actions,
    this.thumbnailUrl,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final String? thumbnailUrl;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiRadius.overlay),
        side: BorderSide(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(UiSpacing.related),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 56,
                child: thumbnailUrl?.isNotEmpty == true
                    ? Image.network(
                        thumbnailUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(icon, color: iconColor),
                      )
                    : Icon(icon, color: iconColor, size: 30),
              ),
            ),
            const SizedBox(width: UiSpacing.related),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: UiSpacing.compact,
                      runSpacing: UiSpacing.compact,
                      children: actions,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
