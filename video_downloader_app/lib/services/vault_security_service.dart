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

  // ==========================================
  // INITIALIZATION
  // ==========================================

  Future<void> initialize() async {
    await _loadSettings();
    _startAutoLockTimer();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _biometricEnabled = prefs.getBool(_biometricEnabledKey) ?? false;
      _failedAttempts = prefs.getInt(_failedAttemptsKey) ?? 0;
      final lockoutEpochMs = prefs.getInt(_lockoutUntilKey);
      _lockoutUntil = lockoutEpochMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              lockoutEpochMs,
              isUtc: true,
            ).toLocal();
    } catch (e) {
      debugPrint('Failed to load vault settings: $e');
    }
  }

  // ==========================================
  // BIOMETRIC AUTHENTICATION
  // ==========================================

  /// Check if device supports biometric authentication
  Future<BiometricSupport> checkBiometricSupport() async {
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
  Future<bool> verifyBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Authenticate to access Secure Vault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('Biometric authentication error: $e');
      return false;
    }
  }

  /// Enable/disable biometric authentication
  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricEnabledKey, enabled);
    debugPrint('Biometric authentication enabled: $enabled');
  }

  bool get isBiometricEnabled => _biometricEnabled;

  // ==========================================
  // PIN AUTHENTICATION (EXISTING + IMPROVED)
  // ==========================================

  Future<VaultPinMatch> verifyPinMatch(String pin) async {
    if (await VaultService.verifyPin(pin)) return VaultPinMatch.real;
    if (await VaultService.verifyDecoyPin(pin)) return VaultPinMatch.decoy;
    return VaultPinMatch.none;
  }

  // ==========================================
  // AUTHENTICATION CALLBACKS
  // ==========================================

  void acceptSuccessfulAuthentication() {
    _isVaultUnlocked = true;
    _lastActivity = DateTime.now();
    _failedAttempts = 0;
    _lockoutUntil = null;
    _saveFailedAttempts();
    debugPrint('✅ Vault unlocked');
  }

  void recordDecoyAuthentication() {
    resetFailedAttempts();
  }

  void recordFailedAuthentication() {
    _failedAttempts++;
    _saveFailedAttempts();
    debugPrint(
      '❌ Authentication failed (attempts: $_failedAttempts/$maxFailedAttempts)',
    );

    // Progressive lockout: start cooldown after lockoutAfterAttempts
    if (_failedAttempts >= lockoutAfterAttempts) {
      final cooldownSeconds =
          (_failedAttempts - lockoutAfterAttempts + 1) * lockoutSeconds;
      _lockoutUntil = DateTime.now().add(Duration(seconds: cooldownSeconds));
      _saveFailedAttempts();
      debugPrint('⏳ Vault locked out for ${cooldownSeconds}s');
    }

    // At maxFailedAttempts: signal UI to show emergency wipe confirmation
    // Wipe does NOT fire automatically — requires confirmEmergencyWipe() from UI
    if (_failedAttempts >= maxFailedAttempts) {
      debugPrint(
        '⚠️ Max failed attempts reached — UI should offer emergency wipe confirmation',
      );
    }
  }

  Future<void> _saveFailedAttempts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_failedAttemptsKey, _failedAttempts);
      final lockoutUntil = _lockoutUntil;
      if (lockoutUntil == null) {
        await prefs.remove(_lockoutUntilKey);
      } else {
        await prefs.setInt(
          _lockoutUntilKey,
          lockoutUntil.toUtc().millisecondsSinceEpoch,
        );
      }
    } catch (e) {
      debugPrint('Failed to save failed attempts: $e');
    }
  }

  // ==========================================
  // LOCKOUT STATE
  // ==========================================

  /// Whether the vault is currently in a timed lockout.
  bool get isInLockout {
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

  void _startAutoLockTimer() {
    // Check every 30 seconds if vault should be locked
    Future.delayed(const Duration(seconds: 30), () {
      _checkAutoLock();
      _startAutoLockTimer();
    });
  }

  void _checkAutoLock() {
    if (!_isVaultUnlocked || _lastActivity == null) {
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
      const platform = MethodChannel('com.videodowload.app/security');
      await platform.invokeMethod('enableSecureMode');
      debugPrint('🛡️ Screenshot blocking enabled');
    } catch (e) {
      debugPrint('Failed to enable screenshot blocking: $e');
    }
  }

  /// Disable screenshot blocking (call when leaving vault screen)
  Future<void> disableScreenshotBlocking() async {
    try {
      const platform = MethodChannel('com.videodowload.app/security');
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
    debugPrint('⚠️ Emergency wipe confirmed by user — wiping vault');
    try {
      // Delete files and credentials as one epoch-checked service operation.
      await VaultService.emergencyWipe();

      // 3. Reset counters
      resetFailedAttempts();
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

  void resetFailedAttempts() {
    _failedAttempts = 0;
    _lockoutUntil = null;
    _saveFailedAttempts();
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

enum VaultPinMatch { real, decoy, none }
