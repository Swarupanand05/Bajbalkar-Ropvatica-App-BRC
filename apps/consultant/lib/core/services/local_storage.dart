import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const String _keyAccessToken = 'access_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyUserId = 'user_id';
  static const String _keyLanguage = 'language';
  static const String _keyUserRole = 'user_role';

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  String? _cachedAccessToken;
  String? _cachedRefreshToken;

  LocalStorage._(
    this._prefs, {
    required FlutterSecureStorage secureStorage,
    String? initialAccessToken,
    String? initialRefreshToken,
  })  : _secureStorage = secureStorage,
        _cachedAccessToken = initialAccessToken,
        _cachedRefreshToken = initialRefreshToken;

  /// Test-friendly constructor that uses EncryptedSharedPreferences / Keystore in production.
  LocalStorage(
    this._prefs, {
    FlutterSecureStorage? secureStorage,
    String? initialAccessToken,
    String? initialRefreshToken,
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _cachedAccessToken = initialAccessToken,
        _cachedRefreshToken = initialRefreshToken;

  static Future<LocalStorage> create({
    FlutterSecureStorage? secureStorage,
    SharedPreferences? prefs,
  }) async {
    final preferences = prefs ?? await SharedPreferences.getInstance();
    final secure = secureStorage ??
        const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
        );

    String? access;
    String? refresh;

    try {
      access = await secure.read(key: _keyAccessToken);
      refresh = await secure.read(key: _keyRefreshToken);

      final legacyAccess = preferences.getString(_keyAccessToken);
      final legacyRefresh = preferences.getString(_keyRefreshToken);

      if ((access == null || access.isEmpty) &&
          legacyAccess != null &&
          legacyAccess.isNotEmpty) {
        access = legacyAccess;
        await secure.write(key: _keyAccessToken, value: legacyAccess);
      }

      if ((refresh == null || refresh.isEmpty) &&
          legacyRefresh != null &&
          legacyRefresh.isNotEmpty) {
        refresh = legacyRefresh;
        await secure.write(key: _keyRefreshToken, value: legacyRefresh);
      }

      // Purge any legacy plaintext tokens from SharedPreferences after migration
      if (legacyAccess != null) await preferences.remove(_keyAccessToken);
      if (legacyRefresh != null) await preferences.remove(_keyRefreshToken);
    } catch (e) {
      debugPrint('>>> [Consultant LocalStorage] SecureStorage read/migration error');
      // Fail closed on unreadable secure storage — require explicit reauthentication
      access = null;
      refresh = null;
    }

    return LocalStorage._(
      preferences,
      secureStorage: secure,
      initialAccessToken: access,
      initialRefreshToken: refresh,
    );
  }

  bool get isAuthenticated =>
      _cachedAccessToken != null && _cachedAccessToken!.isNotEmpty;
  String? get accessToken => _cachedAccessToken;
  String? get refreshToken => _cachedRefreshToken;
  String? get userId => _prefs.getString(_keyUserId);
  String get language => _prefs.getString(_keyLanguage) ?? 'en';
  String get userRole => _prefs.getString(_keyUserRole) ?? 'Consultant';

  Future<void> saveAuth({
    required String accessToken,
    required String refreshToken,
    required String userId,
    String? role,
  }) async {
    _cachedAccessToken = accessToken;
    _cachedRefreshToken = refreshToken;

    await _secureStorage.write(key: _keyAccessToken, value: accessToken);
    await _secureStorage.write(key: _keyRefreshToken, value: refreshToken);

    await _prefs.setString(_keyUserId, userId);
    if (role != null && role.isNotEmpty) {
      await _prefs.setString(_keyUserRole, role);
    }

    // Ensure no plaintext tokens remain in SharedPreferences
    await _prefs.remove(_keyAccessToken);
    await _prefs.remove(_keyRefreshToken);
  }

  Future<void> setLanguage(String lang) => _prefs.setString(_keyLanguage, lang);

  Future<void> clearAuth() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;

    try {
      await _secureStorage.delete(key: _keyAccessToken);
      await _secureStorage.delete(key: _keyRefreshToken);
    } catch (e) {
      debugPrint('>>> [Consultant LocalStorage] SecureStorage delete error');
    }

    await _prefs.remove(_keyAccessToken);
    await _prefs.remove(_keyRefreshToken);
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyUserRole);
  }
}
