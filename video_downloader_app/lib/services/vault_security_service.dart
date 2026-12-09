import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/services/vault_service.dart';

/// IMPROVED Vault Security Service
///
/// NEW FEATURES:
/// - Biometric authentication (fingerprint, face ID)
/// - Auto-lock after inactivity
/// - Screenshot blocking in vault
/// - Failed attempt tracking
/// - Emergency wipe after X failed attempts
class VaultSecurityService {
  VaultSecurityService._();
  static VaultSecurityService? _instance;
  static VaultSecurityService get instance {
    _instance ??= VaultSecurityService._();
    return _instance!;
  }

  final LocalAuthentication _localAuth = LocalAuthentication();

  // State
  bool _isVaultUnlocked = false;
  DateTime? _lastActivity;
  int _failedAttempts = 0;
  bool _biometricEnabled = false;
  DateTime? _lockoutUntil; // Progressive lockout timestamp
  VoidCallback? _onAutoLock;

  // Configuration
  static const int autoLockMinutes = 5;
  static const int maxFailedAttempts = 5;
  static const int lockoutAfterAttempts =
      3; // Start cooldown after 3 wrong PINs
  static const int lockoutSeconds = 30; // 30s cooldown per excess attempt
  static const String _biometricEnabledKey = 'vault_biometric_enabled';
  static const String _failedAttemptsKey = 'vault_failed_attempts';
  static const String _lockoutUntilKey = 'vault_lockout_until_epoch_ms';
  static const String _securityRecordKey = 'vault_security_record_v1';

  // ==========================================
  // INITIALIZATION
  // ==========================================

  bool _isInitialized = false;
  Object? _initializationError;
  Future<void>? _initializationFuture;

  /// Whether the security settings have been successfully loaded.
  bool get isInitialized => _isInitialized;

  /// The error encountered during initialization, if any.
  Object? get initializationError => _initializationError;

  /// Ensures that persisted failed-attempt, lockout, and biometric settings
  /// are loaded from storage before any authentication checks or mutations occur.
  /// If loading fails, this future completes with an error (fails closed) and
  /// can be retried on subsequent calls.
  Future<void> ensureInitialized() async {
    if (_isInitialized) return;
    if (_initializationFuture != null) {
      try {
        await _initializationFuture!;
        if (_isInitialized) return;
      } catch (_) {
        // Will retry below
      }
    }
    final future = _doInitialize();
    _initializationFuture = future;
    try {
      await future;
    } catch (e) {
      _initializationFuture = null;
      rethrow;
    }
  }

  Future<void> initialize() => ensureInitialized();

  Future<void> _doInitialize() async {
    try {
      await _loadSettings();
      _isInitialized = true;
      _initializationError = null;
    } catch (e) {
      _isInitialized = false;
      _initializationError = e;
      _initializationFuture = null;
      debugPrint('Failed to initialize vault security settings: $e');
      rethrow;
    }
  }

  @visibleForTesting
  Future<void> Function()? settingsLoaderOverride;

  /// When set, replaces the real SharedPreferences write in [_saveFailedAttempts].
  /// Return true on success, return false on failure, or throw an exception.
  @visibleForTesting
  Future<bool> Function(int failedAttempts, DateTime? lockoutUntil)?
      failedAttemptsSaverOverride;

  /// When set, replaces the real SharedPreferences write in [setBiometricEnabled].
  /// Return true on success, return false on failure, or throw an exception.
  @visibleForTesting
  Future<bool> Function(bool enabled)? biometricSaverOverride;

  /// Test-only replacement for platform capability discovery.
  @visibleForTesting
  Future<BiometricSupport> Function()? biometricSupportCheckerOverride;

  /// Test-only replacement for the platform authentication call. It returns a
  /// typed result so cancellation, unavailability and platform failures are
  /// not collapsed into a successful or failed PIN attempt.
  @visibleForTesting
  Future<VaultBiometricVerification> Function()? biometricVerifierOverride;

  @visibleForTesting
  void resetForTesting() {
    _stopAutoLockTimer();
    _initializationFuture = null;
    _isInitialized = false;
    _initializationError = null;
    _isVaultUnlocked = false;
    _lastActivity = null;
    _failedAttempts = 0;
    _biometricEnabled = false;
    _lockoutUntil = null;
    _onAutoLock = null;
    settingsLoaderOverride = null;
    failedAttemptsSaverOverride = null;
    biometricSaverOverride = null;
    biometricSupportCheckerOverride = null;
    biometricVerifierOverride = null;
  }

  Future<void> _loadSettings() async {
    if (settingsLoaderOverride != null) {
      await settingsLoaderOverride!();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _biometricEnabled = prefs.getBool(_biometricEnabledKey) ?? false;

    final recordStr = prefs.getString(_securityRecordKey);
    if (recordStr != null && recordStr.isNotEmpty) {
      try {
        final data = jsonDecode(recordStr) as Map<String, dynamic>;
        _failedAttempts = data['failedAttempts'] as int? ?? 0;
        final lockoutEpochMs = data['lockoutUntil'] as int?;
        _lockoutUntil = lockoutEpochMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                lockoutEpochMs,
                isUtc: true,
              ).toLocal();
      } catch (e) {
        debugPrint('⚠️ Corrupted security record found — failing closed: $e');
        _failedAttempts = maxFailedAttempts;
        _lockoutUntil = DateTime.now().add(const Duration(hours: 24));
        rethrow;
      }
    } else {
      // Legacy or partial state recovery
      final legacyAttempts = prefs.getInt(_failedAttemptsKey);
      final legacyLockoutMs = prefs.getInt(_lockoutUntilKey);

      if (legacyAttempts != null || legacyLockoutMs != null) {
        final attempts = legacyAttempts ?? 0;
        DateTime? lockout;
        if (legacyLockoutMs != null) {
          lockout = DateTime.fromMillisecondsSinceEpoch(
            legacyLockoutMs,
            isUtc: true,
          ).toLocal();
        } else if (attempts >= lockoutAfterAttempts) {
          // Fail-closed recovery for partial legacy state.
          lockout = DateTime.now().add(const Duration(seconds: lockoutSeconds));
        }

        _failedAttempts = attempts;
        _lockoutUntil = lockout;

        try {
          await _saveFailedAttempts(_failedAttempts, _lockoutUntil);
        } catch (_) {}
      } else {
        _failedAttempts = 0;
        _lockoutUntil = null;
      }
    }
  }

  // ==========================================
  // BIOMETRIC AUTHENTICATION
  // ==========================================

  /// Check if device supports biometric authentication
  Future<BiometricSupport> checkBiometricSupport() async {
    final override = biometricSupportCheckerOverride;
    if (override != null) {
      try {
        return await override();
      } catch (e) {
        debugPrint('Error checking biometric support: $e');
        return BiometricSupport.notSupported;
      }
    }
    try {
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (!canCheckBiometrics || !isDeviceSupported) {
        return BiometricSupport.notSupported;
      }

      final availableBiometrics = await _localAuth.getAvailableBiometrics();

      if (availableBiometrics.contains(BiometricType.face)) {
        return BiometricSupport.face;
      } else if (availableBiometrics.contains(BiometricType.fingerprint)) {
        return BiometricSupport.fingerprint;
      } else if (availableBiometrics.contains(BiometricType.strong)) {
        return BiometricSupport.strong;
      }

      return BiometricSupport.notSupported;
    } catch (e) {
      debugPrint('Error checking biometric support: $e');
      return BiometricSupport.notSupported;
    }
  }

  /// Verify biometrics without mutating the unlocked session.
  Future<VaultBiometricVerification> verifyBiometricsDetailed() async {
    final override = biometricVerifierOverride;
    if (override != null) {
      try {
        return await override();
      } catch (e) {
        debugPrint('Biometric authentication error: $e');
        return VaultBiometricVerification.error;
      }
    }
    try {
      final support = await checkBiometricSupport();
      if (support == BiometricSupport.notSupported) {
        return VaultBiometricVerification.unavailable;
      }
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access Secure Vault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      return authenticated
          ? VaultBiometricVerification.authenticated
          : VaultBiometricVerification.cancelled;
    } on PlatformException catch (e) {
      debugPrint('Biometric authentication error: $e');
      final code = e.code.toLowerCase();
      if (code.contains('notavailable') ||
          code.contains('not_enrolled') ||
          code.contains('notenrolled') ||
          code.contains('lockedout') ||
          code.contains('lockout')) {
        return VaultBiometricVerification.unavailable;
      }
      return VaultBiometricVerification.error;
    } catch (e) {
      debugPrint('Biometric authentication error: $e');
      return VaultBiometricVerification.error;
    }
  }

  /// Compatibility wrapper for settings and older callers.
  Future<bool> verifyBiometrics() async =>
      await verifyBiometricsDetailed() ==
      VaultBiometricVerification.authenticated;

  /// Enable/disable biometric authentication.
  /// Persistence MUST succeed before the in-memory flag is updated.
  bool _biometricWriteInProgress = false;

  Future<void> setBiometricEnabled(bool enabled, {bool Function()? canCommit}) async {
    if (_biometricWriteInProgress) {
      throw StateError('A biometric preference update is already in progress');
    }
    _biometricWriteInProgress = true;
    try {
      await _setBiometricEnabled(enabled, canCommit: canCommit);
    } finally {
      _biometricWriteInProgress = false;
    }
  }

  Future<void> _setBiometricEnabled(bool enabled, {bool Function()? canCommit}) async {
    await ensureInitialized();
    final prev = _biometricEnabled;
    if (canCommit != null && !canCommit()) {
      throw StateError('Vault authorization was revoked');
    }
    try {
      if (biometricSaverOverride != null) {
        final ok = await biometricSaverOverride!(enabled);
        if (!ok) {
          throw const FileSystemException(
            'Failed to persist biometric setting (saver returned false)',
          );
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final ok = await prefs.setBool(_biometricEnabledKey, enabled);
        if (!ok) {
          throw const FileSystemException(
            'Failed to persist biometric setting to storage',
          );
        }
      }
    } catch (e) {
      // Do not mutate the in-memory flag if storage failed.
      debugPrint('⚠️ Failed to persist biometric setting: $e');
      rethrow;
    }
    if (canCommit != null && !canCommit()) {
      // The write may already be durable; undo it before reporting revocation.
      await _setBiometricEnabled(prev);
      throw StateError('Vault authorization was revoked');
    }
    _biometricEnabled = enabled;
    debugPrint('Biometric authentication enabled: $enabled (was: $prev)');
  }

  bool get isBiometricEnabled => _biometricEnabled;

  // ==========================================
  // PIN AUTHENTICATION (EXISTING + IMPROVED)
  // ==========================================

  Future<VaultPinMatch> verifyPinMatch(String pin) async {
    await ensureInitialized();
    if (await VaultService.verifyPin(pin)) return VaultPinMatch.real;
    if (await VaultService.verifyDecoyPin(pin)) return VaultPinMatch.decoy;
    return VaultPinMatch.none;
  }

  // ==========================================
  // AUTHENTICATION CALLBACKS
  // ==========================================

  /// Records a successful authentication and unlocks the vault.
  ///
  /// Persistence MUST succeed before the in-memory unlocked state is published.
  /// If saving fails, the vault remains locked and an error is thrown to callers.
  Future<bool> acceptSuccessfulAuthentication({
    required bool Function() canCommit,
  }) async {
    await ensureInitialized();

    // Persist the cleared counters BEFORE publishing unlocked state or mutating memory.
    await _saveFailedAttempts(0, null);

    // Storage completion cannot restore an authorization revoked while saving.
    if (!canCommit()) return false;

    // Persistence succeeded — now update memory and publish the unlocked state.
    _failedAttempts = 0;
    _lockoutUntil = null;
    _isVaultUnlocked = true;
    _lastActivity = DateTime.now();
    _startAutoLockTimer();
    debugPrint('✅ Vault unlocked');
    return true;
  }

  Future<void> recordDecoyAuthentication() async {
    await ensureInitialized();
    await resetFailedAttempts();
  }

  Future<void> recordFailedAuthentication() async {
    await ensureInitialized();

    // Compute the new values locally.
    final newFailed = _failedAttempts + 1;
    DateTime? newLockout = _lockoutUntil;
    if (newFailed >= lockoutAfterAttempts) {
      final cooldownSeconds =
          (newFailed - lockoutAfterAttempts + 1) * lockoutSeconds;
      newLockout = DateTime.now().add(Duration(seconds: cooldownSeconds));
    }

    // Persist new counter and lockout BEFORE updating in-memory state.
    await _saveFailedAttempts(newFailed, newLockout);

    // Persistence confirmed — update in-memory state.
    _failedAttempts = newFailed;
    _lockoutUntil = newLockout;

    debugPrint(
      '❌ Authentication failed (attempts: $_failedAttempts/$maxFailedAttempts)',
    );
    if (_failedAttempts >= lockoutAfterAttempts) {
      debugPrint(
        '⏳ Vault locked out for ${_lockoutUntil!.difference(DateTime.now()).inSeconds}s',
      );
    }
    if (_failedAttempts >= maxFailedAttempts) {
      debugPrint(
        '⚠️ Max failed attempts reached — UI should offer emergency wipe confirmation',
      );
    }
  }

  Future<void> _saveFailedAttempts(int attempts, DateTime? lockout) async {
    if (failedAttemptsSaverOverride != null) {
      final ok = await failedAttemptsSaverOverride!(attempts, lockout);
      if (!ok) {
        throw const FileSystemException(
          'Failed to persist failed attempts (saver returned false)',
        );
      }
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final recordStr = jsonEncode({
        'failedAttempts': attempts,
        'lockoutUntil': lockout?.toUtc().millisecondsSinceEpoch,
        'version': 1,
      });
      final ok = await prefs.setString(_securityRecordKey, recordStr);
      if (!ok) {
        throw const FileSystemException(
          'Failed to write atomic security record to SharedPreferences',
        );
      }

      // Best-effort legacy sync for backward compatibility
      try {
        await prefs.setInt(_failedAttemptsKey, attempts);
        if (lockout == null) {
          await prefs.remove(_lockoutUntilKey);
        } else {
          await prefs.setInt(
            _lockoutUntilKey,
            lockout.toUtc().millisecondsSinceEpoch,
          );
        }
      } catch (_) {}
    } catch (e) {
      debugPrint('Failed to save failed attempts: $e');
      rethrow;
    }
  }

  // ==========================================
  // LOCKOUT STATE
  // ==========================================

  /// Whether the vault is currently in a timed lockout.
  /// If security state failed to load, returns true to fail closed.
  bool get isInLockout {
    if (!_isInitialized && _initializationError != null) return true;
    if (_lockoutUntil == null) return false;
    return DateTime.now().isBefore(_lockoutUntil!);
  }

  /// Seconds remaining in current lockout, 0 if not locked out.
  int get lockoutSecondsRemaining {
    if (!isInLockout || _lockoutUntil == null) return 0;
    final remaining = _lockoutUntil!.difference(DateTime.now()).inSeconds;
    return remaining > 0 ? remaining : 0;
  }

  /// Whether the vault has hit max failed attempts and UI should offer wipe confirmation.
  bool get shouldOfferEmergencyWipe => _failedAttempts >= maxFailedAttempts;

  // ==========================================
  // AUTO-LOCK MECHANISM
  // ==========================================

  static bool enableAutoLockTimer = false;

  Timer? _autoLockTimer;

  void _startAutoLockTimer() {
    if (!enableAutoLockTimer) return;
    _stopAutoLockTimer();
    _autoLockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkAutoLock();
    });
  }

  void _stopAutoLockTimer() {
    _autoLockTimer?.cancel();
    _autoLockTimer = null;
  }

  void _checkAutoLock() {
    if (!_isVaultUnlocked || _lastActivity == null) {
      _stopAutoLockTimer();
      return;
    }

    final inactivityDuration = DateTime.now().difference(_lastActivity!);
    if (inactivityDuration.inMinutes >= autoLockMinutes) {
      final onAutoLock = _onAutoLock;
      if (onAutoLock != null) {
        onAutoLock();
      } else {
        lockVault();
      }
      debugPrint(
        '🔒 Vault auto-locked after $autoLockMinutes minutes of inactivity',
      );
    }
  }

  /// Update last activity timestamp (call this on user interaction)
  void updateActivity() {
    if (_isVaultUnlocked) {
      _lastActivity = DateTime.now();
    }
  }

  /// Manually lock the vault
  void lockVault() {
    _stopAutoLockTimer();
    if (!_isVaultUnlocked && _lastActivity == null) return;
    _isVaultUnlocked = false;
    _lastActivity = null;
    debugPrint('🔒 Vault locked');
  }

  void setAutoLockCallback(VoidCallback onAutoLock) {
    _onAutoLock = onAutoLock;
  }

  bool get isVaultUnlocked => _isVaultUnlocked;

  int get remainingMinutesUntilAutoLock {
    if (!_isVaultUnlocked || _lastActivity == null) {
      return 0;
    }

    final inactivityDuration = DateTime.now().difference(_lastActivity!);
    final remaining = autoLockMinutes - inactivityDuration.inMinutes;
    return remaining > 0 ? remaining : 0;
  }

  // ==========================================
  // SCREENSHOT BLOCKING
  // ==========================================

  /// Enable screenshot blocking (call when entering vault screen)
  Future<void> enableScreenshotBlocking() async {
    try {
      // This would use platform channels to set FLAG_SECURE on Android
      // For iOS, this is handled differently
      const platform = MethodChannel('com.nltdstudio.vidkit/security');
      await platform.invokeMethod('enableSecureMode');
      debugPrint('🛡️ Screenshot blocking enabled');
    } catch (e) {
      debugPrint('Failed to enable screenshot blocking: $e');
    }
  }

  /// Disable screenshot blocking (call when leaving vault screen)
  Future<void> disableScreenshotBlocking() async {
    try {
      const platform = MethodChannel('com.nltdstudio.vidkit/security');
      await platform.invokeMethod('disableSecureMode');
      debugPrint('Screenshot blocking disabled');
    } catch (e) {
      debugPrint('Failed to disable screenshot blocking: $e');
    }
  }

  // ==========================================
  // EMERGENCY WIPE  (must be confirmed by UI)
  // ==========================================

  /// Call this ONLY after showing a confirmation dialog to the user.
  /// Deletes all vault files and resets keys. This is irreversible.
  Future<bool> confirmEmergencyWipe() async {
    await ensureInitialized();
    debugPrint('⚠️ Emergency wipe confirmed by user — wiping vault');
    try {
      // Delete files and credentials as one epoch-checked service operation.
      await VaultService.emergencyWipe();

      // 3. Reset counters
      await resetFailedAttempts();
      _lockoutUntil = null;

      // 4. Lock vault
      final onAutoLock = _onAutoLock;
      if (onAutoLock != null) {
        onAutoLock();
      } else {
        lockVault();
      }

      debugPrint('⚠️ Emergency wipe completed — vault reset to factory state');
      return true;
    } catch (e) {
      debugPrint('Error during emergency wipe: $e');
      return false;
    }
  }

  // ==========================================
  // FAILED ATTEMPTS TRACKING
  // ==========================================

  int get failedAttempts => _failedAttempts;

  int get remainingAttempts => maxFailedAttempts - _failedAttempts;

  Future<void> resetFailedAttempts() async {
    await ensureInitialized();
    // Persist cleared counters BEFORE mutating memory.
    await _saveFailedAttempts(0, null);
    _failedAttempts = 0;
    _lockoutUntil = null;
  }

  bool get isLocked => _failedAttempts >= maxFailedAttempts;

  // ==========================================
  // UI HELPERS
  // ==========================================

  String getSecurityStatusMessage() {
    if (isLocked) {
      return '🔒 Vault is locked due to too many failed attempts';
    }

    if (_isVaultUnlocked) {
      final remaining = remainingMinutesUntilAutoLock;
      return '🔓 Unlocked (auto-lock in $remaining min)';
    }

    return '🔒 Vault is locked';
  }

  String getBiometricTypeString(BiometricSupport support) {
    switch (support) {
      case BiometricSupport.face:
        return 'Face ID';
      case BiometricSupport.fingerprint:
        return 'Fingerprint';
      case BiometricSupport.strong:
        return 'Biometric';
      case BiometricSupport.notSupported:
        return 'Not Available';
    }
  }
}

// ==========================================
// ENUMS
// ==========================================

enum BiometricSupport { notSupported, fingerprint, face, strong }

enum VaultBiometricVerification {
  authenticated,
  cancelled,
  unavailable,
  error,
}

enum VaultPinMatch { real, decoy, none }
