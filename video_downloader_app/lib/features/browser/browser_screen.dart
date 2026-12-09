import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/browser/widgets/running_downloads_progress_bar.dart';
import 'package:video_downloader_app/features/browser/widgets/shields_panel_sheet.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/features/browser/providers/bookmarks_provider.dart';
import 'package:video_downloader_app/features/browser/providers/history_provider.dart';
import 'package:video_downloader_app/services/history_bookmarks_service.dart';
import 'package:video_downloader_app/services/suggestion_service.dart';
import 'package:video_downloader_app/services/browser_cookie_service.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/features/downloads/paste_link_controller.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/widgets/batch_download_sheet.dart';

import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/models/tab_instance.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import 'package:video_downloader_app/widgets/download_notification_permission_prompt.dart';
import 'package:video_downloader_app/services/task_id_generator.dart';
import 'package:video_downloader_app/features/browser/batch_download_coordinator.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

part 'browser_tabs.dart';

bool _isAdBlockDisabledForHost(String host, List<String> disabledDomains) =>
    isHostInShieldDomains(host, disabledDomains);

bool _isSameSiteHost(String firstHost, String secondHost) {
  var a = firstHost.toLowerCase().trim();
  var b = secondHost.toLowerCase().trim();
  if (a.isEmpty || b.isEmpty) return false;
  if (a.startsWith('www.')) a = a.substring(4);
  if (b.startsWith('www.')) b = b.substring(4);
  return a == b || a.endsWith('.$b') || b.endsWith('.$a');
}

bool _isSearchEngineHost(String host) {
  var normalized = host.toLowerCase().trim();
  if (normalized.startsWith('www.')) normalized = normalized.substring(4);
  return normalized == 'bing.com' ||
      normalized == 'duckduckgo.com' ||
      normalized == 'search.yahoo.com' ||
      normalized == 'google.com' ||
      normalized.startsWith('google.');
}

enum CreateWindowOutcome { block, blockAd, openInNewTab }

@visibleForTesting
CreateWindowOutcome evaluateCreateWindowPolicy({
  required String targetUrl,
  required String pageHost,
  required bool isLegalBlocked,
  required bool isAdBlocked,
  required bool isPopupBlockActive,
  required bool hasGesture,
  required bool isDialog,
  NavigationType? navigationType,
}) {
  if (isLegalBlocked) return CreateWindowOutcome.block;
  if (isAdBlocked) return CreateWindowOutcome.blockAd;

  final uri = Uri.tryParse(targetUrl);
  final targetHost = uri?.host.toLowerCase() ?? '';
  final isValidTarget =
      uri != null &&
      targetHost.isNotEmpty &&
      NetworkDestinationPolicy.isSyntacticallyAllowed(uri);

  if (!isPopupBlockActive) {
    return isValidTarget
        ? CreateWindowOutcome.openInNewTab
        : CreateWindowOutcome.block;
  }

  if (isDialog || !hasGesture || !isValidTarget) {
    return CreateWindowOutcome.block;
  }

  final isUserLink = navigationType == NavigationType.LINK_ACTIVATED;
  if (isUserLink &&
      (_isSameSiteHost(targetHost, pageHost) ||
          _isSearchEngineHost(pageHost))) {
    return CreateWindowOutcome.openInNewTab;
  }

  return CreateWindowOutcome.block;
}

// BrowserView - Widget trình duyệt thực tế với InAppWebView
class SuspendedTabView extends StatelessWidget {
  const SuspendedTabView({required this.onReload, super.key});

  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.pause_circle_outline_rounded,
                  size: 64,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(height: UiSpacing.standard),
                Text(
                  l10n.tabSuspendedTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: UiSpacing.compact),
                Text(
                  l10n.tabSuspendedDesc,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: UiSpacing.section),
                Semantics(
                  button: true,
                  label: l10n.tabReloadAction,
                  excludeSemantics: true,
                  child: FilledButton.icon(
                    onPressed: onReload,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(l10n.tabReloadAction),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BrowserErrorOverlay extends StatelessWidget {
  const BrowserErrorOverlay({
    required this.errorMessage,
    required this.onReload,
    super.key,
  });

  final String errorMessage;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 64,
                  color: colors.error,
                ),
                const SizedBox(height: UiSpacing.standard),
                Text(
                  l10n.feedbackIssueBrowsing,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (errorMessage.isNotEmpty) ...[
                  const SizedBox(height: UiSpacing.compact),
                  Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: UiSpacing.section),
                Semantics(
                  button: true,
                  label: l10n.tabReloadAction,
                  excludeSemantics: true,
                  child: FilledButton.icon(
                    onPressed: onReload,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(l10n.tabReloadAction),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
  late final bool _adBlockReadyAtCreation;
  String? _mainFrameError;

  @override
  void dispose() {
    _isLoading.dispose();
    _progress.dispose();
    final activeTabId = ref.read(activeTabIdProvider);
    if (widget.tabId == activeTabId) {
      ref.read(webViewControllerProvider.notifier).setController(null);
    }
    ref.read(tabsProvider.notifier).clearController(widget.tabId);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant BrowserView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialUrl != widget.initialUrl &&
        widget.initialUrl != 'about:blank' &&
        widget.initialUrl.isNotEmpty) {
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(widget.tabId);
      if (controller != null) {
        controller.loadUrl(
          urlRequest: URLRequest(url: WebUri(widget.initialUrl)),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _adBlockReadyAtCreation = ref.read(adBlockManagerProvider).isInitialized;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final adBlockManager = ref.read(adBlockManagerProvider);
      if (!_adBlockReadyAtCreation) {
        try {
          await adBlockManager.initialize();
          if (!mounted) return;
          final controller = ref
              .read(tabsProvider.notifier)
              .getController(widget.tabId);
          if (controller != null) {
            await _updateControllerAdBlockSettings(
              controller,
              ref.read(adBlockerEnabledProvider),
              ref.read(adBlockDisabledDomainsProvider),
            );
          }
        } catch (error) {
          debugPrint('AdBlock initialization failed for BrowserView: $error');
        }
      }
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        FeatureGuideDialog.showFirstTime(
          context,
          FeatureGuidesData.browseDownloadGuide(l10n),
        );
      }
    });
  }

  Future<void> _rollbackNavigation(InAppWebViewController controller) async {
    final currentUrl = await controller.getUrl();
    final fallbackUrl = currentUrl?.toString();
    final tabs = ref.read(tabsProvider);
    final tab = tabs.firstWhere(
      (t) => t.id == widget.tabId,
      orElse: () => TabInstance(id: widget.tabId, url: 'about:blank'),
    );
    final restoredUrl = (fallbackUrl != null &&
            fallbackUrl.isNotEmpty &&
            fallbackUrl != 'about:blank')
        ? fallbackUrl
        : (tab.url.isNotEmpty && !_legalService.shouldBlockNavigation(tab.url)
            ? tab.url
            : 'about:blank');

    ref.read(tabsProvider.notifier).setLoading(widget.tabId, false);
    _isLoading.value = false;
    _progress.value = 0;
    ref.read(tabsProvider.notifier).updateUrl(widget.tabId, restoredUrl);
  }

  String _currentPageHost() {
    final tabs = ref.read(tabsProvider);
    final tabIndex = tabs.indexWhere((t) => t.id == widget.tabId);
    if (tabIndex == -1) return '';
    return Uri.tryParse(tabs[tabIndex].url)?.host.toLowerCase() ?? '';
  }

  bool _isAdBlockActiveForHost(String pageHost) {
    final isAdBlockGloballyEnabled = ref.read(adBlockerEnabledProvider);
    if (!isAdBlockGloballyEnabled || pageHost.isEmpty) return false;
    final adBlockDisabledDomains = ref.read(adBlockDisabledDomainsProvider);
    return !_isAdBlockDisabledForHost(pageHost, adBlockDisabledDomains);
  }

  bool _isPopupBlockActiveForHost(String pageHost) {
    if (pageHost.isEmpty) return true;
    final popupBlockDisabledDomains = ref.read(
      popupBlockDisabledDomainsProvider,
    );
    return !_isAdBlockDisabledForHost(pageHost, popupBlockDisabledDomains);
  }

  String _popupGuardScript(bool enabled) =>
      '''
      (function() {
        window.__vidkitPopupBlockEnabled = ${enabled ? 'true' : 'false'};
        if (window.__vidkitPopupGuardInstalled) return;
        window.__vidkitPopupGuardInstalled = true;
        var origOpen = window.open;
        window.open = function(url, target, features) {
          if (window.__vidkitPopupBlockEnabled) {
            try {
              if (window.flutter_inappwebview &&
                  typeof window.flutter_inappwebview.callHandler === 'function') {
                window.flutter_inappwebview.callHandler(
                  'onPopupBlocked',
                  url ? String(url) : ''
                );
              }
            } catch (_) {}
            return null;
          }
          return typeof origOpen === 'function'
            ? origOpen.apply(window, arguments)
            : null;
        };
      })();
      ''';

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

    final isPopupBlockActiveForPage = _isPopupBlockActiveForHost(host);

    final adBlockManager = ref.read(adBlockManagerProvider);
    final blockers = isAdBlockActiveForPage
        ? adBlockManager.getContentBlockers()
        : <ContentBlocker>[];

    await controller.setSettings(
      settings: InAppWebViewSettings(
        contentBlockers: blockers,
        supportMultipleWindows: true,
        javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
      ),
    );
    await controller.evaluateJavascript(
      source: _popupGuardScript(isPopupBlockActiveForPage),
    );
    if (isAdBlockActiveForPage) {
      await controller.evaluateJavascript(
        source: AdBlockManager.buildPrivacyProtectionScript(
          fingerprintProtection: ref.read(fingerprintProtectionProvider),
          aggressive: ref.read(shieldLevelProvider) == ShieldLevel.aggressive,
        ),
      );
    }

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

    ref.listen<List<String>>(popupBlockDisabledDomainsProvider, (
      previous,
      next,
    ) {
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(
          controller,
          ref.read(adBlockerEnabledProvider),
          ref.read(adBlockDisabledDomainsProvider),
        );
      }
    });

    ref.listen<ShieldLevel>(shieldLevelProvider, (previous, next) {
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(
          controller,
          ref.read(adBlockerEnabledProvider),
          ref.read(adBlockDisabledDomainsProvider),
        );
      }
    });

    ref.listen<bool>(fingerprintProtectionProvider, (previous, next) {
      final controller = ref
          .read(tabsProvider.notifier)
          .getController(widget.tabId);
      if (controller != null) {
        _updateControllerAdBlockSettings(
          controller,
          ref.read(adBlockerEnabledProvider),
          ref.read(adBlockDisabledDomainsProvider),
        );
      }
    });

    final tabs = ref.watch(tabsProvider);
    final tab = tabs.firstWhere(
      (t) => t.id == widget.tabId,
      orElse: () => TabInstance(id: widget.tabId, url: widget.initialUrl),
    );

    if (tab.isSuspended) {
      return SuspendedTabView(
        onReload: () {
          ref.read(tabsProvider.notifier).restoreTab(widget.tabId);
        },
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
        host.isEmpty || !_isAdBlockDisabledForHost(host, popupBlockDisabledDomains);
    final blockers = isAdBlockActiveForPage
        ? adBlockManager.getContentBlockers()
        : <ContentBlocker>[];

    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(
            url: WebUri(
              widget.initialUrl == 'about:blank' ||
                      NetworkDestinationPolicy.isSyntacticallyAllowed(
                        Uri.tryParse(widget.initialUrl) ?? Uri(),
                      )
                  ? widget.initialUrl
                  : 'https://www.google.com',
            ),
          ),
          initialSettings: InAppWebViewSettings(
            contentBlockers: blockers,
            mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
            allowsInlineMediaPlayback: true,
            mediaPlaybackRequiresUserGesture: false,
            supportMultipleWindows: true,
            javaScriptCanOpenWindowsAutomatically: !isPopupBlockActiveForPage,
            transparentBackground: false,
            cacheEnabled: true,
            hardwareAcceleration: true,
          ),
          onWebViewCreated: (controller) {
            ref
                .read(tabsProvider.notifier)
                .updateController(widget.tabId, controller);

            controller.addJavaScriptHandler(
              handlerName: 'onPopupBlocked',
              callback: (args) {
                ref
                    .read(tabsProvider.notifier)
                    .incrementBlockedCount(widget.tabId);
                ref.read(totalBlockedCountProvider.notifier).increment();
                return null;
              },
            );

            // Register JS handler for video detection
            controller.addJavaScriptHandler(
              handlerName: 'onVideoDetected',
              callback: (args) async {
                if (args.isNotEmpty && args[0] is String) {
                  final videoUrl = args[0] as String;
                  final resourceType = args.length > 1 && args[1] is String
                      ? args[1] as String
                      : '';
                  final videoWidth = args.length > 2 && args[2] is num
                      ? (args[2] as num).toInt()
                      : null;
                  final videoHeight = args.length > 3 && args[3] is num
                      ? (args[3] as num).toInt()
                      : null;
                  if (videoUrl.isNotEmpty &&
                      !videoUrl.startsWith('blob:') &&
                      !videoUrl.startsWith('data:')) {
                    final uri = Uri.tryParse(videoUrl);
                    if (uri != null) {
                      try {
                        await NetworkDestinationPolicy.validate(uri);
                        final tabs = ref.read(tabsProvider);
                        final tabIndex = tabs.indexWhere(
                          (tab) => tab.id == widget.tabId,
                        );
                        _notifyVideoDetected(
                          videoUrl,
                          resourceType: resourceType,
                          pageUrl: tabIndex == -1 ? '' : tabs[tabIndex].url,
                          videoWidth: videoWidth,
                          videoHeight: videoHeight,
                        );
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
            // CHECK: Block YouTube and restricted domains before mutating tab state or wiping media
            if (url != null &&
                _legalService.shouldBlockNavigation(url.toString())) {
              await controller.stopLoading();
              await _rollbackNavigation(controller);
              if (context.mounted) {
                _legalService.showYouTubeBlockedDialog(context);
              }
              return;
            }

            if (mounted && _mainFrameError != null) {
              setState(() {
                _mainFrameError = null;
              });
            }
            _isLoading.value = true;
            _progress.value = 0;
            ref
                .read(detectedMediaProvider.notifier)
                .beginNavigation(widget.tabId);
            ref
                .read(detectedMediaReplayProvider.notifier)
                .beginNavigation(widget.tabId);
            ref
                .read(tabsProvider.notifier)
                .updateUrl(widget.tabId, url?.toString() ?? '');
            ref.read(tabsProvider.notifier).setLoading(widget.tabId, true);
            ref.read(tabsProvider.notifier).resetBlockedCount(widget.tabId);
          },
          onLoadStop: (controller, url) async {
            if (mounted && _mainFrameError != null) {
              setState(() {
                _mainFrameError = null;
              });
            }
            _isLoading.value = false;
            _progress.value = 1;
            ref.read(tabsProvider.notifier).setLoading(widget.tabId, false);

            // Inject CSS ẩn quảng cáo & popup guard sau khi load xong
            final liveHost = url?.host.toLowerCase() ?? _currentPageHost();
            final liveAdBlockActive = _isAdBlockActiveForHost(liveHost);
            final livePopupBlockActive = _isPopupBlockActiveForHost(liveHost);
            if (liveAdBlockActive) {
              final adBlockManager = ref.read(adBlockManagerProvider);
              if (adBlockManager.isInitialized) {
                final css = adBlockManager.getAdBlockingCSSForHost(liveHost);
                if (css.isNotEmpty) {
                  await controller.injectCSSCode(source: css);
                }
              }
              await controller.evaluateJavascript(
                source: AdBlockManager.buildPrivacyProtectionScript(
                  fingerprintProtection: ref.read(fingerprintProtectionProvider),
                  aggressive:
                      ref.read(shieldLevelProvider) == ShieldLevel.aggressive,
                ),
              );
            }
            await controller.evaluateJavascript(
              source: _popupGuardScript(livePopupBlockActive),
            );

            // Inject JS script to monitor video play events and detect elements dynamically
            await controller.evaluateJavascript(
              source: '''
              (function() {
                function reportVideo(v, url) {
                  if (url && !url.startsWith('blob:') && !url.startsWith('data:')) {
                    window.flutter_inappwebview.callHandler(
                      'onVideoDetected',
                      url,
                      'media',
                      v ? (v.videoWidth || 0) : 0,
                      v ? (v.videoHeight || 0) : 0
                    );
                  }
                }
                function scanVideos() {
                  document.querySelectorAll('video').forEach(function(v) {
                    var src = v.currentSrc || v.src;
                    reportVideo(v, src);

                    if (!v.hasVideoPlayListener) {
                      v.hasVideoPlayListener = true;
                      v.addEventListener('loadedmetadata', function() {
                        reportVideo(v, v.currentSrc || v.src);
                      });
                      v.addEventListener('play', function() {
                        reportVideo(v, v.currentSrc || v.src);
                      });
                    }
                  });

                  document.querySelectorAll('video source').forEach(function(s) {
                    var parentVideo = s.closest ? s.closest('video') : s.parentElement;
                    reportVideo(parentVideo, s.src);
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
              try {
                await ref
                    .read(historyProvider.notifier)
                    .add(title ?? '', url.toString());
              } catch (_) {
                // A history-storage failure must not turn a successfully
                // loaded page into a browser load failure.
              }
            }
          },
          onProgressChanged: (controller, progress) {
            _progress.value = progress / 100;
          },
          onReceivedError: (controller, request, error) {
            final isMainFrame = request.isForMainFrame ?? true;
            if (isMainFrame) {
              _isLoading.value = false;
              ref.read(tabsProvider.notifier).setLoading(widget.tabId, false);
              if (mounted) {
                setState(() {
                  _mainFrameError = error.description.isNotEmpty
                      ? error.description
                      : 'Failed to load page';
                });
              }
            }
          },
          onCreateWindow: (controller, createWindowAction) async {
            final targetUrl = createWindowAction.request.url?.toString() ?? '';
            final pageHost = _currentPageHost();
            final targetUri = Uri.tryParse(targetUrl);
            final effectiveHost = pageHost.isNotEmpty
                ? pageHost
                : (targetUri?.host.toLowerCase() ?? '');
            final isLegalBlocked = _legalService.shouldBlockNavigation(
              targetUrl,
            );
            final isAdBlocked =
                _isAdBlockActiveForHost(effectiveHost) &&
                ref
                    .read(adBlockManagerProvider)
                    .shouldBlockNavigation(
                      targetUrl,
                      pageHost: pageHost,
                      isPopup: true,
                      level: ref.read(shieldLevelProvider),
                    );
            final isPopupBlockActive = _isPopupBlockActiveForHost(pageHost);
            final outcome = evaluateCreateWindowPolicy(
              targetUrl: targetUrl,
              pageHost: pageHost,
              isLegalBlocked: isLegalBlocked,
              isAdBlocked: isAdBlocked,
              isPopupBlockActive: isPopupBlockActive,
              hasGesture: createWindowAction.hasGesture ?? false,
              isDialog: createWindowAction.isDialog ?? false,
              navigationType: createWindowAction.navigationType,
            );

            if (outcome == CreateWindowOutcome.openInNewTab &&
                targetUri != null) {
              try {
                await NetworkDestinationPolicy.validate(targetUri);
                ref.read(tabsProvider.notifier).addTab(targetUrl);
              } on NetworkDestinationException {
                // Ignore blocked/private destinations in new-window requests.
              }
              return false;
            }

            if (isLegalBlocked && context.mounted) {
              _legalService.showYouTubeBlockedDialog(context);
              return false;
            }
            if (isAdBlocked || isPopupBlockActive) {
              ref
                  .read(tabsProvider.notifier)
                  .incrementBlockedCount(widget.tabId);
              ref.read(totalBlockedCountProvider.notifier).increment();
            }
            return false;
          },
          shouldOverrideUrlLoading: (controller, navigationAction) async {
            final isMainFrame = navigationAction.isForMainFrame;
            final url = navigationAction.request.url?.toString() ?? '';
            final uri = Uri.tryParse(url);
            if (uri == null) {
              if (isMainFrame) {
                await _rollbackNavigation(controller);
              }
              return NavigationActionPolicy.CANCEL;
            }
            try {
              await NetworkDestinationPolicy.validate(uri);
            } on NetworkDestinationException {
              if (isMainFrame) {
                await _rollbackNavigation(controller);
                if (context.mounted) {
                  final l10n = AppLocalizations.of(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n?.operationFailed ??
                            'Navigation blocked by security policy',
                      ),
                    ),
                  );
                }
              }
              return NavigationActionPolicy.CANCEL;
            }

            // CHECK: Block navigation to restricted domains
            if (_legalService.shouldBlockNavigation(url)) {
              if (isMainFrame) {
                await _rollbackNavigation(controller);
                if (context.mounted) {
                  _legalService.showYouTubeBlockedDialog(context);
                }
              }
              return NavigationActionPolicy.CANCEL;
            }

            // Chặn navigation/pop-under đến domain quảng cáo hoặc cờ bạc theo ngữ cảnh hiện tại
            final pageHost = _currentPageHost();
            final effectiveHost = pageHost.isNotEmpty
                ? pageHost
                : uri.host.toLowerCase();
            if (_isAdBlockActiveForHost(effectiveHost)) {
              final adBlockManager = ref.read(adBlockManagerProvider);
              if (adBlockManager.shouldBlockNavigation(
                url,
                pageHost: pageHost,
                isPopup: !isMainFrame,
                level: ref.read(shieldLevelProvider),
              )) {
                if (isMainFrame) {
                  await _rollbackNavigation(controller);
                }
                ref
                    .read(tabsProvider.notifier)
                    .incrementBlockedCount(widget.tabId);
                ref.read(totalBlockedCountProvider.notifier).increment();
                return NavigationActionPolicy.CANCEL;
              }
              if (isMainFrame && ref.read(trackingParamStripProvider)) {
                final cleaned = AdBlockManager.stripTrackingParamsWithCount(
                  url,
                );
                if (cleaned.strippedCount > 0 && cleaned.url != url) {
                  for (var i = 0; i < cleaned.strippedCount; i++) {
                    ref
                        .read(tabsProvider.notifier)
                        .incrementBlockedCount(widget.tabId);
                  }
                  ref
                      .read(totalBlockedCountProvider.notifier)
                      .increment(cleaned.strippedCount);
                  await controller.loadUrl(
                    urlRequest: URLRequest(url: WebUri(cleaned.url)),
                  );
                  return NavigationActionPolicy.CANCEL;
                }
              }
            }

            return NavigationActionPolicy.ALLOW;
          },
        ),
        if (_mainFrameError != null)
          BrowserErrorOverlay(
            errorMessage: _mainFrameError!,
            onReload: () {
              if (mounted) {
                setState(() {
                  _mainFrameError = null;
                });
              }
              final controller = ref
                  .read(tabsProvider.notifier)
                  .getController(widget.tabId);
              controller?.reload();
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

      // Domain blocking stays on the indexed Dart hot path on Android because
      // Android WebView content blockers cannot represent ABP exception rules
      // safely. Video chunks are skipped to keep playback smooth.
      if (isAdBlockActiveForPage) {
        final adBlockManager = ref.read(adBlockManagerProvider);
        if (adBlockManager.shouldBlockRequest(
          url,
          pageHost: pageHost,
          level: ref.read(shieldLevelProvider),
        )) {
          final host = Uri.tryParse(url)?.host ?? 'unknown';
          debugPrint('🚫 AdBlock blocked request from host: $host');
          // Increment blocked count silently
          Future.microtask(() {
            ref.read(tabsProvider.notifier).incrementBlockedCount(widget.tabId);
            ref.read(totalBlockedCountProvider.notifier).increment();
          });
          return WebResourceResponse(
            contentType: 'text/plain',
            data: Uint8List.fromList([]),
          );
        }
      }
    }

    final contentType = _headerValue(request.headers, 'content-type') ?? '';

    final tabs = ref.read(tabsProvider);
    final tabIndex = tabs.indexWhere((tab) => tab.id == widget.tabId);
    final pageUrl = tabIndex == -1 ? '' : tabs[tabIndex].url;

    _notifyVideoDetected(
      url,
      contentType: contentType,
      pageUrl: pageUrl,
      requestHeaders: request.headers,
    );

    return null; // null = không intercept, để WebView load bình thường
  }

  void _notifyVideoDetected(
    String videoUrl, {
    String contentType = '',
    String resourceType = '',
    String pageUrl = '',
    Map<String, String>? requestHeaders,
    int? videoWidth,
    int? videoHeight,
  }) {
    final added = ref
        .read(detectedMediaProvider.notifier)
        .add(
          tabId: widget.tabId,
          url: videoUrl,
          contentType: contentType,
          resourceType: resourceType,
        );
    final known = added ||
        (ref.read(detectedMediaProvider)[widget.tabId]?.contains(videoUrl) ??
            false);
    if (known) {
      final sanitized = BrowserCookieService.sanitizeReplayHeaders(
        requestHeaders,
      );
      ref
          .read(detectedMediaReplayProvider.notifier)
          .record(
            tabId: widget.tabId,
            url: videoUrl,
            pageUrl: pageUrl,
            requestHeaders: sanitized,
            videoWidth: videoWidth,
            videoHeight: videoHeight,
          );
    }
    if (added) {
      final host = Uri.tryParse(videoUrl)?.host ?? 'unknown';
      debugPrint('🎬 Video auto-detected from host: $host');
    }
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

// BrowserScreen - Màn hình trình duyệt chính với multi-tab support
