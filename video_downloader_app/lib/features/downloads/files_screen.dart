import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:path_provider/path_provider.dart';

import 'package:video_downloader_app/features/downloads/device_media_screen.dart';
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/fake_vault_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:video_downloader_app/services/social_features_service.dart';
import 'package:video_downloader_app/services/thumbnail_service.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/services/media_file_type.dart';

part 'file_actions.dart';

enum _FilesSortOrder { newest, oldest, name, size }

class _FileRenameDialog extends StatefulWidget {
  const _FileRenameDialog({
    required this.initialName,
    required this.onRename,
  });

  final String initialName;
  final Future<void> Function(String newName) onRename;

  @override
  State<_FileRenameDialog> createState() => _FileRenameDialogState();
}

class _FileRenameDialogState extends State<_FileRenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  bool _isRenaming = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isRenaming) return;
    final newName = _controller.text.trim();
    if (newName.isEmpty) return;
    setState(() => _isRenaming = true);
    try {
      await widget.onRename(newName);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isRenaming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.fileRenameFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_isRenaming,
      child: AlertDialog(
        scrollable: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        title: Text(l10n.filesRenameTitle),
        content: TextField(
          controller: _controller,
          enabled: !_isRenaming,
          decoration: InputDecoration(hintText: l10n.filesRenameHint),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(
            onPressed: _isRenaming ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: _isRenaming ? null : _submit,
            child: _isRenaming
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.filesRenameAction),
          ),
        ],
      ),
    );
  }
}

class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({
    super.key,
    this.loadDirectories,
    this.thumbnailPathFor,
    this.hasVaultPin,
    this.setupVault,
    this.openVault,
    this.checkVaultBiometricSupport,
    this.authenticateVaultBiometric,
    this.initializeVaultPin,
    this.authenticateVaultPin,
    this.hasVaultFile,
    this.authenticateVaultMove,
    this.moveToVault,
    this.extractAudio,
  });

  final Future<List<Directory>> Function()? loadDirectories;
  final Future<String?> Function(String)? thumbnailPathFor;
  final Future<bool> Function()? hasVaultPin;
  final Future<VaultSetupResult> Function({required String primaryPin, String? decoyPin})? setupVault;
  final Future<void> Function()? openVault;
  final Future<BiometricSupport> Function()? checkVaultBiometricSupport;
  final Future<VaultBiometricAuthentication> Function()? authenticateVaultBiometric;
  final Future<void> Function(String)? initializeVaultPin;
  final Future<bool> Function(String)? authenticateVaultPin;
  final Future<bool> Function(dynamic)? hasVaultFile;
  final Future<bool> Function(File)? authenticateVaultMove;
  final Future<void> Function(File)? moveToVault;
  final Future<String?> Function(File)? extractAudio;

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  List<FileSystemEntity> _files = [];
  Map<String, String> _thumbnails = {};
  bool _loading = false;
  Object? _loadError;
  String _filterType = 'all';
  _FilesSortOrder _sortOrder = _FilesSortOrder.newest;
  bool _showSearch = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool _selectionMode = false;
  final Set<String> _selectedPaths = <String>{};

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  late final AdService _adService;

  @override
  void initState() {
    super.initState();
    _adService = ref.read(adServiceProvider);
    _adService.addAdAuthorizationListener(_onAdAuthorizationChanged);
    _loadFiles();
    _loadBannerAd();
  }

  void _onAdAuthorizationChanged() {
    if (!mounted) return;
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription) ||
        !_adService.adsMayBeRequested) {
      if (_bannerAd != null || _isBannerAdLoaded) {
        _bannerAd?.dispose();
        setState(() {
          _bannerAd = null;
          _isBannerAdLoaded = false;
        });
      }
    } else if (_bannerAd == null) {
      _loadBannerAd();
    }
  }

  void _loadBannerAd() {
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription)) return;

    _adService.loadBannerAd(
      owner: 'FilesScreen',
      adSize: AdSize.banner,
      onAdLoaded: (ad, generation) {
        final currentSubscription =
            mounted ? ref.read(subscriptionProvider) : null;
        if (!mounted ||
            currentSubscription == null ||
            !FeatureGate.showBannerAds(currentSubscription) ||
            !_adService.isAdGenerationAuthorized(generation)) {
          ad.dispose();
          return;
        }
        _bannerAd?.dispose();
        setState(() {
          _bannerAd = ad;
          _isBannerAdLoaded = true;
        });
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
      },
    );
  }

  @override
  void dispose() {
    _adService.removeAdAuthorizationListener(_onAdAuthorizationChanged);
    _searchController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  static bool _isVisibleLibraryFile(File file) {
    final pathLower = file.path.toLowerCase();
    final name = file.uri.pathSegments.isEmpty
        ? ''
        : file.uri.pathSegments.last.toLowerCase();
    if (name.isEmpty || name.startsWith('.')) return false;
    const ignoredExtensions = <String>[
      '.enc',
      '.tmp',
      '.partial',
      '.part',
      '.crdownload',
      '.pub',
    ];
    for (final ext in ignoredExtensions) {
      if (name.endsWith(ext)) return false;
    }
    if (pathLower.contains('${Platform.pathSeparator}.pending${Platform.pathSeparator}') ||
        pathLower.contains('${Platform.pathSeparator}vault${Platform.pathSeparator}')) {
      return false;
    }
    return file.existsSync() && file.statSync().size > 0;
  }

  static DateTime _safeModified(File file) {
    try {
      return file.statSync().modified;
    } catch (_) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
  }

  static int _safeSize(File file) {
    try {
      return file.statSync().size;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _loadFiles() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final all = <File>[];
      final seenPaths = <String>{};

      void addCandidate(FileSystemEntity entity) {
        if (entity is! File) return;
        final normalized = entity.path;
        if (seenPaths.contains(normalized)) return;
        if (!_isVisibleLibraryFile(entity)) return;
        seenPaths.add(normalized);
        all.add(entity);
      }

      if (widget.loadDirectories != null) {
        final dirs = await widget.loadDirectories!();
        for (final dir in dirs) {
          for (final entry in dir.listSync()) {
            addCandidate(entry);
          }
        }
      } else {
        final candidateDirs = <String, Directory>{};
        try {
          for (final dir in await downloadFileStore.directories()) {
            candidateDirs[dir.path] = dir;
          }
        } catch (_) {}
        final appDir = await getExternalStorageDirectory();
        if (appDir != null) candidateDirs[appDir.path] = appDir;
        try {
          final docsDir = await getApplicationDocumentsDirectory();
          candidateDirs[docsDir.path] = docsDir;
        } catch (_) {}

        for (final dir in candidateDirs.values) {
          try {
            if (!dir.existsSync()) continue;
            for (final entry in dir.listSync()) {
              addCandidate(entry);
            }
          } on FileSystemException {
            // Skip inaccessible directories cleanly.
          }
        }

        final tasks = ref.read(downloadsListProvider);
        for (final task in tasks) {
          if (task.status.value != DownloadStatus.completed) continue;
          for (final path in <String?>[task.filePath, task.publicationPath]) {
            if (path == null || path.trim().isEmpty) continue;
            addCandidate(File(path));
          }
        }
      }

      all.sort((a, b) => _safeModified(b).compareTo(_safeModified(a)));

      final thumbs = <String, String>{};
      for (final f in all) {
        String? path;
        if (widget.thumbnailPathFor != null) {
          path = await widget.thumbnailPathFor!(f.path);
        } else if (_isImage(f)) {
          path = f.path;
        } else if (_isVideo(f)) {
          path = await ThumbnailService.getThumbnailPath(f.path);
        }
        if (path != null && File(path).existsSync()) {
          thumbs[f.path] = path;
        }
      }

      if (mounted) {
        setState(() {
          _files = all;
          _thumbnails = thumbs;
          _selectedPaths.removeWhere((p) => !seenPaths.contains(p));
          if (_selectedPaths.isEmpty && all.isEmpty) {
            _selectionMode = false;
          }
        });
      }
    } catch (e) {
      debugPrint('Load files error: $e');
      if (mounted) {
        setState(() {
          _files = [];
          _thumbnails = {};
          _selectedPaths.clear();
          _selectionMode = false;
          _loadError = e;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openSecureVault() async {
    final l10n = AppLocalizations.of(context)!;
    final access = VaultAccessController.instance;

    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      access.clearPendingIntent();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.vaultProRequired)),
      );
      return;
    }

    if (access.pendingIntent == null) {
      access.setPendingIntent(
        const VaultAccessIntent(operation: VaultContinuation.openVault),
      );
    }

    final hasPin = widget.hasVaultPin != null
        ? await widget.hasVaultPin!()
        : await VaultService.hasPin();
    if (!mounted) return;

    var primaryPin = '';
    var decoyPin = '';
    final setupMode = !hasPin;
    final securityService = VaultSecurityService.instance;

    BiometricSupport biometricSupport = BiometricSupport.notSupported;
    if (!setupMode) {
      try {
        await securityService.ensureInitialized();
        if (securityService.isBiometricEnabled) {
          biometricSupport = widget.checkVaultBiometricSupport != null
              ? await widget.checkVaultBiometricSupport!()
              : await securityService.checkBiometricSupport();
        }
      } catch (_) {
        biometricSupport = BiometricSupport.notSupported;
      }
    }
    if (!mounted) return;

    bool? dialogOutcome;
    access.beginAuthenticationSurface();
    try {
      dialogOutcome = await showDialog<bool>(
        context: context,
        routeSettings: const RouteSettings(name: '/vault/auth'),
        barrierDismissible: false,
        builder: (dialogContext) {
          var busy = false;
          String? errorMessage;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final colors = Theme.of(context).colorScheme;

              Future<void> submitPin() async {
                if (busy) return;
                final pin = primaryPin.trim();
                final decoy = decoyPin.trim();

                if (pin.length != 4 || int.tryParse(pin) == null) {
                  setDialogState(() => errorMessage = l10n.filesVaultPinLengthError);
                  return;
                }
                if (setupMode && decoy.isNotEmpty &&
                    (decoy.length != 4 || int.tryParse(decoy) == null)) {
                  setDialogState(() => errorMessage = l10n.filesVaultDecoyPinLengthError);
                  return;
                }
                if (setupMode && decoy.isNotEmpty && decoy == pin) {
                  setDialogState(() => errorMessage = l10n.filesVaultDecoyPinMatchError);
                  return;
                }

                setDialogState(() {
                  busy = true;
                  errorMessage = null;
                });

                if (setupMode) {
                  VaultSetupResult result;
                  try {
                    if (widget.setupVault != null) {
                      result = await widget.setupVault!(
                        primaryPin: pin,
                        decoyPin: decoy.isEmpty ? null : decoy,
                      );
                    } else if (widget.initializeVaultPin != null ||
                        widget.authenticateVaultPin != null) {
                      if (widget.initializeVaultPin != null) {
                        await widget.initializeVaultPin!(pin);
                      } else {
                        await VaultService.initializePin(pin);
                        if (decoy.isNotEmpty) {
                          await VaultService.setDecoyPin(decoy);
                        }
                      }
                      final authenticated = widget.authenticateVaultPin != null
                          ? await widget.authenticateVaultPin!(pin)
                          : await access.authenticateWithPin(pin);
                      result = VaultSetupResult(
                        status: authenticated
                            ? VaultSetupStatus.completed
                            : VaultSetupStatus.configuredNeedsUnlock,
                      );
                    } else {
                      result = await access.setupVault(
                        primaryPin: pin,
                        decoyPin: decoy.isEmpty ? null : decoy,
                      );
                    }
                  } catch (_) {
                    result = const VaultSetupResult(
                      status: VaultSetupStatus.storageUnavailable,
                    );
                  }

                  if (!context.mounted) return;
                  switch (result.status) {
                    case VaultSetupStatus.completed:
                      Navigator.of(dialogContext).pop(true);
                      return;
                    case VaultSetupStatus.configuredNeedsUnlock:
                      setDialogState(() {
                        busy = false;
                        errorMessage = l10n.filesVaultSetupSavedRetry;
                      });
                      return;
                    case VaultSetupStatus.notConfigured:
                    case VaultSetupStatus.storageUnavailable:
                      setDialogState(() {
                        busy = false;
                        errorMessage = l10n.filesVaultSetupFailed;
                      });
                      return;
                  }
                }

                final VaultPinAuthentication authentication;
                if (widget.authenticateVaultPin != null) {
                  final ok = await widget.authenticateVaultPin!(pin);
                  authentication = ok
                      ? VaultPinAuthentication.real
                      : VaultPinAuthentication.invalid;
                } else {
                  authentication = await access.authenticatePin(pin);
                }
                if (!context.mounted) return;

                switch (authentication) {
                  case VaultPinAuthentication.real:
                    Navigator.of(dialogContext).pop(true);
                    return;
                  case VaultPinAuthentication.decoy:
                    access.clearPendingIntent();
                    Navigator.of(dialogContext).pop(false);
                    return;
                  case VaultPinAuthentication.lockedOut:
                    setDialogState(() {
                      busy = false;
                      errorMessage = l10n.filesVaultLocked(
                        securityService.lockoutSecondsRemaining,
                      );
                    });
                    return;
                  case VaultPinAuthentication.invalid:
                    setDialogState(() {
                      busy = false;
                      errorMessage = l10n.filesVaultWrongPin(
                        securityService.remainingAttempts,
                      );
                    });
                    if (securityService.shouldOfferEmergencyWipe) {
                      Navigator.of(dialogContext).pop();
                      _showWipeConfirmationDialog();
                    }
                    return;
                  case VaultPinAuthentication.revoked:
                  case VaultPinAuthentication.error:
                    setDialogState(() {
                      busy = false;
                      errorMessage = l10n.filesVaultSecurityUnavailable;
                    });
                    return;
                }
              }

              Future<void> submitBiometric() async {
                if (busy) return;
                setDialogState(() {
                  busy = true;
                  errorMessage = null;
                });
                final result = widget.authenticateVaultBiometric != null
                    ? await widget.authenticateVaultBiometric!()
                    : await access.reauthenticateDetailed();
                if (!context.mounted) return;
                if (result == VaultBiometricAuthentication.authenticated) {
                  Navigator.of(dialogContext).pop(true);
                  return;
                }
                setDialogState(() {
                  busy = false;
                  if (result == VaultBiometricAuthentication.cancelled) {
                    errorMessage = l10n.filesVaultBiometricCancelled;
                  } else if (result == VaultBiometricAuthentication.disabled ||
                      result == VaultBiometricAuthentication.unavailable) {
                    errorMessage = l10n.filesVaultBiometricFallback;
                  } else {
                    errorMessage = l10n.filesVaultSecurityUnavailable;
                  }
                });
              }

              return AlertDialog(
                scrollable: true,
                backgroundColor: colors.surfaceContainerHigh,
                title: Text(
                  setupMode
                      ? l10n.filesVaultSetupTitle
                      : l10n.filesVaultAccessTitle,
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      setupMode
                          ? l10n.filesVaultSetupDescription
                          : l10n.filesVaultAccessDescription,
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    TextField(
                      onChanged: (value) => primaryPin = value,
                      enabled: !busy,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        counterText: '',
                        labelText: setupMode
                            ? l10n.filesVaultPrimaryPinHint
                            : l10n.filesVaultAccessPinHint,
                      ),
                    ),
                    if (setupMode) ...[
                      const SizedBox(height: UiSpacing.related),
                      Text(
                        l10n.filesVaultDecoyDescription,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: UiSpacing.compact),
                      TextField(
                        onChanged: (value) => decoyPin = value,
                        enabled: !busy,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          counterText: '',
                          labelText: l10n.filesVaultDecoyPinHint,
                        ),
                      ),
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: UiSpacing.related),
                      Text(
                        errorMessage!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ],
                    if (!setupMode &&
                        securityService.isBiometricEnabled &&
                        biometricSupport != BiometricSupport.notSupported) ...[
                      const SizedBox(height: UiSpacing.related),
                      OutlinedButton.icon(
                        key: const ValueKey('files-vault-biometric'),
                        onPressed: busy ? null : submitBiometric,
                        icon: const Icon(Icons.fingerprint),
                        label: Text(l10n.vaultUseBiometricsAction),
                      ),
                    ],
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => Navigator.of(dialogContext).pop(),
                    child: Text(l10n.actionCancel),
                  ),
                  FilledButton(
                    onPressed: busy ? null : submitPin,
                    child: Text(
                      setupMode
                          ? l10n.filesVaultCreatePin
                          : l10n.filesVaultOpenAction,
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      access.endAuthenticationSurface();
    }

    if (!mounted) return;
    if (dialogOutcome == true) {
      if (setupMode) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.filesVaultPinCreated)),
        );
      }
      await _resumePendingVaultIntent();
    } else if (dialogOutcome == false) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => const FakeVaultScreen()),
      );
    }
  }

  Future<void> _resumePendingVaultIntent() async {
    final access = VaultAccessController.instance;
    final intent = access.takePendingIntent();
    if (intent == null || !mounted) return;

    switch (intent.operation) {
      case VaultContinuation.openVault:
        await _openVaultDestination();
        return;
      case VaultContinuation.moveSelectedFile:
        final file = intent.file;
        if (file != null) await _moveToVault(file);
        return;
    }
  }

  Future<void> _openVaultDestination() async {
    if (widget.openVault != null) {
      await widget.openVault!();
      return;
    }
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).pushNamed<void>('/vault');
  }

  void _showWipeConfirmationDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => VaultEmergencyWipeDialog(
        onCancel: () => Navigator.of(dialogContext).pop(),
        onConfirm: () async {
          Navigator.of(dialogContext).pop();
          if (!await _authenticateEmergencyWipe()) return;
          final wiped = await VaultSecurityService.instance
              .confirmEmergencyWipe();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                wiped ? l10n.filesVaultWipeSuccess : l10n.filesVaultWipeFailed,
              ),
            ),
          );
        },
      ),
    );
  }

  Future<bool> _authenticateEmergencyWipe() async {
    final l10n = AppLocalizations.of(context)!;
    return VaultAccessController.instance.authenticateForOperation(
      context,
      operation: VaultOperation.delete,
      allowDuringLockout: true,
      title: l10n.filesVaultWipeAuthTitle,
      routeName: '/vault/wipe-auth',
    );
  }

  Future<void> _moveToVault(File file) async {
    final l10n = AppLocalizations.of(context)!;
    final access = VaultAccessController.instance;
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.vaultProRequired)),
      );
      return;
    }

    final hasPin = widget.hasVaultPin != null
        ? await widget.hasVaultPin!()
        : await VaultService.hasPin();
    if (!mounted) return;
    if (!hasPin) {
      access.setPendingIntent(
        VaultAccessIntent(
          operation: VaultContinuation.moveSelectedFile,
          file: file,
        ),
      );
      await _openSecureVault();
      return;
    }

    final filename = file.uri.pathSegments.last;
    final isCollision = widget.hasVaultFile != null
        ? await widget.hasVaultFile!(file)
        : await VaultService.hasVaultFile(filename);
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => VaultMoveConfirmationDialog(
        filename: filename,
        isCollision: isCollision,
      ),
    );
    if (confirmed != true || !mounted) return;

    final authenticated = widget.authenticateVaultMove != null
        ? await widget.authenticateVaultMove!(file)
        : await access.authenticateForOperation(
            context,
            operation: VaultOperation.move,
            title: l10n.vaultMoveAuthenticationTitle,
            routeName: '/vault/move-auth',
          );
    if (!authenticated || !mounted) return;

    final rootNavigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Semantics(
          label: l10n.filesVaultMoveProgress(filename),
          child: const CircularProgressIndicator(),
        ),
      ),
    );
    var progressDialogOpen = true;
    void dismissProgressDialog() {
      if (progressDialogOpen &&
          rootNavigator.mounted &&
          rootNavigator.canPop()) {
        progressDialogOpen = false;
        rootNavigator.pop();
      }
    }

    try {
      if (widget.moveToVault != null) {
        await widget.moveToVault!(file);
      } else {
        await ref.read(fileMutationCoordinatorProvider).moveToVault(file);
      }
      await _loadFiles();
      dismissProgressDialog();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.vaultMoveSuccess)),
      );
    } catch (_) {
      dismissProgressDialog();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.fileMoveFailed)),
      );
    } finally {
      dismissProgressDialog();
    }
  }

  Future<void> _extractAudio(File file) async {
    final filename = file.uri.pathSegments.last;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.filesAudioExtracting(filename))),
    );

    String? outputPath;
    try {
      outputPath = widget.extractAudio != null
          ? await widget.extractAudio!(file)
          : await AudioExtractor.extract(file.path);
    } catch (_) {
      outputPath = null;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (outputPath != null) {
      final outputName = outputPath.split(Platform.pathSeparator).last;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.filesAudioSaved(outputName))),
      );
      await _loadFiles();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.filesAudioFailed)),
      );
    }
  }

  Future<void> _renameFile(File file) async {
    final renamed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FileRenameDialog(
        initialName: file.uri.pathSegments.last,
        onRename: (newName) =>
            ref.read(fileMutationCoordinatorProvider).rename(file, newName),
      ),
    );
    if (renamed == true && mounted) {
      await _loadFiles();
    }
  }

  Future<void> _deleteFile(File file) async {
    final l10n = AppLocalizations.of(context)!;
    final filename = file.uri.pathSegments.last;
    var isDeleting = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => PopScope(
          canPop: !isDeleting,
          child: AlertDialog(
            scrollable: true,
            backgroundColor: Theme.of(
              dialogContext,
            ).colorScheme.surfaceContainerHigh,
            title: Text(l10n.filesDeleteTitle(filename)),
            content: Text(l10n.filesDeleteConfirmation(filename)),
            actions: [
              TextButton(
                onPressed: isDeleting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.actionCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(
                    dialogContext,
                  ).colorScheme.errorContainer,
                  foregroundColor: Theme.of(
                    dialogContext,
                  ).colorScheme.onErrorContainer,
                ),
                onPressed: isDeleting
                    ? null
                    : () async {
                        setDialogState(() => isDeleting = true);
                        try {
                          await ref
                              .read(fileMutationCoordinatorProvider)
                              .delete(file);
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          if (mounted) {
                            await _loadFiles();
                          }
                        } catch (_) {
                          if (dialogContext.mounted) {
                            setDialogState(() => isDeleting = false);
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.fileDeleteFailed)),
                            );
                          }
                        }
                      },
                child: isDeleting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.actionDelete),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isVideo(File f) {
    final ext = f.path.split('.').last.toLowerCase();
    return [
      'mp4',
      'mkv',
      'avi',
      'mov',
      'flv',
      'wmv',
      'webm',
      'm4v',
    ].contains(ext);
  }

  bool _isAudio(File f) {
    final ext = f.path.split('.').last.toLowerCase();
    return ['mp3', 'm4a', 'wav', 'aac', 'flac', 'ogg', 'wma'].contains(ext);
  }

  bool _isImage(File f) {
    final ext = f.path.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext);
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedPaths.clear();
    });
  }

  void _toggleFileSelected(File file) {
    setState(() {
      _selectionMode = true;
      if (_selectedPaths.contains(file.path)) {
        _selectedPaths.remove(file.path);
      } else {
        _selectedPaths.add(file.path);
      }
    });
  }

  void _toggleSelectAll(List<File> visibleFiles) {
    setState(() {
      final allSelected =
          visibleFiles.isNotEmpty &&
          visibleFiles.every((f) => _selectedPaths.contains(f.path));
      if (allSelected) {
        _selectedPaths.clear();
      } else {
        _selectedPaths
          ..clear()
          ..addAll(visibleFiles.map((f) => f.path));
      }
    });
  }

  void _addToPlaylist(File file) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(playlistsProvider);
          final colors = Theme.of(context).colorScheme;
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.7,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      UiSpacing.content,
                      UiSpacing.related,
                      UiSpacing.related,
                      UiSpacing.compact,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.playlistSelectTitle,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (state.isLoading)
                    Padding(
                      padding: const EdgeInsets.all(UiSpacing.section),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: UiSpacing.compact),
                            Text(l10n.playlistLoading),
                          ],
                        ),
                      ),
                    )
                  else if (state.hasError)
                    Padding(
                      padding: const EdgeInsets.all(UiSpacing.section),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.playlistLoadError),
                          const SizedBox(height: UiSpacing.compact),
                          OutlinedButton(
                            onPressed: () => ref
                                .read(playlistsProvider.notifier)
                                .retryLoad(),
                            child: Text(l10n.playlistRetry),
                          ),
                        ],
                      ),
                    )
                  else if (state.playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(UiSpacing.section),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.queue_music,
                            color: colors.onSurfaceVariant,
                            size: 40,
                          ),
                          const SizedBox(height: UiSpacing.compact),
                          Text(l10n.playlistEmptyTitle),
                          const SizedBox(height: UiSpacing.compact),
                          Text(
                            l10n.playlistEmptyDescription,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: state.playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = state.playlists[index];
                          final alreadyIn = playlist.filePaths.contains(file.path);
                          return ListTile(
                            leading: Icon(
                              alreadyIn ? Icons.check_circle : Icons.queue_music,
                              color: colors.primary,
                            ),
                            title: Text(playlist.name),
                            subtitle: Text(
                              l10n.playlistItemCount(playlist.filePaths.length),
                            ),
                            enabled: !alreadyIn,
                            onTap: alreadyIn
                                ? null
                                : () async {
                                    try {
                                      await ref
                                          .read(playlistsProvider.notifier)
                                          .addFileToPlaylist(
                                            playlist.id,
                                            file.path,
                                          );
                                      if (!sheetContext.mounted || !mounted) {
                                        return;
                                      }
                                      Navigator.pop(sheetContext);
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                l10n.playlistAddedSuccess(
                                                  playlist.name,
                                                ),
                                              ),
                                            ),
                                          );
                                    } catch (_) {
                                      if (!sheetContext.mounted) return;
                                      ScaffoldMessenger.of(sheetContext)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                l10n.playlistOperationFailed,
                                              ),
                                            ),
                                          );
                                    }
                                  },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(downloadLibraryRevisionProvider, (_, _) {
      _loadFiles();
    });
    ref.listen<SubscriptionState>(subscriptionProvider, (_, next) {
      final shouldShow = FeatureGate.showBannerAds(next);
      if (!shouldShow && (_bannerAd != null || _isBannerAdLoaded)) {
        _bannerAd?.dispose();
        setState(() {
          _bannerAd = null;
          _isBannerAdLoaded = false;
        });
      } else if (shouldShow && _bannerAd == null) {
        _loadBannerAd();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final subscription = ref.watch(subscriptionProvider);
    final query = _searchQuery.trim().toLowerCase();
    final filteredFiles = _files.whereType<File>().where((file) {
      if (_filterType == 'video' && !_isVideo(file)) return false;
      if (_filterType == 'audio' && !_isAudio(file)) return false;
      if (query.isNotEmpty) {
        final name = file.uri.pathSegments.last.toLowerCase();
        if (!name.contains(query)) return false;
      }
      return true;
    }).toList();

    filteredFiles.sort((a, b) {
      return switch (_sortOrder) {
        _FilesSortOrder.newest => _safeModified(b).compareTo(_safeModified(a)),
        _FilesSortOrder.oldest => _safeModified(a).compareTo(_safeModified(b)),
        _FilesSortOrder.name =>
          a.uri.pathSegments.last.toLowerCase().compareTo(
            b.uri.pathSegments.last.toLowerCase(),
          ),
        _FilesSortOrder.size => _safeSize(b).compareTo(_safeSize(a)),
      };
    });

    final selectedFiles = filteredFiles
        .where((f) => _selectedPaths.contains(f.path))
        .toList(growable: false);

    Widget shortcut({
      required Key key,
      required IconData icon,
      required String label,
      required VoidCallback onPressed,
      String? tooltip,
      bool compactTile = false,
    }) {
      final Widget button;
      if (compactTile) {
        button = OutlinedButton(
          key: key,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: UiSpacing.compact,
              vertical: UiSpacing.related,
            ),
            minimumSize: const Size(48, 76),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UiRadius.card),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        );
      } else {
        button = OutlinedButton.icon(
          key: key,
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          label: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            minimumSize: const Size.fromHeight(52),
          ),
        );
      }
      return tooltip == null ? button : Tooltip(message: tooltip, child: button);
    }

    Widget filterChip(String value, String label, Key key) {
      return ChoiceChip(
        key: key,
        label: Text(label),
        selected: _filterType == value,
        onSelected: (_) => setState(() => _filterType = value),
      );
    }

    Widget contentSliver() {
      if (_loading) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Semantics(
              label: l10n.filesLoading,
              child: const CircularProgressIndicator(),
            ),
          ),
        );
      }
      if (_loadError != null) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(UiSpacing.content),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, color: colors.error, size: 48),
                  const SizedBox(height: UiSpacing.related),
                  Text(
                    l10n.filesLoadError,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: UiSpacing.standard),
                  FilledButton.icon(
                    onPressed: _loadFiles,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.pasteRetryAction),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (filteredFiles.isEmpty) {
        final hasActiveQuery = query.isNotEmpty;
        final message = switch (_filterType) {
          'audio' => l10n.filesFilteredEmpty(l10n.filesFilterAudioName),
          'video' => l10n.filesFilteredEmpty(l10n.filesFilterVideoName),
          _ => l10n.filesEmpty,
        };
        return SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(UiSpacing.content),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.video_library_outlined,
                    size: 64,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: UiSpacing.standard),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: UiSpacing.section),
                  if (_filterType != 'all' || hasActiveQuery)
                    FilledButton(
                      onPressed: () => setState(() {
                        _filterType = 'all';
                        _searchController.clear();
                        _searchQuery = '';
                      }),
                      child: Text(l10n.filesShowAll),
                    )
                  else
                    FilledButton.icon(
                      key: const ValueKey('library-empty-browse'),
                      onPressed: () {
                        ref.read(tabIndexProvider.notifier).setIndex(0);
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.public),
                      label: Text(l10n.guideBrowseAction),
                    ),
                ],
              ),
            ),
          ),
        );
      }

      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          UiSpacing.standard,
          UiSpacing.compact,
          UiSpacing.standard,
          UiSpacing.section,
        ),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: UiSpacing.compact,
            mainAxisSpacing: UiSpacing.compact,
            childAspectRatio: 0.75,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final file = filteredFiles[index];
              final filename = file.uri.pathSegments.last;
              final isVideo = _isVideo(file);
              final isAudio = _isAudio(file);
              final isImage = _isImage(file);
              final thumbnail = _thumbnails[file.path];
              final isSelected = _selectedPaths.contains(file.path);

              Widget fallbackPreview() => Center(
                child: Icon(
                  isVideo
                      ? Icons.video_library
                      : isAudio
                      ? Icons.music_note
                      : isImage
                      ? Icons.image_outlined
                      : Icons.insert_drive_file,
                  color: colors.onSurfaceVariant,
                ),
              );

              return Material(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(UiRadius.card),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () async {
                    if (_selectionMode) {
                      _toggleFileSelected(file);
                      return;
                    }
                    if (isVideo || isAudio) {
                      if (!await file.exists()) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.downloadsPlaybackFileMissing),
                            ),
                          );
                        }
                        return;
                      }
                      if (!context.mounted) return;
                      await Navigator.of(context, rootNavigator: true).pushNamed(
                        '/player',
                        arguments: {'filePath': file.path, 'title': filename},
                      );
                    } else if (isImage) {
                      await _showImagePreviewDialog(context, file);
                    } else {
                      _showFileDetailBottomSheet(context, file);
                    }
                  },
                  onLongPress: () => _toggleFileSelected(file),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (thumbnail != null)
                        Image.file(
                          File(thumbnail),
                          fit: BoxFit.cover,
                          cacheWidth: 360,
                          errorBuilder: (_, _, _) => fallbackPreview(),
                        )
                      else
                        fallbackPreview(),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 54,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.72),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: UiSpacing.compact,
                        right: UiSpacing.compact,
                        bottom: UiSpacing.compact,
                        child: Text(
                          filename,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_selectionMode)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Icon(
                            isSelected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: isSelected ? colors.primary : Colors.white,
                          ),
                        )
                      else
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            tooltip: l10n.filesFileOptions(filename),
                            onPressed: () =>
                                _showFileDetailBottomSheet(context, file),
                            icon: const Icon(Icons.more_vert),
                            color: Colors.white,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black.withValues(
                                alpha: 0.45,
                              ),
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ),
                      if (_selectionMode && isSelected)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: colors.primary,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(
                                  UiRadius.card,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
            childCount: filteredFiles.length,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _selectionMode
          ? AppBar(
              leading: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: _exitSelectionMode,
                icon: const Icon(Icons.close),
              ),
              title: Text(l10n.filesSelectedCount(_selectedPaths.length)),
              actions: [
                IconButton(
                  tooltip: l10n.filesSelectAllAction,
                  onPressed: () => _toggleSelectAll(filteredFiles),
                  icon: const Icon(Icons.select_all),
                ),
              ],
            )
          : AppBar(
              title: Text(
                l10n.filesLibraryTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              actions: [
                IconButton(
                  key: const ValueKey('library-search-toggle'),
                  tooltip: l10n.filesSearchAction,
                  onPressed: () => setState(() {
                    _showSearch = !_showSearch;
                    if (!_showSearch) {
                      _searchController.clear();
                      _searchQuery = '';
                    }
                  }),
                  icon: Icon(_showSearch ? Icons.search_off : Icons.search),
                ),
                IconButton(
                  tooltip: l10n.filesRefresh,
                  onPressed: _loading ? null : _loadFiles,
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: l10n.filesSettings,
                  onPressed: () => Navigator.pushNamed(context, '/settings'),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    UiSpacing.standard,
                    UiSpacing.standard,
                    UiSpacing.standard,
                    UiSpacing.compact,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final threeColumn =
                            constraints.maxWidth >= 340 &&
                            MediaQuery.textScalerOf(context).scale(1) <= 1.25;
                        if (threeColumn) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: shortcut(
                                  key: const ValueKey('library-shortcut-vault'),
                                  icon: Icons.lock_outline,
                                  label: l10n.filesVaultShortcut,
                                  tooltip: l10n.filesOpenVault,
                                  onPressed: _openSecureVault,
                                  compactTile: true,
                                ),
                              ),
                              const SizedBox(width: UiSpacing.compact),
                              Expanded(
                                child: shortcut(
                                  key: const ValueKey(
                                    'library-shortcut-playlists',
                                  ),
                                  icon: Icons.queue_music,
                                  label: l10n.filesPlaylists,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const PlaylistScreen(),
                                    ),
                                  ),
                                  compactTile: true,
                                ),
                              ),
                              const SizedBox(width: UiSpacing.compact),
                              Expanded(
                                child: shortcut(
                                  key: const ValueKey(
                                    'library-shortcut-device',
                                  ),
                                  icon: Icons.perm_media_outlined,
                                  label: l10n.filesDeviceMedia,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const DeviceMediaScreen(),
                                    ),
                                  ),
                                  compactTile: true,
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            shortcut(
                              key: const ValueKey('library-shortcut-vault'),
                              icon: Icons.lock_outline,
                              label: l10n.filesVaultShortcut,
                              tooltip: l10n.filesOpenVault,
                              onPressed: _openSecureVault,
                            ),
                            const SizedBox(height: UiSpacing.compact),
                            shortcut(
                              key: const ValueKey(
                                'library-shortcut-playlists',
                              ),
                              icon: Icons.queue_music,
                              label: l10n.filesPlaylists,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PlaylistScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(height: UiSpacing.compact),
                            shortcut(
                              key: const ValueKey('library-shortcut-device'),
                              icon: Icons.perm_media_outlined,
                              label: l10n.filesDeviceMedia,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const DeviceMediaScreen(),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                if (_showSearch)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      UiSpacing.standard,
                      UiSpacing.compact,
                      UiSpacing.standard,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: TextField(
                        key: const ValueKey('library-search-field'),
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          hintText: l10n.filesSearchHint,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: MaterialLocalizations.of(
                                    context,
                                  ).deleteButtonTooltip,
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: const Icon(Icons.clear),
                                ),
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    UiSpacing.standard,
                    UiSpacing.compact,
                    UiSpacing.standard,
                    UiSpacing.compact,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Wrap(
                      spacing: UiSpacing.compact,
                      runSpacing: UiSpacing.compact,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        filterChip(
                          'all',
                          l10n.filesFilterAll,
                          const ValueKey('library-filter-all'),
                        ),
                        filterChip(
                          'video',
                          l10n.filesFilterVideo,
                          const ValueKey('library-filter-video'),
                        ),
                        filterChip(
                          'audio',
                          l10n.filesFilterAudio,
                          const ValueKey('library-filter-audio'),
                        ),
                        PopupMenuButton<_FilesSortOrder>(
                          key: const ValueKey('library-sort-button'),
                          tooltip: l10n.filesSortTooltip,
                          icon: const Icon(Icons.sort),
                          initialValue: _sortOrder,
                          onSelected: (value) =>
                              setState(() => _sortOrder = value),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: _FilesSortOrder.newest,
                              child: Text(l10n.filesSortNewest),
                            ),
                            PopupMenuItem(
                              value: _FilesSortOrder.oldest,
                              child: Text(l10n.filesSortOldest),
                            ),
                            PopupMenuItem(
                              value: _FilesSortOrder.name,
                              child: Text(l10n.filesSortName),
                            ),
                            PopupMenuItem(
                              value: _FilesSortOrder.size,
                              child: Text(l10n.filesSortSize),
                            ),
                          ],
                        ),
                        if (_files.isNotEmpty && !_selectionMode)
                          ActionChip(
                            key: const ValueKey('library-select-button'),
                            avatar: const Icon(Icons.checklist, size: 18),
                            label: Text(l10n.filesSelectAction),
                            onPressed: () =>
                                setState(() => _selectionMode = true),
                          ),
                      ],
                    ),
                  ),
                ),
                contentSliver(),
              ],
            ),
          ),
          if (_selectionMode)
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(color: colors.outlineVariant),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: UiSpacing.compact,
                    vertical: UiSpacing.compact,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          key: const ValueKey('library-bulk-playlist'),
                          onPressed: selectedFiles.isEmpty
                              ? null
                              : () => _bulkAddToPlaylist(selectedFiles),
                          icon: const Icon(Icons.playlist_add),
                          label: Text(
                            l10n.filesActionAddToPlaylist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          key: const ValueKey('library-bulk-vault'),
                          onPressed: selectedFiles.isEmpty
                              ? null
                              : () => _bulkMoveToVault(selectedFiles),
                          icon: const Icon(Icons.lock_outline),
                          label: Text(
                            l10n.filesVaultShortcut,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          key: const ValueKey('library-bulk-delete'),
                          style: TextButton.styleFrom(
                            foregroundColor: colors.error,
                          ),
                          onPressed: selectedFiles.isEmpty
                              ? null
                              : () => _bulkDeleteFiles(selectedFiles),
                          icon: const Icon(Icons.delete_outline),
                          label: Text(
                            l10n.actionDelete,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (FeatureGate.showBannerAds(subscription) &&
              _isBannerAdLoaded &&
              _bannerAd != null)
            SizedBox(
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            ),
        ],
      ),
    );
  }

}

class VaultMoveConfirmationDialog extends StatelessWidget {
  const VaultMoveConfirmationDialog({
    super.key,
    required this.filename,
    this.isCollision = false,
    this.onCancel,
    this.onConfirm,
  });

  final String filename;
  final bool isCollision;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      backgroundColor: colors.surfaceContainerHigh,
      title: Text(l10n.vaultMoveTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(filename, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: UiSpacing.compact),
          Text(l10n.vaultMoveDescription),
          if (isCollision) ...[
            const SizedBox(height: UiSpacing.related),
            Text(
              l10n.vaultMoveCollisionWarning,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.error,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            onCancel?.call();
            Navigator.pop(context, false);
          },
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () {
            onConfirm?.call();
            Navigator.pop(context, true);
          },
          child: Text(l10n.actionMove),
        ),
      ],
    );
  }
}

class VaultEmergencyWipeDialog extends StatelessWidget {
  const VaultEmergencyWipeDialog({
    super.key,
    this.filename,
    this.onCancel,
    this.onConfirm,
  });

  final String? filename;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      backgroundColor: colors.surfaceContainerHigh,
      title: Text(l10n.filesVaultWipeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.filesVaultWipeAttemptsExceeded,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: UiSpacing.related),
          Text(l10n.filesVaultWipeDescription),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.errorContainer,
            foregroundColor: colors.onErrorContainer,
          ),
          onPressed: onConfirm,
          child: Text(l10n.filesVaultWipeAction),
        ),
      ],
    );
  }
}

