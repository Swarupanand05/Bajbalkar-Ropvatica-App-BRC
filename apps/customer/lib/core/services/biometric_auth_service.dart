import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricAuthService {
  BiometricAuthService._();
  static final BiometricAuthService instance = BiometricAuthService._();

  final LocalAuthentication _auth = LocalAuthentication();
  static const MethodChannel _securityChannel = MethodChannel('com.ropvatika.customer/security');

  static const String _prefBiometricEnabled = 'biometric_app_lock_enabled';
  static const String _prefAutoLockTimeout = 'biometric_auto_lock_timeout'; // 'immediately', '1m', '15m', '30m'
  static const String _prefScreenSecurityEnabled = 'screen_security_flag_secure';
  static const String _prefReadReceipts = 'chat_read_receipts_enabled';

  DateTime? _lastPausedTime;
  bool _isAuthenticatedInCurrentSession = false;

  /// Check if hardware supports biometrics
  Future<bool> canAuthenticate() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } catch (e) {
      debugPrint('[BiometricAuth] Check failed: $e');
      return false;
    }
  }

  /// Get list of available biometrics (Fingerprint, Face, etc.)
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('[BiometricAuth] Get available biometrics error: $e');
      return [];
    }
  }

  /// Request biometric authentication
  Future<bool> authenticate({
    String localizedReason = 'Please authenticate to open Ropvatika',
    bool persistAcrossBackgrounding = true,
    bool biometricOnly = false,
  }) async {
    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: localizedReason,
        persistAcrossBackgrounding: persistAcrossBackgrounding,
        biometricOnly: biometricOnly,
      );
      if (didAuthenticate) {
        _isAuthenticatedInCurrentSession = true;
      }
      return didAuthenticate;
    } on PlatformException catch (e) {
      debugPrint('[BiometricAuth] Authentication PlatformException: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('[BiometricAuth] Unexpected authentication error: $e');
      return false;
    }
  }

  /// Check whether biometric app lock is enabled by the user
  Future<bool> isBiometricLockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefBiometricEnabled) ?? false;
  }

  /// Toggle biometric app lock
  Future<void> setBiometricLockEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefBiometricEnabled, enabled);
    if (enabled) {
      _isAuthenticatedInCurrentSession = true;
    }
  }

  /// Auto-lock timeout getter & setter ('immediately', '1m', '15m', '30m')
  Future<String> getAutoLockTimeout() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefAutoLockTimeout) ?? 'immediately';
  }

  Future<void> setAutoLockTimeout(String timeout) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefAutoLockTimeout, timeout);
  }

  /// Screen security (FLAG_SECURE screenshot prevention)
  Future<bool> isScreenSecurityEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefScreenSecurityEnabled) ?? false;
  }

  Future<void> setScreenSecurityEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefScreenSecurityEnabled, enabled);
    await applyWindowScreenSecurity(enabled);
  }

  /// Apply hardware window flag secure
  Future<void> applyWindowScreenSecurity(bool secure) async {
    try {
      await _securityChannel.invokeMethod('setSecureScreen', {'secure': secure});
    } catch (e) {
      debugPrint('[ScreenSecurity] Failed to invoke setSecureScreen: $e');
    }
  }

  /// Read Receipts toggle
  Future<bool> isReadReceiptsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefReadReceipts) ?? true;
  }

  Future<void> setReadReceiptsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefReadReceipts, enabled);
  }

  /// App lifecycle handling for auto-lock
  void onAppPaused() {
    _lastPausedTime = DateTime.now();
  }

  Future<bool> shouldPromptBiometricOnResume() async {
    final enabled = await isBiometricLockEnabled();
    if (!enabled) return false;

    if (!_isAuthenticatedInCurrentSession) return true;

    final timeout = await getAutoLockTimeout();
    if (timeout == 'immediately') {
      return true;
    }

    if (_lastPausedTime == null) return false;
    final diff = DateTime.now().difference(_lastPausedTime!);

    if (timeout == '1m' && diff.inMinutes >= 1) return true;
    if (timeout == '15m' && diff.inMinutes >= 15) return true;
    if (timeout == '30m' && diff.inMinutes >= 30) return true;

    return false;
  }

  void invalidateSession() {
    _isAuthenticatedInCurrentSession = false;
  }
}
