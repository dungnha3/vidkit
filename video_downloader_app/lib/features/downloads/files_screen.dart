import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:video_downloader_app/features/downloads/device_media_screen.dart';
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/fake_vault_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';
import 'package:video_downloader_app/services/feature_gate.dart';
import 'package:video_downloader_app/services/performance_service.dart';
import 'package:video_downloader_app/services/social_features_service.dart';
import 'package:video_downloader_app/services/thumbnail_service.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/services/media_file_type.dart';

part 'file_actions.dart';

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

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  late final AdService _adService;

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _adService = ref.read(adServiceProvider);
    _loadBannerAd();
  }

  void _loadBannerAd() {
    final subscription = ref.read(subscriptionProvider);
    if (!FeatureGate.showBannerAds(subscription)) return;

    _adService.loadBannerAd(
      owner: 'FilesScreen',
      adSize: AdSize.banner,
      onAdLoaded: (ad, _) {
        if (mounted) {
          setState(() {
            _bannerAd = ad;
            _isBannerAdLoaded = true;
          });
        }
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
      },
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }


  Future<void> _loadFiles() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      if (widget.loadDirectories == null) {
        if (await Permission.videos.isDenied) {
          await Permission.videos.request();
        }
      }

      List<Directory> dirs = [];
      if (widget.loadDirectories != null) {
        dirs = await widget.loadDirectories!();
      } else {
        final appDir = await getExternalStorageDirectory();
        if (appDir != null) dirs.add(appDir);
      }
      
      final all = <FileSystemEntity>[];
      for (final dir in dirs) {
        all.addAll(
          dir.listSync().where((e) => e is File && e.existsSync() && e.statSync().size > 0)
        );
      }
      all.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );

      final thumbs = <String, String>{};
      for (final f in all) {
        final path = widget.thumbnailPathFor != null ? await widget.thumbnailPathFor!(f.path) : await ThumbnailService.getThumbnailPath(f.path);
        if (path != null && await File(path).exists()) {
          thumbs[f.path] = path;
        }
      }

      if (mounted) {
        setState(() {
          _files = all;
          _thumbnails = thumbs;
        });
      }
    } catch (e) {
      debugPrint('Load files error: $e');
      if (mounted) {
        setState(() {
          _files = [];
          _thumbnails = {};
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
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const FakeVaultScreen()),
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

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Semantics(
          label: l10n.filesVaultMoveProgress(filename),
          child: const CircularProgressIndicator(),
        ),
      ),
    );

    try {
      if (widget.moveToVault != null) {
        await widget.moveToVault!(file);
      } else {
        await VaultService.moveToVault(file);
      }
      await _loadFiles();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.vaultMoveSuccess)),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.fileMoveFailed)),
      );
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
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: file.uri.pathSegments.last);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: Theme.of(dialogContext).colorScheme.surfaceContainerHigh,
        title: Text(l10n.filesRenameTitle),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: l10n.filesRenameHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () {
              try {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  final newPath = '${file.parent.path}${Platform.pathSeparator}$newName';
                  file.renameSync(newPath);
                  _loadFiles();
                }
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.fileRenameFailed)),
                );
              }
              Navigator.of(dialogContext).pop();
            },
            child: Text(l10n.filesRenameAction),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _deleteFile(File file) async {
    final l10n = AppLocalizations.of(context)!;
    final filename = file.uri.pathSegments.last;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: Theme.of(dialogContext).colorScheme.surfaceContainerHigh,
        title: Text(l10n.filesDeleteTitle(filename)),
        content: Text(l10n.filesDeleteConfirmation(filename)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.errorContainer,
              foregroundColor: Theme.of(dialogContext).colorScheme.onErrorContainer,
            ),
            onPressed: () {
              try {
                file.deleteSync();
                _loadFiles();
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.fileDeleteFailed)),
                );
              }
              Navigator.of(dialogContext).pop();
            },
            child: Text(l10n.actionDelete),
          ),
        ],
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
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final filteredFiles = _files.where((file) {
      if (file is! File) return false;
      if (_filterType == 'video') return _isVideo(file);
      if (_filterType == 'audio') return _isAudio(file);
      return true;
    }).toList();

    Widget shortcut({
      required Key key,
      required IconData icon,
      required String label,
      required VoidCallback onPressed,
      String? tooltip,
    }) {
      final button = OutlinedButton.icon(
        key: key,
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          minimumSize: const Size.fromHeight(52),
        ),
      );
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
                  if (_filterType != 'all')
                    FilledButton(
                      onPressed: () => setState(() => _filterType = 'all'),
                      child: Text(l10n.filesShowAll),
                    )
                  else
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context)
                          .pushNamedAndRemoveUntil('/', (route) => false),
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
              final file = filteredFiles[index] as File;
              final filename = file.uri.pathSegments.last;
              final isVideo = _isVideo(file);
              final isAudio = _isAudio(file);
              final thumbnail = _thumbnails[file.path];

              return Material(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(UiRadius.card),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () async {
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
                    } else {
                      _showFileDetailBottomSheet(context, file);
                    }
                  },
                  onLongPress: () => _showFileDetailBottomSheet(context, file),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (thumbnail != null)
                        LazyLoadImage(
                          imageUrl: thumbnail,
                          fit: BoxFit.cover,
                          placeholder: ColoredBox(color: colors.surfaceContainerLow),
                        )
                      else
                        Center(
                          child: Icon(
                            isVideo
                                ? Icons.video_library
                                : isAudio
                                ? Icons.music_note
                                : Icons.insert_drive_file,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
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
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          tooltip: l10n.filesFileOptions(filename),
                          onPressed: () => _showFileDetailBottomSheet(context, file),
                          icon: const Icon(Icons.more_vert),
                          color: Colors.white,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.45),
                            minimumSize: const Size(48, 48),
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
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  bottom: BorderSide(color: colors.outlineVariant),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                UiSpacing.content,
                UiSpacing.related,
                UiSpacing.compact,
                UiSpacing.related,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.filesLibraryTitle,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
            ),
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
                          final singleColumn = constraints.maxWidth < 360 ||
                              MediaQuery.textScalerOf(context).scale(1) > 1.3;
                          final itemWidth = singleColumn
                              ? constraints.maxWidth
                              : (constraints.maxWidth - UiSpacing.compact) / 2;
                          return Wrap(
                            spacing: UiSpacing.compact,
                            runSpacing: UiSpacing.compact,
                            children: [
                              SizedBox(
                                width: itemWidth,
                                child: shortcut(
                                  key: const ValueKey('library-shortcut-vault'),
                                  icon: Icons.lock_outline,
                                  label: l10n.filesVaultShortcut,
                                  tooltip: l10n.filesOpenVault,
                                  onPressed: _openSecureVault,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: shortcut(
                                  key: const ValueKey('library-shortcut-playlists'),
                                  icon: Icons.queue_music,
                                  label: l10n.filesPlaylists,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const PlaylistScreen(),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: shortcut(
                                  key: const ValueKey('library-shortcut-device'),
                                  icon: Icons.perm_media_outlined,
                                  label: l10n.filesDeviceMedia,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const DeviceMediaScreen(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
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
                        ],
                      ),
                    ),
                  ),
                  contentSliver(),
                ],
              ),
            ),
            if (FeatureGate.showAds(ref.watch(subscriptionProvider)) &&
                _isBannerAdLoaded &&
                _bannerAd != null)
              SizedBox(
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
          ],
        ),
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

