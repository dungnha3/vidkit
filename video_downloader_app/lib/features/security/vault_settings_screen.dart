import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/widgets/vault_emergency_wipe_dialog.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/flat_ui.dart';

class VaultSettingsScreen extends StatefulWidget {
  const VaultSettingsScreen({
    super.key,
    this.requireUnlockedOverride,
    this.authenticatePinOverride,
    this.authenticateBiometricOverride,
    this.authenticateBiometricForEnrollmentOverride,
    this.checkBiometricSupportOverride,
    this.setBiometricEnabledOverride,
    this.setPrimaryPinOverride,
    this.setDecoyPinOverride,
    this.confirmEmergencyWipeOverride,
  });

  @visibleForTesting
  final Future<bool> Function({required VaultOperation operation})?
  requireUnlockedOverride;

  @visibleForTesting
  final Future<VaultPinAuthentication> Function(
    String pin, {
    bool allowDuringLockout,
  })? authenticatePinOverride;

  @visibleForTesting
  final Future<VaultBiometricAuthentication> Function()?
  authenticateBiometricOverride;

  @visibleForTesting
  final Future<VaultBiometricAuthentication> Function()?
  authenticateBiometricForEnrollmentOverride;

  @visibleForTesting
  final Future<BiometricSupport> Function()? checkBiometricSupportOverride;

  @visibleForTesting
  final Future<void> Function(bool enabled)? setBiometricEnabledOverride;

  @visibleForTesting
  final Future<void> Function(String pin)? setPrimaryPinOverride;

  @visibleForTesting
  final Future<void> Function(String pin)? setDecoyPinOverride;

  @visibleForTesting
  final Future<bool> Function()? confirmEmergencyWipeOverride;

  @override
  State<VaultSettingsScreen> createState() => _VaultSettingsScreenState();
}

class _VaultSettingsScreenState extends State<VaultSettingsScreen> {
  final _access = VaultAccessController.instance;
  final _gatePinController = TextEditingController();
  final _securityService = VaultSecurityService.instance;
  bool _biometricEnabled = false;
  bool _authorized = false;
  bool _gateAuthenticating = false;
  String? _gateError;
  bool _biometricSupportLoading = true;
  BiometricSupport _biometricSupport = BiometricSupport.notSupported;
  bool _biometricUpdating = false;
  bool _credentialUpdating = false;
  int _operationGeneration = 0;

  @override
  void initState() {
    super.initState();
    _access.addListener(_onAccessChanged);
    _authorized = _access.isUnlocked;
    _biometricEnabled = _securityService.isBiometricEnabled;
    _refreshBiometricSupport();
  }

  @override
  void dispose() {
    _operationGeneration++;
    _access.removeListener(_onAccessChanged);
    if (_gateAuthenticating || _biometricUpdating || _credentialUpdating) {
      _access.lock();
    }
    _gatePinController.dispose();
    super.dispose();
  }

  void _onAccessChanged() {
    if (!_access.isUnlocked) _operationGeneration++;
    if (mounted) setState(() => _authorized = _access.isUnlocked);
  }

  Future<bool> _requireChangePinAccess() {
    return widget.requireUnlockedOverride?.call(
          operation: VaultOperation.changePin,
        ) ??
        _access.requireUnlocked(operation: VaultOperation.changePin);
  }

  Future<VaultPinAuthentication> _authenticatePin(
    String pin, {
    bool allowDuringLockout = false,
  }) {
    return widget.authenticatePinOverride?.call(
          pin,
          allowDuringLockout: allowDuringLockout,
        ) ??
        _access.authenticatePin(
          pin,
          allowDuringLockout: allowDuringLockout,
        );
  }

  Future<void> _unlockGate() async {
    if (_gateAuthenticating) return;
    setState(() {
      _gateAuthenticating = true;
      _gateError = null;
    });
    VaultPinAuthentication result;
    try {
      result = await _authenticatePin(_gatePinController.text.trim());
    } catch (_) {
      result = VaultPinAuthentication.error;
    } finally {
      if (mounted) setState(() => _gateAuthenticating = false);
    }
    if (!mounted) return;
    _gatePinController.clear();
    final l10n = AppLocalizations.of(context)!;
    switch (result) {
      case VaultPinAuthentication.real:
        setState(() {
          _authorized = _access.isUnlocked ||
              widget.authenticatePinOverride != null;
          _gateError = null;
        });
      case VaultPinAuthentication.decoy:
        setState(() => _gateError = l10n.filesVaultWrongPin(
              _securityService.remainingAttempts,
            ));
      case VaultPinAuthentication.lockedOut:
        setState(() => _gateError = l10n.filesVaultLocked(
              _securityService.lockoutSecondsRemaining,
            ));
      case VaultPinAuthentication.invalid:
        setState(() => _gateError = l10n.filesVaultWrongPin(
              _securityService.remainingAttempts,
            ));
        if (_securityService.shouldOfferEmergencyWipe) {
          await _showEmergencyWipe();
        }
      case VaultPinAuthentication.revoked:
        setState(() => _gateError = l10n.filesVaultSecurityUnavailable);
      case VaultPinAuthentication.error:
        setState(() => _gateError = l10n.filesVaultSecurityUnavailable);
    }
  }

  Future<bool> _requireFreshAuthentication() async {
    if (await _requireChangePinAccess()) return true;
    if (!mounted) return false;

    VaultBiometricAuthentication biometricResult;
    try {
      biometricResult = await (widget.authenticateBiometricOverride?.call() ??
          _access.reauthenticateDetailed());
    } catch (_) {
      biometricResult = VaultBiometricAuthentication.error;
    }
    if (biometricResult == VaultBiometricAuthentication.authenticated &&
        await _requireChangePinAccess()) {
      return true;
    }
    if (!mounted) return false;

    final currentPin = TextEditingController();
    final l10n = AppLocalizations.of(context)!;
    var isAuthenticating = false;
    String? errorMessage;
    final authenticated = await showDialog<VaultPinAuthentication>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> authenticate() async {
            if (isAuthenticating) return;
            setDialogState(() {
              isAuthenticating = true;
              errorMessage = null;
            });
            VaultPinAuthentication result;
            try {
              result = await _authenticatePin(currentPin.text.trim());
            } catch (_) {
              result = VaultPinAuthentication.error;
            }
            if (!dialogContext.mounted) return;
            setDialogState(() => isAuthenticating = false);
            switch (result) {
              case VaultPinAuthentication.real:
                Navigator.of(dialogContext).pop(result);
              case VaultPinAuthentication.decoy:
              case VaultPinAuthentication.invalid:
                setDialogState(
                  () => errorMessage = l10n.filesVaultWrongPin(
                    _securityService.remainingAttempts,
                  ),
                );
              case VaultPinAuthentication.lockedOut:
                setDialogState(
                  () => errorMessage = l10n.filesVaultLocked(
                    _securityService.lockoutSecondsRemaining,
                  ),
                );
              case VaultPinAuthentication.revoked:
              case VaultPinAuthentication.error:
                setDialogState(
                  () => errorMessage = l10n.filesVaultSecurityUnavailable,
                );
            }
          }

          return PopScope(
            canPop: !isAuthenticating,
            child: AlertDialog(
              scrollable: true,
              title: Text(l10n.vaultAuthenticatePinChangeTitle),
              content: TextField(
                controller: currentPin,
                enabled: !isAuthenticating,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 4,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: l10n.vaultCurrentPinLabel,
                  errorText: errorMessage,
                ),
                onChanged: (_) {
                  if (errorMessage != null) {
                    setDialogState(() => errorMessage = null);
                  }
                },
                onSubmitted: (_) => authenticate(),
              ),
              actions: [
                TextButton(
                  onPressed: isAuthenticating
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.actionCancel),
                ),
                FilledButton(
                  onPressed: isAuthenticating ? null : authenticate,
                  child: isAuthenticating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.vaultAuthenticateAction),
                ),
              ],
            ),
          );
        },
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => currentPin.dispose());
    if (authenticated != VaultPinAuthentication.real) return false;
    return await _requireChangePinAccess();
  }

  Future<void> _changePin(bool isDecoy) async {
    if (_credentialUpdating) return;
    _credentialUpdating = true;
    try {
    if (!await _requireFreshAuthentication()) return;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final pinCtrl = TextEditingController();
    final title = isDecoy
        ? l10n.vaultSetDecoyPinTitle
        : l10n.vaultChangePrimaryPinTitle;
    final hint = isDecoy
        ? l10n.vaultNewDecoyPinHint
        : l10n.vaultNewPrimaryPinHint;
    final description = isDecoy
        ? l10n.vaultDecoyPinDescription
        : l10n.vaultPrimaryPinDescription;
    var isSaving = false;
    String? errorMessage;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          Future<void> save() async {
            if (isSaving) return;
            final pin = pinCtrl.text.trim();
            if (!VaultService.isValidPin(pin)) {
              setDialogState(() {
                errorMessage = l10n.filesVaultPinLengthError;
              });
              return;
            }
            setDialogState(() {
              isSaving = true;
              errorMessage = null;
            });
            try {
              if (isDecoy) {
                await (widget.setDecoyPinOverride?.call(pin) ??
                    VaultService.setDecoyPin(pin));
              } else {
                await (widget.setPrimaryPinOverride?.call(pin) ??
                    VaultService.setPin(pin));
              }
              if (!dialogCtx.mounted) return;
              Navigator.of(dialogCtx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.vaultPinUpdated)));
            } on ArgumentError {
              if (dialogCtx.mounted) {
                setDialogState(() {
                  errorMessage = isDecoy
                      ? l10n.filesVaultDecoyPinMatchError
                      : l10n.vaultPrimaryDecoyMatchError;
                });
              }
            } catch (_) {
              if (dialogCtx.mounted) {
                setDialogState(
                  () => errorMessage = l10n.vaultCredentialUpdateFailed,
                );
              }
            } finally {
              if (dialogCtx.mounted) {
                setDialogState(() => isSaving = false);
              }
            }
          }

          return PopScope(
            canPop: !isSaving,
            child: AlertDialog(
              scrollable: true,
              title: Text(title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(description),
                  const SizedBox(height: UiSpacing.standard),
                  TextField(
                    controller: pinCtrl,
                    enabled: !isSaving,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 4,
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(letterSpacing: 12),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      counterText: '',
                      labelText: hint,
                      errorText: errorMessage,
                    ),
                    onChanged: (_) {
                      if (errorMessage != null) {
                        setDialogState(() => errorMessage = null);
                      }
                    },
                    onSubmitted: (_) => save(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogCtx).pop(),
                  child: Text(l10n.actionCancel),
                ),
                FilledButton(
                  onPressed: isSaving ? null : save,
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.actionSave),
                ),
              ],
            ),
          );
        },
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => pinCtrl.dispose());
    } finally {
      _credentialUpdating = false;
    }
  }

  Future<void> _showEmergencyWipe() async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => VaultEmergencyWipeDialog(
        onCancel: () => Navigator.of(dialogContext).pop(),
        onConfirm: () async {
          Navigator.of(dialogContext).pop();
          final authenticated = await _access.authenticateForOperation(
            context,
            operation: VaultOperation.delete,
            allowDuringLockout: true,
            title: l10n.filesVaultWipeAuthTitle,
            routeName: '/vault/settings-wipe-auth',
          );
          if (!authenticated || !mounted) return;
          final wiped = await (widget.confirmEmergencyWipeOverride?.call() ??
              _securityService.confirmEmergencyWipe());
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                wiped ? l10n.filesVaultWipeSuccess : l10n.filesVaultWipeFailed,
              ),
            ),
          );
          if (wiped) {
            setState(() {
              _authorized = false;
              _gateError = null;
            });
          }
        },
      ),
    );
  }

  Future<void> _refreshBiometricSupport() async {
    BiometricSupport support;
    try {
      support = await (widget.checkBiometricSupportOverride?.call() ??
          _securityService.checkBiometricSupport());
    } catch (_) {
      support = BiometricSupport.notSupported;
    }
    if (!mounted) return;
    setState(() {
      _biometricSupport = support;
      _biometricSupportLoading = false;
    });
  }

  Future<void> _toggleBiometric(bool enabled) async {
    if (_biometricUpdating) return;
    final generation = _operationGeneration;
    bool canCommit() => mounted && generation == _operationGeneration &&
        _access.isUnlocked;
    setState(() => _biometricUpdating = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      if (enabled) {
        final result = await (widget
                .authenticateBiometricForEnrollmentOverride
                ?.call() ??
            _access.authenticateBiometricForEnrollment());
        if (result != VaultBiometricAuthentication.authenticated) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  result == VaultBiometricAuthentication.cancelled
                      ? l10n.vaultBiometricEnableCancelled
                      : result == VaultBiometricAuthentication.unavailable
                      ? l10n.vaultBiometricSupportUnavailable
                      : l10n.vaultBiometricEnableFailed,
                ),
              ),
            );
          }
          return;
        }
      }
      if (!canCommit()) return;
      await (widget.setBiometricEnabledOverride?.call(enabled) ??
          _securityService.setBiometricEnabled(enabled, canCommit: canCommit));
      if (!canCommit()) return;
      setState(() => _biometricEnabled = _securityService.isBiometricEnabled);
    } catch (_) {
      if (mounted && canCommit()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.vaultBiometricEnableFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _biometricUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    if (!_authorized) {
      return Scaffold(
        backgroundColor: VidKitColors.navy,
        body: ColoredBox(
          key: const ValueKey('vault-settings-locked-gate'),
          color: VidKitColors.navy,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(UiSpacing.section),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(UiRadius.overlay),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    Text(
                      l10n.vaultSettingsLockedTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: UiSpacing.standard),
                    Container(
                      key: const ValueKey('vault-settings-pin-card'),
                      constraints: const BoxConstraints(maxWidth: 320),
                      padding: const EdgeInsets.all(UiSpacing.standard),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(UiRadius.overlay),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _gatePinController,
                            enabled: !_gateAuthenticating,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  letterSpacing: 12,
                                ),
                            decoration: InputDecoration(
                              counterText: '',
                              labelText: l10n.vaultCurrentPinLabel,
                              labelStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.62),
                              ),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.06),
                              errorText: _gateError,
                            ),
                            onSubmitted: (_) => _unlockGate(),
                          ),
                          const SizedBox(height: UiSpacing.related),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _gateAuthenticating ? null : _unlockGate,
                              child: _gateAuthenticating
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(l10n.vaultUnlockAction),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: UiSpacing.compact),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.vaultLeaveSettingsAction),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.vaultSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: UiSpacing.section),
        children: [
          FlatLabel(text: l10n.vaultPinManagementSection),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiSpacing.content),
            child: Card(
              child: Column(
                children: [
                  FlatSetting(
                    icon: Icons.password,
                    iconColor: colors.primary,
                    label: l10n.vaultChangePrimaryPinTitle,
                    subtitle: l10n.vaultChangePrimaryPinSubtitle,
                    right: const Icon(Icons.chevron_right),
                    onTap: () => _changePin(false),
                  ),
                  Divider(
                    height: 1,
                    indent: UiSpacing.section,
                    endIndent: UiSpacing.section,
                  ),
                  FlatSetting(
                    icon: Icons.masks,
                    iconColor: colors.tertiary,
                    label: l10n.vaultSetDecoyPinTitle,
                    subtitle: l10n.vaultSetDecoyPinSubtitle,
                    right: const Icon(Icons.chevron_right),
                    onTap: () => _changePin(true),
                  ),
                ],
              ),
            ),
          ),
          FlatLabel(text: l10n.vaultBiometricsSection),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiSpacing.content),
            child: Card(
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: UiSpacing.standard,
                ),
                secondary: Icon(Icons.fingerprint, color: colors.primary),
                title: Text(l10n.vaultBiometricUnlockTitle),
                value: _biometricEnabled,
                subtitle: _biometricSupportLoading
                    ? Text(l10n.vaultBiometricChecking)
                    : _biometricSupport == BiometricSupport.notSupported &&
                          !_biometricEnabled
                    ? Text(l10n.vaultBiometricSupportUnavailable)
                    : null,
                onChanged: _biometricSupportLoading ||
                        _biometricUpdating ||
                        (_biometricSupport == BiometricSupport.notSupported &&
                            !_biometricEnabled)
                    ? null
                    : _toggleBiometric,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
