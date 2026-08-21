import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

export 'package:video_downloader_app/services/vault_service.dart'
    show VaultOperation;

enum VaultPinAuthentication { real, decoy, invalid, lockedOut, revoked }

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

  static const _changePinAuthenticationWindow = Duration(minutes: 1);

  bool get isUnlocked => _security.isVaultUnlocked;
  bool get isConcealed => _concealed;
  bool get isBiometricPromptActive => _biometricAttempts.containsKey(_epoch);
  bool get hasSensitiveSurface =>
      _vaultVisible || _authenticationSurfaceCount > 0;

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
        DateTime.now().difference(lastAuthentication) <=
            _changePinAuthenticationWindow;
  }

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
    unawaited(
      VaultService.clearTemporaryPlaintextFiles().catchError((error, stack) {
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

  Future<bool> reauthenticate() async {
    if (!_security.isBiometricEnabled ||
        _lifecycleSuspended ||
        _authenticationAttempts.containsKey(_epoch)) {
      return false;
    }
    final attemptEpoch = _beginAuthenticationAttempt(biometric: true);
    try {
      final authenticated = await _security.verifyBiometrics();
      if (!authenticated) {
        // Cancellation, unavailable hardware, and platform failures are not
        // incorrect PIN attempts and must not advance the Vault lockout.
        return false;
      }
      if (!_canCommitAuthentication(attemptEpoch)) {
        _revoke();
        return false;
      }

      _security.acceptSuccessfulAuthentication();
      _lastAuthentication = DateTime.now();
      _concealed = false;
      notifyListeners();
      return true;
    } finally {
      _endAuthenticationAttempt(attemptEpoch, biometric: true);
    }
  }

  Future<VaultPinAuthentication> authenticatePin(
    String pin, {
    bool allowDuringLockout = false,
  }) async {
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
          _security.acceptSuccessfulAuthentication();
          _lastAuthentication = DateTime.now();
          _concealed = false;
          notifyListeners();
          return VaultPinAuthentication.real;
        case VaultPinMatch.decoy:
          // Revoke first so the Fake Vault can never inherit a real session.
          lock();
          _security.recordDecoyAuthentication();
          return VaultPinAuthentication.decoy;
        case VaultPinMatch.none:
          _security.recordFailedAuthentication();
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

  /// Prompts for a real Vault credential only when the requested operation
  /// does not already have an authorized session. Decoy PINs never pass this
  /// gate because [authenticateWithPin] succeeds only for a real PIN.
  Future<bool> authenticateForOperation(
    BuildContext context, {
    required VaultOperation operation,
    bool allowDuringLockout = false,
    String title = 'Xác thực Vault',
    String routeName = '/vault/auth',
  }) async {
    if (await requireUnlocked(operation: operation)) return true;
    if (!await VaultService.hasPin()) return false;
    if (await reauthenticate()) {
      return await requireUnlocked(operation: operation);
    }
    if (!context.mounted) return false;

    final pinController = TextEditingController();
    beginAuthenticationSurface();
    try {
      return await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            routeSettings: RouteSettings(name: routeName),
            builder: (dialogContext) => AlertDialog(
              backgroundColor: const Color(0xFF151B2C),
              title: Text(title, style: const TextStyle(color: Colors.white)),
              content: TextField(
                controller: pinController,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  counterText: '',
                  hintText: 'Mã PIN hiện tại',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final authenticated = await authenticateWithPin(
                      pinController.text.trim(),
                      allowDuringLockout: allowDuringLockout,
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop(authenticated);
                    }
                  },
                  child: const Text('Xác thực'),
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      endAuthenticationSurface();
      pinController.dispose();
    }
  }
}
