import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

export 'package:video_downloader_app/services/vault_service.dart'
    show VaultOperation;

enum VaultPinAuthentication { real, decoy, invalid, lockedOut, revoked, error }

enum VaultBiometricAuthentication {
  authenticated,
  disabled,
  unavailable,
  cancelled,
  revoked,
  busy,
  error,
}

enum VaultSetupStatus {
  completed,
  notConfigured,
  configuredNeedsUnlock,
  storageUnavailable,
}

class VaultSetupResult {
  const VaultSetupResult({
    required this.status,
    this.authentication,
  });

  final VaultSetupStatus status;
  final VaultPinAuthentication? authentication;
}

enum VaultContinuation { openVault, moveSelectedFile }

class VaultAccessIntent {
  const VaultAccessIntent({required this.operation, this.file});

  final VaultContinuation operation;
  final File? file;
}

class VaultAccessController extends ChangeNotifier {
  VaultAccessController._() {
    _security.setAutoLockCallback(lock);
    VaultService.configureAuthorization(
      guard: requireUnlocked,
      currentEpoch: () => _epoch,
      isEpochAuthorized: isEpochAuthorized,
    );
  }

  static final VaultAccessController instance = VaultAccessController._();

  final VaultSecurityService _security = VaultSecurityService.instance;
  DateTime? _lastAuthentication;
  int _epoch = 0;
  bool _lifecycleSuspended = false;
  bool _concealed = false;
  bool _vaultVisible = false;
  int _authenticationSurfaceCount = 0;
  final Map<int, int> _authenticationAttempts = {};
  final Map<int, int> _biometricAttempts = {};
  VaultAccessIntent? _pendingIntent;
  bool _settingUp = false;

  static const _changePinAuthenticationWindow = Duration(minutes: 1);

  @visibleForTesting
  static DateTime Function()? nowOverride;

  @visibleForTesting
  static void resetClockForTesting() {
    nowOverride = null;
  }

  bool get isUnlocked => _security.isVaultUnlocked;
  bool get isConcealed => _concealed;
  bool get isBiometricPromptActive => _biometricAttempts.containsKey(_epoch);
  bool get hasSensitiveSurface =>
      _vaultVisible || _authenticationSurfaceCount > 0;

  VaultAccessIntent? get pendingIntent => _pendingIntent;

  void setPendingIntent(VaultAccessIntent intent) {
    _pendingIntent = intent;
  }

  VaultAccessIntent? takePendingIntent() {
    final intent = _pendingIntent;
    _pendingIntent = null;
    return intent;
  }

  void clearPendingIntent() {
    _pendingIntent = null;
  }

  bool isEpochAuthorized(int epoch) {
    return isUnlocked && !_lifecycleSuspended && epoch == _epoch;
  }

  Future<bool> requireUnlocked({required VaultOperation operation}) async {
    if (!isEpochAuthorized(_epoch)) return false;
    if (operation == VaultOperation.changePin && !_hasFreshAuthentication) {
      return false;
    }
    _security.updateActivity();
    return true;
  }

  bool get _hasFreshAuthentication {
    final lastAuthentication = _lastAuthentication;
    return lastAuthentication != null &&
        _now.difference(lastAuthentication) <=
            _changePinAuthenticationWindow;
  }

  DateTime get _now => nowOverride?.call() ?? DateTime.now();

  void handleLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      final wasSuspended = _lifecycleSuspended;
      _lifecycleSuspended = true;
      _concealed = true;
      final isExpectedBiometricPrompt =
          state == AppLifecycleState.inactive &&
          _biometricAttempts.containsKey(_epoch);
      if (!isExpectedBiometricPrompt) {
        if (!_revoke() && !wasSuspended) notifyListeners();
      } else if (!wasSuspended) {
        notifyListeners();
      }
      return;
    }

    if (!_lifecycleSuspended) return;
    if (state == AppLifecycleState.resumed) {
      _lifecycleSuspended = false;
      _concealed = false;
      notifyListeners();
    }
  }

  void enterVault() {
    _vaultVisible = true;
  }

  void leaveVault() {
    _vaultVisible = false;
    if (!_lifecycleSuspended) _concealed = false;
    notifyListeners();
  }

  void beginAuthenticationSurface() {
    _authenticationSurfaceCount++;
  }

  void endAuthenticationSurface() {
    if (_authenticationSurfaceCount > 0) _authenticationSurfaceCount--;
  }

  static VoidCallback? onVaultLockedOrRevoked;

  void lock() {
    _revoke();
  }

  bool _revoke() {
    if (!isUnlocked && !_authenticationAttempts.containsKey(_epoch)) {
      return false;
    }
    _epoch++;
    _lastAuthentication = null;
    _security.lockVault();
    onVaultLockedOrRevoked?.call();
    unawaited(
      VaultService.clearTemporaryPlaintextFiles().catchError((Object error, StackTrace stack) {
        debugPrint('Failed to clear Vault plaintext files: $error');
      }),
    );
    notifyListeners();
    return true;
  }

  int _beginAuthenticationAttempt({required bool biometric}) {
    final attemptEpoch = _epoch;
    _authenticationAttempts.update(
      attemptEpoch,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    if (biometric) {
      _biometricAttempts.update(
        attemptEpoch,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    return attemptEpoch;
  }

  void _endAuthenticationAttempt(int attemptEpoch, {required bool biometric}) {
    _decrementAttemptCount(_authenticationAttempts, attemptEpoch);
    if (biometric) _decrementAttemptCount(_biometricAttempts, attemptEpoch);
  }

  void _decrementAttemptCount(Map<int, int> attempts, int epoch) {
    final count = attempts[epoch];
    if (count == null) return;
    if (count == 1) {
      attempts.remove(epoch);
    } else {
      attempts[epoch] = count - 1;
    }
  }

  bool _canCommitAuthentication(int attemptEpoch) {
    return attemptEpoch == _epoch && !_lifecycleSuspended;
  }

  Future<VaultBiometricAuthentication> reauthenticateDetailed() async {
    try {
      await _security.ensureInitialized();
    } catch (e) {
      debugPrint(
        'Vault security initialization error in reauthenticateDetailed: $e',
      );
      return VaultBiometricAuthentication.error;
    }
    if (!_security.isBiometricEnabled) {
      return VaultBiometricAuthentication.disabled;
    }
    if (_lifecycleSuspended) {
      return VaultBiometricAuthentication.revoked;
    }
    if (_authenticationAttempts.containsKey(_epoch)) {
      return VaultBiometricAuthentication.busy;
    }
    final attemptEpoch = _beginAuthenticationAttempt(biometric: true);
    try {
      final verification = await _security.verifyBiometricsDetailed();
      switch (verification) {
        case VaultBiometricVerification.cancelled:
          return VaultBiometricAuthentication.cancelled;
        case VaultBiometricVerification.unavailable:
          return VaultBiometricAuthentication.unavailable;
        case VaultBiometricVerification.error:
          return VaultBiometricAuthentication.error;
        case VaultBiometricVerification.authenticated:
          break;
      }
      if (!_canCommitAuthentication(attemptEpoch)) {
        _revoke();
        return VaultBiometricAuthentication.revoked;
      }

      try {
        if (!await _security.acceptSuccessfulAuthentication(
          canCommit: () => _canCommitAuthentication(attemptEpoch),
        )) {
          return VaultBiometricAuthentication.revoked;
        }
      } catch (e) {
        debugPrint('Vault security error accepting biometric authentication: $e');
        return VaultBiometricAuthentication.error;
      }
      _lastAuthentication = _now;
      _concealed = false;
      notifyListeners();
      return VaultBiometricAuthentication.authenticated;
    } finally {
      _endAuthenticationAttempt(attemptEpoch, biometric: true);
    }
  }

  /// Compatibility wrapper for Flow 010 settings callers.
  Future<bool> reauthenticate() async =>
      await reauthenticateDetailed() ==
      VaultBiometricAuthentication.authenticated;

  /// Performs biometric authentication for enabling the setting itself.
  ///
  /// This intentionally does not require the persisted enabled flag, but it
  /// uses the same lifecycle epoch, single-flight and persistence-before-memory
  /// boundaries as normal Vault reauthentication.
  Future<VaultBiometricAuthentication>
      authenticateBiometricForEnrollment() async {
    try {
      await _security.ensureInitialized();
    } catch (e) {
      debugPrint(
        'Vault security initialization error in biometric enrollment: $e',
      );
      return VaultBiometricAuthentication.error;
    }
    if (_lifecycleSuspended) return VaultBiometricAuthentication.revoked;
    if (_authenticationAttempts.containsKey(_epoch)) {
      return VaultBiometricAuthentication.busy;
    }

    // Establish ownership before any platform/support await. local_auth may
    // cause an expected inactive lifecycle transition while prompting.
    final attemptEpoch = _beginAuthenticationAttempt(biometric: true);
    try {
      final verification = await _security.verifyBiometricsDetailed();
      switch (verification) {
        case VaultBiometricVerification.cancelled:
          return VaultBiometricAuthentication.cancelled;
        case VaultBiometricVerification.unavailable:
          return VaultBiometricAuthentication.unavailable;
        case VaultBiometricVerification.error:
          return VaultBiometricAuthentication.error;
        case VaultBiometricVerification.authenticated:
          break;
      }
      if (!_canCommitAuthentication(attemptEpoch)) {
        _revoke();
        return VaultBiometricAuthentication.revoked;
      }
      try {
        if (!await _security.acceptSuccessfulAuthentication(
          canCommit: () => _canCommitAuthentication(attemptEpoch),
        )) {
          return VaultBiometricAuthentication.revoked;
        }
      } catch (e) {
        debugPrint(
          'Vault security error accepting biometric enrollment: $e',
        );
        return VaultBiometricAuthentication.error;
      }
      _lastAuthentication = _now;
      _concealed = false;
      notifyListeners();
      return VaultBiometricAuthentication.authenticated;
    } finally {
      _endAuthenticationAttempt(attemptEpoch, biometric: true);
    }
  }

  Future<VaultPinAuthentication> authenticatePin(
    String pin, {
    bool allowDuringLockout = false,
  }) async {
    try {
      await _security.ensureInitialized();
    } catch (e) {
      debugPrint('Vault security initialization error in authenticatePin: $e');
      return VaultPinAuthentication.error;
    }
    if (_lifecycleSuspended) return VaultPinAuthentication.revoked;
    if (_authenticationAttempts.containsKey(_epoch)) {
      return VaultPinAuthentication.revoked;
    }
    if (_security.isInLockout && !allowDuringLockout) {
      return VaultPinAuthentication.lockedOut;
    }

    final attemptEpoch = _beginAuthenticationAttempt(biometric: false);
    try {
      final match = await _security.verifyPinMatch(pin);
      if (!_canCommitAuthentication(attemptEpoch)) {
        return VaultPinAuthentication.revoked;
      }

      switch (match) {
        case VaultPinMatch.real:
          try {
            if (!await _security.acceptSuccessfulAuthentication(
              canCommit: () => _canCommitAuthentication(attemptEpoch),
            )) {
              return VaultPinAuthentication.revoked;
            }
          } catch (e) {
            debugPrint('Vault security error accepting authentication: $e');
            return VaultPinAuthentication.error;
          }
          _lastAuthentication = _now;
          _concealed = false;
          notifyListeners();
          return VaultPinAuthentication.real;
        case VaultPinMatch.decoy:
          lock();
          try {
            await _security.recordDecoyAuthentication();
          } catch (e) {
            debugPrint('Vault security error recording decoy authentication: $e');
            return VaultPinAuthentication.error;
          }
          return VaultPinAuthentication.decoy;
        case VaultPinMatch.none:
          try {
            await _security.recordFailedAuthentication();
          } catch (e) {
            debugPrint('Vault security error recording failed authentication: $e');
            // Persistence failed — the attempt count was not durably committed.
            // Return error so the caller does not treat this as an ordinary invalid PIN.
            return VaultPinAuthentication.error;
          }
          return VaultPinAuthentication.invalid;
      }
    } finally {
      _endAuthenticationAttempt(attemptEpoch, biometric: false);
    }
  }

  Future<bool> authenticateWithPin(
    String pin, {
    bool allowDuringLockout = false,
  }) async {
    return await authenticatePin(pin, allowDuringLockout: allowDuringLockout) ==
        VaultPinAuthentication.real;
  }

  /// Creates the first credential set and performs the initial real-PIN
  /// authentication. The pending continuation is intentionally untouched until
  /// the caller receives [VaultSetupStatus.completed].
  Future<VaultSetupResult> setupVault({
    required String primaryPin,
    String? decoyPin,
  }) async {
    if (_settingUp || _lifecycleSuspended ||
        _authenticationAttempts.containsKey(_epoch)) {
      return const VaultSetupResult(status: VaultSetupStatus.storageUnavailable);
    }
    _settingUp = true;
    final setupEpoch = _beginAuthenticationAttempt(biometric: false);
    var ownsSetupAttempt = true;
    try {
    try {
      await _security.ensureInitialized();
    } catch (e) {
      debugPrint('Vault security initialization error in setupVault: $e');
      return const VaultSetupResult(status: VaultSetupStatus.storageUnavailable);
    }

    try {
      await VaultService.initializeCredentials(
        primaryPin: primaryPin,
        decoyPin: decoyPin,
      );
    } catch (e) {
      debugPrint('Vault credential setup failed: $e');
      return _reconcileSetupFailure();
    }

    if (!_canCommitAuthentication(setupEpoch)) {
      return _reconcileSetupFailure();
    }
    // Hand the still-current session to PIN authentication without an await.
    _endAuthenticationAttempt(setupEpoch, biometric: false);
    ownsSetupAttempt = false;

    final authentication = await authenticatePin(primaryPin);
    if (authentication == VaultPinAuthentication.real) {
      return const VaultSetupResult(status: VaultSetupStatus.completed);
    }

    final reconciled = await _reconcileSetupFailure();
    return VaultSetupResult(
      status: reconciled.status,
      authentication: authentication,
    );
    } finally {
      if (ownsSetupAttempt) {
        _endAuthenticationAttempt(setupEpoch, biometric: false);
      }
      _settingUp = false;
    }
  }

  Future<VaultSetupResult> _reconcileSetupFailure() async {
    try {
      final hasPin = await VaultService.hasPin();
      return VaultSetupResult(
        status: hasPin
            ? VaultSetupStatus.configuredNeedsUnlock
            : VaultSetupStatus.notConfigured,
      );
    } catch (e) {
      debugPrint('Vault PIN presence reconciliation failed: $e');
      return const VaultSetupResult(status: VaultSetupStatus.storageUnavailable);
    }
  }

  Future<bool> authenticateForOperation(
    BuildContext context, {
    required VaultOperation operation,
    bool allowDuringLockout = false,
    String? title,
    String routeName = '/vault/auth',
  }) async {
    try {
      await _security.ensureInitialized();
    } catch (e) {
      debugPrint('Vault security initialization error in authenticateForOperation: $e');
      return false;
    }
    if (await requireUnlocked(operation: operation)) return true;
    if (!await VaultService.hasPin()) return false;
    if (await reauthenticate()) {
      return await requireUnlocked(operation: operation);
    }
    if (!context.mounted) return false;

    final pinController = TextEditingController();
    final l10n = AppLocalizations.of(context)!;
    var isAuthenticating = false;
    String? errorMessage;
    beginAuthenticationSurface();
    try {
      return await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            routeSettings: RouteSettings(name: routeName),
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
                    result = await authenticatePin(
                      pinController.text.trim(),
                      allowDuringLockout: allowDuringLockout,
                    );
                  } catch (_) {
                    result = VaultPinAuthentication.error;
                  }
                  if (!dialogContext.mounted) return;
                  pinController.clear();
                  setDialogState(() => isAuthenticating = false);
                  switch (result) {
                    case VaultPinAuthentication.real:
                      Navigator.of(dialogContext).pop(true);
                    case VaultPinAuthentication.decoy:
                    case VaultPinAuthentication.invalid:
                      setDialogState(
                        () => errorMessage = l10n.filesVaultWrongPin(
                          _security.remainingAttempts,
                        ),
                      );
                    case VaultPinAuthentication.lockedOut:
                      setDialogState(
                        () => errorMessage = l10n.filesVaultLocked(
                          _security.lockoutSecondsRemaining,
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
                    title: Text(title ?? l10n.vaultAuthenticationTitle),
                    content: TextField(
                      controller: pinController,
                      enabled: !isAuthenticating,
                      autofocus: true,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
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
                            : () => Navigator.of(dialogContext).pop(false),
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
          ) ??
          false;
    } finally {
      endAuthenticationSurface();
      pinController.dispose();
    }
  }
}
