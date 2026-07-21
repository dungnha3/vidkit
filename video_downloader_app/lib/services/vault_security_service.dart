import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

  // Configuration
  static const int autoLockMinutes = 5;
  static const int maxFailedAttempts = 5;
  static const int lockoutAfterAttempts = 3;  // Start cooldown after 3 wrong PINs
  static const int lockoutSeconds = 30;        // 30s cooldown per excess attempt
  static const String _biometricEnabledKey = 'vault_biometric_enabled';
  static const String _failedAttemptsKey = 'vault_failed_attempts';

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

  /// Authenticate with biometrics
  Future<bool> authenticateWithBiometrics() async {
    try {
      final isAuthenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access Secure Vault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (isAuthenticated) {
        _onSuccessfulAuthentication();
      } else {
        _onFailedAuthentication();
      }

      return isAuthenticated;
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

  Future<bool> authenticateWithPin(String pin, bool isDecoyPin) async {
    // Validate PIN
    // In real implementation, this would check against stored hashed PIN
    final isValid = await _validatePin(pin, isDecoyPin);

    if (isValid) {
      _onSuccessfulAuthentication();
    } else {
      _onFailedAuthentication();
    }

    return isValid;
  }

  Future<bool> _validatePin(String pin, bool isDecoyPin) async {
    if (isDecoyPin) {
      return VaultService.verifyDecoyPin(pin);
    } else {
      return VaultService.verifyPin(pin);
    }
  }

  // ==========================================
  // AUTHENTICATION CALLBACKS
  // ==========================================

  void _onSuccessfulAuthentication() {
    _isVaultUnlocked = true;
    _lastActivity = DateTime.now();
    _failedAttempts = 0;
    _saveFailedAttempts();
    debugPrint('✅ Vault unlocked');
  }

  void _onFailedAuthentication() {
    _failedAttempts++;
    _saveFailedAttempts();
    debugPrint('❌ Authentication failed (attempts: $_failedAttempts/$maxFailedAttempts)');

    // Progressive lockout: start cooldown after lockoutAfterAttempts
    if (_failedAttempts >= lockoutAfterAttempts) {
      final cooldownSeconds = (_failedAttempts - lockoutAfterAttempts + 1) * lockoutSeconds;
      _lockoutUntil = DateTime.now().add(Duration(seconds: cooldownSeconds));
      debugPrint('⏳ Vault locked out for ${cooldownSeconds}s');
    }

    // At maxFailedAttempts: signal UI to show emergency wipe confirmation
    // Wipe does NOT fire automatically — requires confirmEmergencyWipe() from UI
    if (_failedAttempts >= maxFailedAttempts) {
      debugPrint('⚠️ Max failed attempts reached — UI should offer emergency wipe confirmation');
    }
  }

  Future<void> _saveFailedAttempts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_failedAttemptsKey, _failedAttempts);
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
      lockVault();
      debugPrint('🔒 Vault auto-locked after $autoLockMinutes minutes of inactivity');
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
    _isVaultUnlocked = false;
    _lastActivity = null;
    debugPrint('🔒 Vault locked');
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
  Future<void> confirmEmergencyWipe() async {
    debugPrint('⚠️ Emergency wipe confirmed by user — wiping vault');
    try {
      // 1. Delete all vault files
      final files = await VaultService.getVaultFiles();
      for (final file in files) {
        if (await file.exists()) {
          await file.delete();
        }
      }

      // 2. Delete encryption keys and PIN hashes from secure storage
      const storage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      await storage.delete(key: 'vault_encryption_key_v3');
      await storage.delete(key: 'vault_pin_salt_v1');
      await storage.delete(key: 'vault_pin_hash');
      await storage.delete(key: 'vault_decoy_pin_hash');

      // 3. Reset counters
      resetFailedAttempts();
      _lockoutUntil = null;

      // 4. Lock vault
      lockVault();

      debugPrint('⚠️ Emergency wipe completed — vault reset to factory state');
    } catch (e) {
      debugPrint('Error during emergency wipe: $e');
    }
  }

  // ==========================================
  // FAILED ATTEMPTS TRACKING
  // ==========================================

  int get failedAttempts => _failedAttempts;

  int get remainingAttempts => maxFailedAttempts - _failedAttempts;

  void resetFailedAttempts() {
    _failedAttempts = 0;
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

enum BiometricSupport {
  notSupported,
  fingerprint,
  face,
  strong,
}

// ==========================================
// VAULT SCREEN WITH AUTO-LOCK OBSERVER
// ==========================================

/// Mixin to add auto-lock observer to vault screens
mixin VaultAutoLockObserver<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  final VaultSecurityService _vaultSecurity = VaultSecurityService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _vaultSecurity.enableScreenshotBlocking();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vaultSecurity.disableScreenshotBlocking();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Lock vault when app goes to background
      _vaultSecurity.lockVault();
    } else if (state == AppLifecycleState.resumed) {
      // Re-authenticate when app returns to foreground
      if (!_vaultSecurity.isVaultUnlocked) {
        _promptReAuthentication();
      }
    }
  }

  void _promptReAuthentication() {
    // Subclasses should implement this to show authentication dialog
  }

  /// Call this on every user interaction in vault screens
  void onUserInteraction() {
    _vaultSecurity.updateActivity();
  }
}
