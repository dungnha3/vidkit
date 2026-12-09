import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/security/fake_vault_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/widgets/vault_emergency_wipe_dialog.dart';
import 'package:video_downloader_app/features/security/vault_settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/download_file_store.dart';
import 'package:video_downloader_app/services/download_media_type.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:video_downloader_app/services/media_file_type.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/video_thumbnail_widget.dart';

enum _VaultIndexPhase { loading, ready, error }

class _VaultIndexState {
  const _VaultIndexState({
    required this.phase,
    this.files = const [],
    this.error,
  });

  final _VaultIndexPhase phase;
  final List<File> files;
  final Object? error;
}

class VaultDeleteConfirmationDialog extends StatefulWidget {
  const VaultDeleteConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.failureMessage,
    required this.retryLabel,
    required this.onDelete,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final String failureMessage;
  final String retryLabel;
  final Future<void> Function() onDelete;

  @override
  VaultDeleteConfirmationDialogState createState() =>
      VaultDeleteConfirmationDialogState();
}

class VaultDeleteConfirmationDialogState
    extends State<VaultDeleteConfirmationDialog> {
  bool _isDeleting = false;
  String? _errorMessage;
  int _operationGeneration = 0;

  Future<void> _confirm() async {
    if (_isDeleting) return;
    final operation = ++_operationGeneration;
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    try {
      await widget.onDelete();
      if (!mounted || operation != _operationGeneration) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted && operation == _operationGeneration) {
        setState(() => _errorMessage = widget.failureMessage);
      }
    } finally {
      if (mounted && operation == _operationGeneration) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @visibleForTesting
  Future<void> confirmForTesting() => _confirm();

  @override
  Widget build(BuildContext context) {
    final failed = _errorMessage != null;
    return PopScope(
      canPop: !_isDeleting,
      child: AlertDialog(
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.message),
            if (failed) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isDeleting
                ? null
                : () => Navigator.of(context).pop(false),
            child: Text(widget.cancelLabel),
          ),
          FilledButton(
            onPressed: _isDeleting ? null : _confirm,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: _isDeleting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(failed ? widget.retryLabel : widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}

class VaultScreen extends StatefulWidget {
  const VaultScreen({
    super.key,
    this.fileStore,
    this.onFileRestored,
    this.mutationCoordinator,
    this.loadVaultFilesOverride,
    this.authenticatePinOverride,
    this.authenticateBiometricOverride,
    this.authenticateEmergencyWipeOverride,
    this.confirmEmergencyWipeOverride,
    this.deleteVaultFileOverride,
  });

  final DownloadFileStore? fileStore;
  final VoidCallback? onFileRestored;
  final FileMutationCoordinator? mutationCoordinator;
  final Future<List<File>> Function()? loadVaultFilesOverride;
  final Future<VaultPinAuthentication> Function(String pin)?
  authenticatePinOverride;
  final Future<VaultBiometricAuthentication> Function()?
  authenticateBiometricOverride;
  final Future<bool> Function()? authenticateEmergencyWipeOverride;
  final Future<bool> Function()? confirmEmergencyWipeOverride;
  final Future<void> Function(File file)? deleteVaultFileOverride;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _access = VaultAccessController.instance;
  final _pinController = TextEditingController();
  final _security = VaultSecurityService.instance;

  _VaultIndexState _indexState = const _VaultIndexState(
    phase: _VaultIndexPhase.ready,
  );
  bool _authorized = false;
  bool _reauthenticating = false;
  String? _busyMessage;
  int _loadGeneration = 0;
  int _deleteGeneration = 0;
  BiometricSupport _biometricSupport = BiometricSupport.notSupported;

  List<File> get _vaultFiles => _indexState.files;
  bool get _loading => _indexState.phase == _VaultIndexPhase.loading;
  bool get _hasLoadError => _indexState.phase == _VaultIndexPhase.error;

  @override
  void initState() {
    super.initState();
    _access.enterVault();
    _access.addListener(_onAccessChanged);
    _security.enableScreenshotBlocking();
    _authorized = _access.isUnlocked;
    _refreshBiometricSupport();
    if (_authorized) _loadVaultFiles();
  }

  @override
  void dispose() {
    _deleteGeneration++;
    _access.removeListener(_onAccessChanged);
    if (_reauthenticating) _access.lock();
    _access.leaveVault();
    _security.disableScreenshotBlocking();
    _pinController.dispose();
    super.dispose();
  }

  void _leaveVault() {
    if (_reauthenticating) _access.lock();
    Navigator.of(context).pop();
  }

  void _onAccessChanged() {
    if (!mounted) return;
    final unlocked = _access.isUnlocked;
    if (!unlocked) {
      _loadGeneration++;
      _deleteGeneration++;
      setState(() {
        _authorized = false;
        _indexState = const _VaultIndexState(phase: _VaultIndexPhase.ready);
        _busyMessage = null;
      });
      return;
    }

    final needsReload = !_authorized;
    setState(() => _authorized = true);
    if (needsReload) _loadVaultFiles();
  }

  Future<void> _tryBiometricReauthentication() async {
    if (_reauthenticating || !mounted) return;
    setState(() => _reauthenticating = true);
    VaultBiometricAuthentication result;
    try {
      result =
          await (widget.authenticateBiometricOverride?.call() ??
              _access.reauthenticateDetailed());
    } catch (_) {
      result = VaultBiometricAuthentication.error;
    } finally {
      if (mounted) setState(() => _reauthenticating = false);
    }
    if (!mounted) return;
    if (result != VaultBiometricAuthentication.authenticated) {
      if (result == VaultBiometricAuthentication.unavailable) {
        setState(() => _biometricSupport = BiometricSupport.notSupported);
      }
      _showBiometricFallback(result);
    }
  }

  Future<void> _unlockWithPin() async {
    if (_reauthenticating) return;
    setState(() => _reauthenticating = true);
    VaultPinAuthentication authentication;
    try {
      authentication =
          await (widget.authenticatePinOverride?.call(
                _pinController.text.trim(),
              ) ??
              _access.authenticatePin(_pinController.text.trim()));
    } catch (_) {
      authentication = VaultPinAuthentication.error;
    } finally {
      if (mounted) {
        setState(() => _reauthenticating = false);
        _pinController.clear();
      }
    }
    if (!mounted) return;
    switch (authentication) {
      case VaultPinAuthentication.real:
        return;
      case VaultPinAuthentication.decoy:
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const FakeVaultScreen()),
        );
      case VaultPinAuthentication.lockedOut:
        _showLockoutFeedback();
      case VaultPinAuthentication.invalid:
        if (_security.shouldOfferEmergencyWipe) {
          _showWipeConfirmationDialog();
        } else {
          _showWrongPinFeedback();
        }
      case VaultPinAuthentication.revoked:
        return;
      case VaultPinAuthentication.error:
        _showSecurityError();
    }
  }

  void _appendPinDigit(String digit) {
    if (_reauthenticating || _pinController.text.length >= 4) return;
    setState(() => _pinController.text += digit);
    if (_pinController.text.length == 4) _unlockWithPin();
  }

  void _deletePinDigit() {
    if (_reauthenticating || _pinController.text.isEmpty) return;
    setState(() {
      final pin = _pinController.text;
      _pinController.text = pin.substring(0, pin.length - 1);
    });
  }

  Future<void> _loadVaultFiles() async {
    final generation = ++_loadGeneration;
    if (mounted && generation == _loadGeneration) {
      setState(() {
        _indexState = _VaultIndexState(
          phase: _VaultIndexPhase.loading,
          files: _indexState.files,
        );
      });
    }
    if (!await _access.requireUnlocked(operation: VaultOperation.list)) return;
    try {
      final files =
          await (widget.loadVaultFilesOverride?.call() ??
              VaultService.getVaultFiles());
      final sortedFiles = List<File>.of(files);
      for (final file in sortedFiles) {
        if (!file.existsSync()) {
          throw const FileSystemException(
            'Vault file disappeared while loading',
          );
        }
        file.statSync();
      }
      sortedFiles.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
      if (mounted && _access.isUnlocked && generation == _loadGeneration) {
        setState(
          () => _indexState = _VaultIndexState(
            phase: _VaultIndexPhase.ready,
            files: List.unmodifiable(sortedFiles),
          ),
        );
      }
    } catch (_) {
      if (mounted && _access.isUnlocked && generation == _loadGeneration) {
        setState(
          () => _indexState = _VaultIndexState(
            phase: _VaultIndexPhase.error,
            files: _indexState.files,
            error: 'load-failed',
          ),
        );
      }
    } finally {
      if (mounted && generation == _loadGeneration) {
        if (_indexState.phase == _VaultIndexPhase.loading) {
          setState(
            () => _indexState = _VaultIndexState(
              phase: _VaultIndexPhase.ready,
              files: _indexState.files,
            ),
          );
        }
      }
    }
  }

  Future<void> _refreshBiometricSupport() async {
    try {
      await _security.ensureInitialized();
      final support = _security.isBiometricEnabled
          ? await _security.checkBiometricSupport()
          : BiometricSupport.notSupported;
      if (mounted) setState(() => _biometricSupport = support);
    } catch (e) {
      debugPrint('Vault biometric support refresh failed: $e');
    }
  }

  void _showBiometricFallback(VaultBiometricAuthentication result) {
    if (!mounted || result == VaultBiometricAuthentication.revoked) return;
    final l10n = AppLocalizations.of(context)!;
    final message = result == VaultBiometricAuthentication.cancelled
        ? l10n.filesVaultBiometricCancelled
        : l10n.filesVaultBiometricFallback;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showSecurityError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.filesVaultSecurityUnavailable,
        ),
      ),
    );
  }

  void _showLockoutFeedback() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(
            context,
          )!.filesVaultLocked(_security.lockoutSecondsRemaining),
        ),
      ),
    );
  }

  void _showWrongPinFeedback() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(
            context,
          )!.filesVaultWrongPin(_security.remainingAttempts),
        ),
      ),
    );
  }

  Future<void> _showWipeConfirmationDialog() async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => VaultEmergencyWipeDialog(
        onCancel: () => Navigator.of(ctx).pop(),
        onConfirm: () async {
          Navigator.of(ctx).pop();
          final authenticated =
              await (widget.authenticateEmergencyWipeOverride?.call() ??
                  _access.authenticateForOperation(
                    context,
                    operation: VaultOperation.delete,
                    allowDuringLockout: true,
                    title: l10n.filesVaultWipeAuthTitle,
                    routeName: '/vault/wipe-auth',
                  ));
          if (!authenticated || !mounted) return;
          final wiped =
              await (widget.confirmEmergencyWipeOverride?.call() ??
                  _security.confirmEmergencyWipe());
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                wiped ? l10n.filesVaultWipeSuccess : l10n.filesVaultWipeFailed,
              ),
            ),
          );
          if (wiped) {
            _pinController.clear();
            _loadGeneration++;
            setState(() {
              _authorized = false;
              _indexState = const _VaultIndexState(
                phase: _VaultIndexPhase.ready,
              );
            });
          }
        },
      ),
    );
  }

  Future<void> _playFile(File vaultFile) async {
    final mediaFilename = vaultFile.uri.pathSegments.last.replaceAll(
      '.enc',
      '',
    );
    if (MediaFileClassifier.classifyPath(mediaFilename) ==
        MediaFileType.unsupported) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.vaultPlaybackFailed),
          ),
        );
      }
      return;
    }
    if (!await _access.requireUnlocked(operation: VaultOperation.play)) return;
    setState(
      () => _busyMessage = AppLocalizations.of(context)!.vaultDecrypting,
    );
    try {
      final tempFile = await VaultService.getTempDecryptedFile(vaultFile);
      if (!mounted || !_access.isUnlocked) {
        if (await tempFile.exists()) await tempFile.delete();
        return;
      }
      setState(() => _busyMessage = null);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/vault/player'),
          builder: (_) => PlayerScreen(
            filePath: tempFile.path,
            title: vaultFile.uri.pathSegments.last.replaceAll('.enc', ''),
            isSensitive: true,
          ),
        ),
      );
      if (await tempFile.exists()) await tempFile.delete();
    } catch (e) {
      if (mounted && _access.isUnlocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.vaultPlaybackFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  Future<void> _restoreFile(File vaultFile) async {
    if (!await _access.requireUnlocked(operation: VaultOperation.restore)) {
      return;
    }
    final store = widget.fileStore ?? downloadFileStore;
    final filename = vaultFile.uri.pathSegments.last.replaceAll('.enc', '');
    final isAudio =
        MediaFileClassifier.classifyPath(filename) == MediaFileType.audio;

    Directory targetDir;
    try {
      targetDir = await store.directory(
        mediaType: isAudio ? DownloadMediaType.audio : DownloadMediaType.video,
      );
    } catch (_) {
      if (mounted && _access.isUnlocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.vaultRestoreFailed),
          ),
        );
      }
      return;
    }

    final destinationExists = File('${targetDir.path}/$filename').existsSync();
    if (destinationExists && mounted) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) {
          final l10n = AppLocalizations.of(dialogCtx)!;
          return AlertDialog(
            title: Text(l10n.vaultRestoreAction),
            content: Text(l10n.vaultRestoreCollisionMessage(filename)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: Text(l10n.actionCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                child: Text(l10n.vaultRestoreAction),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _busyMessage = AppLocalizations.of(context)!.vaultRestoring);
    try {
      final coordinator = widget.mutationCoordinator;
      if (coordinator != null && widget.fileStore == null) {
        await coordinator.restoreFromVault(vaultFile);
      } else {
        await VaultService.restoreToLibrary(vaultFile, fileStore: store);
      }
      await _loadVaultFiles();
      widget.onFileRestored?.call();
      VaultService.onFileRestoredToLibrary?.call();
    } catch (e) {
      if (mounted && _access.isUnlocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.vaultRestoreFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  Future<void> _deleteFile(File vaultFile) async {
    if (!await _access.requireUnlocked(operation: VaultOperation.delete)) {
      return;
    }
    if (!mounted) return;
    final generation = ++_deleteGeneration;
    final l10n = AppLocalizations.of(context)!;
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => VaultDeleteConfirmationDialog(
        title: l10n.actionDeletePermanently,
        message: l10n.vaultDeleteConfirmMsg,
        confirmLabel: l10n.actionDelete,
        cancelLabel: l10n.actionCancel,
        failureMessage: l10n.vaultDeleteFailedProtected,
        retryLabel: l10n.actionRetry,
        onDelete: () async {
          try {
            await (widget.deleteVaultFileOverride?.call(vaultFile) ??
                VaultService.deleteFromVault(vaultFile));
          } catch (_) {
            // Once the screen is disposed or authorization is revoked, do not
            // publish stale dialog state. A committed filesystem deletion is
            // not undone by losing the UI/session that initiated it.
            if (!mounted ||
                !_access.isUnlocked ||
                generation != _deleteGeneration) {
              return;
            }
            rethrow;
          }
        },
      ),
    );
    if (!mounted || generation != _deleteGeneration || deleted != true) return;
    if (!_access.isUnlocked) return;
    // Deletion is committed before the confirmation closes. Any index refresh
    // failure is represented by the existing Vault loading/error/retry state.
    await _loadVaultFiles();
  }

  Widget _buildLockedGate() {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final pinLength = _pinController.text.length;
    const keypadEntries = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];

    return ColoredBox(
      key: const ValueKey('vault-locked-gate'),
      color: VidKitColors.navy,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: _leaveVault,
                color: Colors.white,
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  UiSpacing.section,
                  UiSpacing.compact,
                  UiSpacing.section,
                  UiSpacing.section,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(UiRadius.overlay),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    Text(
                      l10n.vaultLockedTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: UiSpacing.compact),
                    Text(
                      l10n.vaultLockedDescription,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.56),
                      ),
                    ),
                    const SizedBox(height: UiSpacing.content),
                    Semantics(
                      label: l10n.vaultCurrentPinLabel,
                      value: '$pinLength / 4',
                      child: Row(
                        key: const ValueKey('vault-pin-indicators'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          4,
                          (index) => Container(
                            key: ValueKey('vault-pin-dot-$index'),
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: index < pinLength
                                  ? Colors.white
                                  : Colors.transparent,
                              border: Border.all(
                                width: 2,
                                color: Colors.white.withValues(alpha: 0.52),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: UiSpacing.section),
                    IgnorePointer(
                      ignoring: _reauthenticating,
                      child: Opacity(
                        opacity: _reauthenticating ? 0.55 : 1,
                        child: SizedBox(
                          key: const ValueKey('vault-pin-keypad'),
                          width: 224,
                          child: Column(
                            children: [
                              GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: 3,
                                mainAxisSpacing: UiSpacing.related,
                                crossAxisSpacing: UiSpacing.standard,
                                childAspectRatio: 1,
                                children: keypadEntries
                                    .map(
                                      (digit) => _VaultKeypadButton(
                                        key: ValueKey('vault-key-$digit'),
                                        semanticLabel: digit,
                                        onPressed: () => _appendPinDigit(digit),
                                        child: Text(digit),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: UiSpacing.related),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  if (_biometricSupport !=
                                      BiometricSupport.notSupported)
                                    SizedBox.square(
                                      dimension: 64,
                                      child: _VaultKeypadButton(
                                        key: const ValueKey(
                                          'vault-key-biometric',
                                        ),
                                        semanticLabel:
                                            l10n.vaultUseBiometricsAction,
                                        onPressed: _tryBiometricReauthentication,
                                        child: const Icon(Icons.fingerprint),
                                      ),
                                    )
                                  else
                                    const SizedBox.square(dimension: 64),
                                  SizedBox.square(
                                    dimension: 64,
                                    child: _VaultKeypadButton(
                                      key: const ValueKey('vault-key-0'),
                                      semanticLabel: '0',
                                      onPressed: () => _appendPinDigit('0'),
                                      child: const Text('0'),
                                    ),
                                  ),
                                  SizedBox.square(
                                    dimension: 64,
                                    child: _VaultKeypadButton(
                                      key: const ValueKey('vault-key-delete'),
                                      semanticLabel: MaterialLocalizations.of(
                                        context,
                                      ).deleteButtonTooltip,
                                      onPressed: _deletePinDigit,
                                      child: const Icon(Icons.backspace_outlined),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_reauthenticating) ...[
                      const SizedBox(height: UiSpacing.standard),
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaultContent() {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (_loading) {
      return const Center(
        key: ValueKey('vault-index-loading'),
        child: CircularProgressIndicator(),
      );
    }
    if (_hasLoadError) {
      return Center(
        key: const ValueKey('vault-index-error'),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: UiSpacing.standard),
              Text(
                l10n.vaultIndexLoadFailed,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: UiSpacing.standard),
              FilledButton.icon(
                key: const ValueKey('vault-index-retry'),
                onPressed: _loading ? null : _loadVaultFiles,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.playerRetry),
              ),
            ],
          ),
        ),
      );
    }
    if (_vaultFiles.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(UiSpacing.section),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_open_rounded,
                size: 64,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: UiSpacing.standard),
              Text(
                l10n.vaultEmpty,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: UiSpacing.compact),
              Text(
                l10n.vaultEmptySub,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: UiSpacing.standard),
              FilledButton.icon(
                key: const ValueKey('vault-empty-library'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.folder_open_outlined),
                label: Text(l10n.navFiles),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            UiSpacing.content,
            UiSpacing.standard,
            UiSpacing.content,
            0,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: VidKitColors.success,
              ),
              const SizedBox(width: UiSpacing.compact),
              Expanded(
                child: Text(
                  l10n.vaultFilesProtected(_vaultFiles.length),
                  key: const ValueKey('vault-protected-status'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: VidKitColors.success,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(UiSpacing.content),
            itemCount: _vaultFiles.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final file = _vaultFiles[index];
              final size = file.statSync().size / 1024 / 1024;
              final filename = file.uri.pathSegments.last;
              final mediaFilename = filename.replaceAll('.enc', '');
              final mediaType = MediaFileClassifier.classifyPath(mediaFilename);
              return Card(
                key: ValueKey('vault-file-$index'),
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: UiSpacing.standard,
                    vertical: UiSpacing.related,
                  ),
                  child: Row(
                    children: [
                      VideoThumbnailWidget(
                        videoPath: file.path,
                        isAudio: mediaType == MediaFileType.audio,
                      ),
                      const SizedBox(width: UiSpacing.standard),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mediaFilename,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${size.toStringAsFixed(1)} MB',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: l10n.vaultFileOptions(mediaFilename),
                        icon: const Icon(Icons.more_vert),
                        onSelected: (value) {
                          if (value == 'play') _playFile(file);
                          if (value == 'restore') _restoreFile(file);
                          if (value == 'delete') _deleteFile(file);
                        },
                        itemBuilder: (_) => [
                          if (mediaType != MediaFileType.unsupported)
                            PopupMenuItem(
                              value: 'play',
                              child: Text(l10n.vaultPlaySecureAction),
                            ),
                          PopupMenuItem(
                            value: 'restore',
                            child: Text(l10n.vaultRestoreAction),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              l10n.actionDeletePermanently,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    if (!_authorized) {
      return Scaffold(
        backgroundColor: VidKitColors.navy,
        body: _buildLockedGate(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.vaultTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: l10n.vaultSettingsTooltip,
            onPressed: () async {
              if (!await _access.authenticateForOperation(
                context,
                operation: VaultOperation.changePin,
                title: l10n.vaultSettingsAuthenticationTitle,
                routeName: '/vault/settings-auth',
              )) {
                return;
              }
              if (context.mounted) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: '/vault/settings'),
                    builder: (_) => const VaultSettingsScreen(),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildVaultContent(),
          if (_busyMessage != null)
            ColoredBox(
              color: colors.scrim.withValues(alpha: 0.54),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(UiSpacing.section),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: UiSpacing.standard),
                        Text(_busyMessage!),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VaultKeypadButton extends StatelessWidget {
  const _VaultKeypadButton({
    required this.semanticLabel,
    required this.onPressed,
    required this.child,
    super.key,
  });

  final String semanticLabel;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.white.withValues(alpha: 0.06),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Center(
            child: IconTheme(
              data: const IconThemeData(color: Colors.white, size: 22),
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                  color: Colors.white,
                  fontFamily: 'Sora',
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
