part of 'app.dart';

class _VaultRouteGuard extends ConsumerStatefulWidget {
  const _VaultRouteGuard();

  @override
  ConsumerState<_VaultRouteGuard> createState() => _VaultRouteGuardState();
}

class _VaultRouteGuardState extends ConsumerState<_VaultRouteGuard> {
  late final Future<bool> _authorization = VaultAccessController.instance
      .requireUnlocked(operation: VaultOperation.list);
  bool _handledDenial = false;

  void _returnToFiles() {
    if (_handledDenial) return;
    _handledDenial = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const MainShell(initialTabIndex: 2),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _authorization,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.data == true) {
            return VaultScreen(
              mutationCoordinator: ref.read(fileMutationCoordinatorProvider),
            );
          }
          _returnToFiles();
        }
        return const Scaffold(
          backgroundColor: Color(0xFF090D14),
          body: Center(
            child: Icon(Icons.lock, color: Color(0xFFFF3B30), size: 48),
          ),
        );
      },
    );
  }
}

class _VaultConcealment extends StatefulWidget {
  const _VaultConcealment({required this.child});

  final Widget child;

  @override
  State<_VaultConcealment> createState() => _VaultConcealmentState();
}

class _VaultConcealmentState extends State<_VaultConcealment> {
  final _access = VaultAccessController.instance;

  @override
  void initState() {
    super.initState();
    _access.addListener(_onAccessChanged);
  }

  @override
  void dispose() {
    _access.removeListener(_onAccessChanged);
    super.dispose();
  }

  void _onAccessChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final conceal = _access.isConcealed && _access.hasSensitiveSurface;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (conceal) const ColoredBox(color: Color(0xFF090D14)),
      ],
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, this.initialTabIndex});

  final int? initialTabIndex;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  StreamSubscription<dynamic>? _intentDataStreamSubscription;
  final _navKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];
  final List<DownloadTask> _completedTasksQueue = [];
  final Map<String, DownloadStatus> _observedDownloadStatuses = {};
  ProviderSubscription<List<DownloadTask>>? _downloadsSubscription;
  Listenable? _downloadStatusesListenable;
  List<DownloadTask> _observedDownloads = const [];
  Timer? _queueClearTimer;
  String? _lastPromptedClipboardUrl;

  Future<void> _routeIncomingMedia(String path) async {
    final destination = await resolveIncomingShareTarget(path);
    if (!mounted || destination == null) return;
    switch (destination.type) {
      case IncomingShareDestinationType.player:
        await Navigator.pushNamed(
          context,
          '/player',
          arguments: {
            'filePath': destination.target,
            'title': destination.title,
          },
        );
      case IncomingShareDestinationType.pasteDownload:
        await Navigator.pushNamed(
          context,
          '/paste-download',
          arguments: destination.target,
        );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialTabIndex = widget.initialTabIndex;
    if (initialTabIndex != null) {
      Future.microtask(() {
        if (mounted) {
          ref.read(tabIndexProvider.notifier).setIndex(initialTabIndex);
        }
      });
    }
    _downloadsSubscription = ref.listenManual<List<DownloadTask>>(
      downloadsListProvider,
      (_, downloads) => _syncCompletionObserver(downloads),
      fireImmediately: true,
    );

    if (!kIsWeb) {
      _intentDataStreamSubscription = ReceiveSharingIntent.instance
          .getMediaStream()
          .listen(
            (value) {
              if (value.isNotEmpty && mounted) {
                final sharedUrl = value.first.path;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _routeIncomingMedia(sharedUrl);
                });
              }
            },
            onError: (Object err) {
              debugPrint('getIntentDataStream error: $err');
            },
          );

      ReceiveSharingIntent.instance.getInitialMedia().then((value) {
        if (value.isNotEmpty && mounted) {
          final sharedUrl = value.first.path;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _routeIncomingMedia(sharedUrl);
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _downloadStatusesListenable?.removeListener(_onDownloadStatusChanged);
    _downloadsSubscription?.close();
    _queueClearTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _intentDataStreamSubscription?.cancel();
    super.dispose();
  }

  void _syncCompletionObserver(List<DownloadTask> downloads) {
    _downloadStatusesListenable?.removeListener(_onDownloadStatusChanged);

    _observedDownloads = List<DownloadTask>.of(downloads);
    final activeIds = downloads.map((task) => task.id).toSet();
    _observedDownloadStatuses.removeWhere((id, _) => !activeIds.contains(id));
    for (final task in downloads) {
      _observedDownloadStatuses.putIfAbsent(task.id, () => task.status.value);
    }

    if (downloads.isEmpty) {
      _downloadStatusesListenable = null;
      return;
    }

    _downloadStatusesListenable = Listenable.merge(
      downloads.map((task) => task.status).toList(),
    )..addListener(_onDownloadStatusChanged);
  }

  void _onDownloadStatusChanged() {
    var newlyCompleted = false;
    for (final task in _observedDownloads) {
      final previousStatus = _observedDownloadStatuses[task.id];
      final nextStatus = task.status.value;
      _observedDownloadStatuses[task.id] = nextStatus;

      if (nextStatus == DownloadStatus.completed &&
          previousStatus != DownloadStatus.completed) {
        newlyCompleted = true;
        if (_completedTasksQueue.firstWhereOrNull(
              (completedTask) => completedTask.id == task.id,
            ) ==
            null) {
          _completedTasksQueue.add(task);
        }
      }
    }

    if (newlyCompleted && _completedTasksQueue.isNotEmpty && mounted) {
      _showCompletionNotification(_completedTasksQueue.last);
    }
  }

  // FIXED: This method is called when app lifecycle changes (e.g., resume)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final vaultAccess = VaultAccessController.instance;
    final isExpectedBiometricPrompt =
        state == AppLifecycleState.inactive &&
        vaultAccess.isBiometricPromptActive;
    vaultAccess.handleLifecycleState(state);
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (!isExpectedBiometricPrompt) _dismissSensitiveVaultRoutes();
    } else if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  void _dismissSensitiveVaultRoutes() {
    final access = VaultAccessController.instance;
    if (!access.hasSensitiveSurface) return;
    try {
      final player = ref.read(playerProvider);
      final medias = player.state.playlist.medias;
      final index = player.state.playlist.index;
      if (index >= 0 && index < medias.length) {
        final uri = medias[index].uri;
        if (uri.contains('vault_plain_') || uri.contains('.vault_')) {
          player.stop();
        }
      }
    } catch (_) {}
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.settings.name == '/vault' || route.isFirst);
  }

  // FIXED: New helper method to check and show clipboard prompt
  Future<void> _checkClipboard() async {
    final enabled = ref.read(clipboardSniffingProvider);
    if (!enabled) return;

    final l10n = AppLocalizations.of(context)!;

    final rawClipboardText = await ClipboardService.getClipboardText();
    final clipboardText = rawClipboardText?.trim();
    if (clipboardText == null || clipboardText.isEmpty) {
      _lastPromptedClipboardUrl = null;
      return;
    }
    if (clipboardText == _lastPromptedClipboardUrl) return;

    if (ClipboardService.hasVideoUrl(clipboardText) &&
        !LegalComplianceService.instance.shouldBlockNavigation(clipboardText) &&
        mounted) {
      _lastPromptedClipboardUrl = clipboardText;
      final domain =
          Uri.tryParse(clipboardText)?.host ?? l10n.clipboardUnknownLink;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: VidKitTransientNotice(
            message: l10n.clipboardLinkDetected(domain),
            icon: Icons.link_rounded,
            iconColor: Theme.of(context).colorScheme.primary,
          ),
          action: SnackBarAction(
            label: l10n.pastePreviewAction,
            onPressed: () {
              Navigator.pushNamed(
                context,
                '/paste-download',
                arguments: clipboardText,
              );
            },
          ),
        ),
      );
    }
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isSelected,
    required int badgeCount,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeColor = colorScheme.primary;
    final inactiveColor = colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ExcludeSemantics(
        child: InkResponse(
          onTap: () => ref.read(tabIndexProvider.notifier).setIndex(index),
          radius: 40,
          child: SizedBox(
            width: 80,
            height: 60,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      duration: const Duration(milliseconds: 150),
                      scale: isSelected ? 1 : 0.94,
                      child: Icon(
                        icon,
                        color: isSelected ? activeColor : inactiveColor,
                        size: 24,
                      ),
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -6,
                        right: -10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                          decoration: BoxDecoration(
                            color: colorScheme.error,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Center(
                            child: Text(
                              '$badgeCount',
                              style: TextStyle(
                                color: colorScheme.onError,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? activeColor : inactiveColor,
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tabIndex = ref.watch(tabIndexProvider);
    final activeTabId = ref.watch(activeTabIdProvider);
    final detectedMap = ref.watch(detectedMediaProvider);
    final detectedCount = activeTabId != null
        ? (detectedMap[activeTabId]?.length ?? 0)
        : detectedMap.values.fold<int>(0, (sum, items) => sum + items.length);

    final downloads = ref.watch(downloadsListProvider);
    final activeDownloads = downloads
        .where(
          (d) =>
              d.status.value == DownloadStatus.running ||
              d.status.value == DownloadStatus.starting ||
              d.status.value == DownloadStatus.queued,
        )
        .length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // 0. Check if root navigator can pop (like settings/history screens)
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }

        // 1. Check if nested navigator can pop
        final currentNavKey = _navKeys[tabIndex];
        if (currentNavKey.currentState?.canPop() == true) {
          currentNavKey.currentState?.pop();
          return;
        }

        // 2. Check if webview can go back
        if (tabIndex == 0) {
          final activeTabId = ref.read(activeTabIdProvider);
          if (activeTabId != null) {
            final controller = ref
                .read(tabsProvider.notifier)
                .getController(activeTabId);
            if (controller != null && await controller.canGoBack()) {
              controller.goBack();
              return;
            }
          }
        }

        // 3. Switch back to browser tab if in downloads/files tab
        if (tabIndex != 0) {
          ref.read(tabIndexProvider.notifier).setIndex(0);
          return;
        }

        // 4. Clean exit
        SystemNavigator.pop();
      },
      child: Scaffold(
        body: Column(children: [
          const FileMutationRecoveryBanner(),
          Expanded(child: IndexedStack(
          index: tabIndex,
          children: [
            Navigator(
              key: _navKeys[0],
              onGenerateRoute: (route) {
                if (route.name == '/' || route.name == null) {
                  return MaterialPageRoute(
                    settings: route,
                    builder: (context) => const BrowserScreen(),
                  );
                }
                return onGenerateAppRoute(route);
              },
            ),
            Navigator(
              key: _navKeys[1],
              onGenerateRoute: (route) {
                if (route.name == '/' || route.name == null) {
                  return MaterialPageRoute(
                    settings: route,
                    builder: (context) => const DownloadsScreen(),
                  );
                }
                return onGenerateAppRoute(route);
              },
            ),
            Navigator(
              key: _navKeys[2],
              onGenerateRoute: (route) {
                if (route.name == '/' || route.name == null) {
                  return MaterialPageRoute(
                    settings: route,
                    builder: (context) => const FilesScreen(),
                  );
                }
                return onGenerateAppRoute(route);
              },
            ),
          ],
        ),
        )]),
        bottomNavigationBar: Container(
          key: const ValueKey('main-bottom-navigation'),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.72),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 76,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    index: 0,
                    icon: Icons.explore_outlined,
                    label: AppLocalizations.of(context)!.navBrowser,
                    isSelected: tabIndex == 0,
                    badgeCount: detectedCount,
                  ),
                  _buildNavItem(
                    index: 1,
                    icon: Icons.download_rounded,
                    label: AppLocalizations.of(context)!.navDownloads,
                    isSelected: tabIndex == 1,
                    badgeCount: activeDownloads,
                  ),
                  _buildNavItem(
                    index: 2,
                    icon: Icons.video_library_outlined,
                    label: AppLocalizations.of(context)!.navFiles,
                    isSelected: tabIndex == 2,
                    badgeCount: 0,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCompletionNotification(DownloadTask task) {
    final l10n = AppLocalizations.of(context)!;
    _queueClearTimer?.cancel();
    _queueClearTimer = Timer(
      const Duration(seconds: 11),
      _completedTasksQueue.clear,
    );

    final additionalCount = _completedTasksQueue.length - 1;
    final displayText = additionalCount > 0
        ? l10n.downloadCompletedMultiple(task.title, additionalCount)
        : l10n.downloadCompletedSingle(task.title);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final controller = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        margin: const EdgeInsets.all(UiSpacing.related),
        padding: const EdgeInsets.all(UiSpacing.standard),
        duration: const Duration(seconds: 10),
        content: VidKitTransientNotice(
          message: displayText,
          icon: Icons.check_circle,
          iconColor: VidKitColors.success,
          actions: Wrap(
            alignment: WrapAlignment.end,
            spacing: UiSpacing.compact,
            runSpacing: UiSpacing.compact,
            children: [
              if (task.mediaType != DownloadMediaType.image)
                _buildNotificationButton(
                  icon: Icons.play_arrow,
                  label: l10n.actionPlay,
                  onTap: () async {
                    final file = await downloadFileStore.existingFileFor(
                      recordedPath: task.filePath,
                      title: task.title,
                      sourceUrl: task.url,
                      mediaType: task.mediaType,
                    );
                    if (!mounted) return;
                    if (file == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.downloadsPlaybackFileMissing),
                        ),
                      );
                      return;
                    }
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    _completedTasksQueue.clear();
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (context) => PlayerScreen(
                          filePath: file.path,
                          title: task.title,
                        ),
                      ),
                    );
                  },
                ),
              _buildNotificationButton(
                icon: Icons.share,
                label: l10n.actionShare,
                onTap: () async {
                  final file = await downloadFileStore.existingFileFor(
                    recordedPath: task.filePath,
                    title: task.title,
                    sourceUrl: task.url,
                    mediaType: task.mediaType,
                  );
                  if (!mounted) return;
                  if (file == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.downloadsShareFileMissing)),
                    );
                    return;
                  }
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  _completedTasksQueue.clear();
                  await SocialFeaturesService.instance.showShareSheet(
                    context,
                    filePath: file.path,
                    title: task.title,
                  );
                },
              ),
              _buildNotificationButton(
                icon: Icons.lock,
                label: l10n.actionSecure,
                onTap: () async {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  final subscription = ref.read(subscriptionProvider);
                  if (FeatureGate.canUseVault(subscription)) {
                    if (task.filePath != null) {
                      final file = File(task.filePath!);
                      if (await file.exists()) {
                        final pinConfigured = await VaultService.hasPin();
                        if (!mounted) return;
                        if (pinConfigured) {
                          await showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                l10n.vaultMoveTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              content: Text(l10n.vaultMoveDescription),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(l10n.actionCancel),
                                ),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _completedTasksQueue.clear();
                                    _moveFileToVaultDirectly(context, file);
                                  },
                                  child: Text(
                                    l10n.actionMove,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        } else {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.vaultPinSetupRequired)),
                          );
                        }
                      }
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.vaultProRequired)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    controller.closed.then((reason) {
      if (reason == SnackBarClosedReason.timeout) {
        unawaited(_considerCompletionInterstitial());
      }
    });
  }

  Future<void> _considerCompletionInterstitial() async {
    if (!mounted ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent != true ||
        ref.read(tabIndexProvider) != 1 ||
        _navKeys[1].currentState?.canPop() == true ||
        VaultAccessController.instance.hasSensitiveSurface) {
      return;
    }

    final subscription = ref.read(subscriptionProvider);
    await AdService.instance.showInterstitialAfterDownload(
      subscription: subscription,
    );
  }

  Widget _buildNotificationButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.control),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(UiRadius.control),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.related,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: colorScheme.inversePrimary),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _moveFileToVaultDirectly(BuildContext context, File file) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      if (!await VaultAccessController.instance.authenticateForOperation(
        context,
        operation: VaultOperation.move,
        title: l10n.vaultMoveAuthenticationTitle,
        routeName: '/vault/move-auth',
      )) {
        return;
      }
      await ref.read(fileMutationCoordinatorProvider).moveToVault(file);
      ref.read(downloadLibraryRevisionProvider.notifier).markChanged();
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.vaultMoveSuccess)));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.fileMoveFailed)),
      );
    }
  }
}
