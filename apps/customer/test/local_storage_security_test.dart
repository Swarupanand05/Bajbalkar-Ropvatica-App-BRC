import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';

// In-memory fake implementation of FlutterSecureStorage for hermetic unit testing
class FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) {
      _data[key] = value;
    } else {
      _data.remove(key);
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }

  @override
  Future<Map<String, String>> readAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => Map.unmodifiable(_data);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SEC-HIGH-01: LocalStorage Secure Storage & Migration Tests', () {
    test('Migrates legacy plaintext tokens from SharedPreferences to FlutterSecureStorage and purges cleartext keys', () async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'legacy_plain_access_jwt',
        'refresh_token': 'legacy_plain_refresh_token',
        'user_id': 'user_farmer_101',
      });

      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();

      // Create LocalStorage instance with mock secure storage
      final storage = await LocalStorage.create(
        prefs: prefs,
        secureStorage: fakeSecure,
      );

      // 1. Verify in-memory access is populated
      expect(storage.accessToken, 'legacy_plain_access_jwt');
      expect(storage.refreshToken, 'legacy_plain_refresh_token');
      expect(storage.userId, 'user_farmer_101');
      expect(storage.isAuthenticated, isTrue);

      // 2. Verify secure storage received the migrated values
      expect(await fakeSecure.read(key: 'access_token'), 'legacy_plain_access_jwt');
      expect(await fakeSecure.read(key: 'refresh_token'), 'legacy_plain_refresh_token');

      // 3. Verify plaintext tokens were purged from SharedPreferences
      expect(prefs.getString('access_token'), isNull);
      expect(prefs.getString('refresh_token'), isNull);
      expect(prefs.getString('user_id'), 'user_farmer_101');
    });

    test('saveAuth persists to secure storage and leaves SharedPreferences clean of tokens', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();

      final storage = await LocalStorage.create(
        prefs: prefs,
        secureStorage: fakeSecure,
      );

      await storage.saveAuth(
        accessToken: 'new_secure_jwt_token_999',
        refreshToken: 'new_secure_refresh_token_999',
        userId: 'farmer_swarup_001',
      );

      expect(storage.accessToken, 'new_secure_jwt_token_999');
      expect(storage.refreshToken, 'new_secure_refresh_token_999');
      expect(await fakeSecure.read(key: 'access_token'), 'new_secure_jwt_token_999');
      expect(await fakeSecure.read(key: 'refresh_token'), 'new_secure_refresh_token_999');
      expect(prefs.getString('access_token'), isNull);
      expect(prefs.getString('refresh_token'), isNull);
      expect(storage.userId, 'farmer_swarup_001');
    });

    test('clearAuth deletes tokens from both memory and secure storage', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();

      final storage = await LocalStorage.create(
        prefs: prefs,
        secureStorage: fakeSecure,
      );

      await storage.saveAuth(
        accessToken: 'token_to_purge',
        refreshToken: 'refresh_to_purge',
        userId: 'farmer_kalidas_002',
      );

      await storage.clearAuth();

      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(storage.isAuthenticated, isFalse);
      expect(await fakeSecure.read(key: 'access_token'), isNull);
      expect(await fakeSecure.read(key: 'refresh_token'), isNull);
      expect(storage.userId, isNull);
    });
  });
}
