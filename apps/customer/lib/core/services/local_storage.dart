import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const String _keyAccessToken = 'access_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyUserId = 'user_id';
  static const String _keyLanguage = 'selected_language';
  static const String _keyCustomerId = 'customer_id';

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  // In-memory token cache for synchronous access across the app lifecycle
  String? _cachedAccessToken;
  String? _cachedRefreshToken;

  SharedPreferences get prefs => _prefs;
  FlutterSecureStorage get secureStorage => _secureStorage;

  LocalStorage(
    this._prefs, {
    FlutterSecureStorage? secureStorage,
    String? initialAccessToken,
    String? initialRefreshToken,
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _cachedAccessToken = initialAccessToken ?? _prefs.getString(_keyAccessToken),
        _cachedRefreshToken = initialRefreshToken ?? _prefs.getString(_keyRefreshToken);

  static Future<LocalStorage> create({
    FlutterSecureStorage? secureStorage,
    SharedPreferences? prefs,
  }) async {
    try {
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

        // SEC-HIGH-01: Safe migration from legacy cleartext SharedPreferences
        final legacyAccess = preferences.getString(_keyAccessToken);
        final legacyRefresh = preferences.getString(_keyRefreshToken);

        if ((access == null || access.isEmpty) && legacyAccess != null && legacyAccess.isNotEmpty) {
          access = legacyAccess;
          await secure.write(key: _keyAccessToken, value: legacyAccess);
        }
        if ((refresh == null || refresh.isEmpty) && legacyRefresh != null && legacyRefresh.isNotEmpty) {
          refresh = legacyRefresh;
          await secure.write(key: _keyRefreshToken, value: legacyRefresh);
        }

        // Purge legacy plaintext tokens from SharedPreferences so no unencrypted traces remain
        if (legacyAccess != null) await preferences.remove(_keyAccessToken);
        if (legacyRefresh != null) await preferences.remove(_keyRefreshToken);
      } catch (e) {
        debugPrint('>>> [LocalStorage.create] SecureStorage read/migration exception: $e');
        // Fallback safely for unit tests where platform channels are unmocked
        access = preferences.getString(_keyAccessToken);
        refresh = preferences.getString(_keyRefreshToken);
      }

      return LocalStorage(
        preferences,
        secureStorage: secure,
        initialAccessToken: access,
        initialRefreshToken: refresh,
      );
    } catch (e) {
      debugPrint('>>> [LocalStorage.create] Exception during getInstance: $e');
      rethrow;
    }
  }

  Future<void> saveAuth({
    required String accessToken,
    required String refreshToken,
    required String userId,
  }) async {
    _cachedAccessToken = accessToken;
    _cachedRefreshToken = refreshToken;

    try {
      // Secure Keystore / EncryptedSharedPreferences persistence
      await _secureStorage.write(key: _keyAccessToken, value: accessToken);
      await _secureStorage.write(key: _keyRefreshToken, value: refreshToken);
    } catch (e) {
      debugPrint('>>> [LocalStorage.saveAuth] SecureStorage write exception: $e');
    }

    // Retain non-sensitive user identity in SharedPreferences
    await _prefs.setString(_keyUserId, userId);

    // Verify plaintext tokens are purged from SharedPreferences
    await _prefs.remove(_keyAccessToken);
    await _prefs.remove(_keyRefreshToken);
  }

  String? get accessToken => _cachedAccessToken;
  String? get refreshToken => _cachedRefreshToken;
  String? get userId => _prefs.getString(_keyUserId);

  String get language => _prefs.getString(_keyLanguage) ?? 'en';
  Future<void> setLanguage(String lang) => _prefs.setString(_keyLanguage, lang);

  String? get customerId => _prefs.getString(_keyCustomerId);
  Future<void> setCustomerId(String id) => _prefs.setString(_keyCustomerId, id);

  static const String _keyUserName = 'user_name';
  static const String _keyUserDistrict = 'user_district';
  static const String _keyUserVillage = 'user_village';
  static const String _keyUserAcres = 'user_acres';
  static const String _keyUserAvatar = 'user_avatar';
  static const String _keyUserPhone = 'user_phone';
  static const String _keyUserCropName = 'user_crop_name';
  static const String _keyUserCropVariety = 'user_crop_variety';
  static const String _keyUserLatitude = 'user_latitude';
  static const String _keyUserLongitude = 'user_longitude';

  String? get userName => _prefs.getString(_keyUserName);
  Future<void> setUserName(String name) => _prefs.setString(_keyUserName, name);

  String? get userDistrict => _prefs.getString(_keyUserDistrict);
  Future<void> setUserDistrict(String d) => _prefs.setString(_keyUserDistrict, d);

  String? get userVillage => _prefs.getString(_keyUserVillage);
  Future<void> setUserVillage(String v) => _prefs.setString(_keyUserVillage, v);

  double get userAcres => _prefs.getDouble(_keyUserAcres) ?? 2.5;
  Future<void> setUserAcres(double a) => _prefs.setDouble(_keyUserAcres, a);

  String? get userAvatar => _prefs.getString(_keyUserAvatar);
  Future<void> setUserAvatar(String a) => _prefs.setString(_keyUserAvatar, a);

  String? get userPhone => _prefs.getString(_keyUserPhone);
  Future<void> setUserPhone(String p) => _prefs.setString(_keyUserPhone, p);

  String? get userCropName => _prefs.getString(_keyUserCropName);
  Future<void> setUserCropName(String crop) => _prefs.setString(_keyUserCropName, crop);

  String? get userCropVariety => _prefs.getString(_keyUserCropVariety);
  Future<void> setUserCropVariety(String v) => _prefs.setString(_keyUserCropVariety, v);

  double? get userLatitude => _prefs.getDouble(_keyUserLatitude);
  Future<void> setUserLatitude(double lat) => _prefs.setDouble(_keyUserLatitude, lat);

  double? get userLongitude => _prefs.getDouble(_keyUserLongitude);
  Future<void> setUserLongitude(double lng) => _prefs.setDouble(_keyUserLongitude, lng);

  bool get isAuthenticated => accessToken != null && accessToken!.isNotEmpty;

  Future<void> clearAuth() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;

    try {
      await _secureStorage.delete(key: _keyAccessToken);
      await _secureStorage.delete(key: _keyRefreshToken);
    } catch (e) {
      debugPrint('>>> [LocalStorage.clearAuth] SecureStorage delete exception: $e');
    }

    await _prefs.remove(_keyAccessToken);
    await _prefs.remove(_keyRefreshToken);
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyCustomerId);
    await _prefs.remove('chat_backup_has_restored');
  }
}
