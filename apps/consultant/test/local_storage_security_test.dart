import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ropvatika_consultant/core/network/api_client.dart';
import 'package:ropvatika_consultant/core/services/local_storage.dart';
import 'package:ropvatika_consultant/features/auth/state/auth_notifier.dart';

class FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _data = {};
  bool throwOnRead = false;

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnRead) {
      throw Exception('Keystore unavailable');
    }
    return _data[key];
  }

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
}

class _StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  _StubAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Consultant LocalStorage Security, Restart, Refresh & Logout Tests', () {
    test('Migrates legacy plaintext tokens from SharedPreferences to secure storage and purges cleartext keys', () async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'legacy_consultant_access_jwt',
        'refresh_token': 'legacy_consultant_refresh_token',
        'user_id': 'consultant_001',
        'user_role': 'Consultant',
      });

      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();

      final storage = await LocalStorage.create(
        prefs: prefs,
        secureStorage: fakeSecure,
      );

      expect(storage.accessToken, 'legacy_consultant_access_jwt');
      expect(storage.refreshToken, 'legacy_consultant_refresh_token');
      expect(storage.isAuthenticated, isTrue);
      expect(storage.userRole, 'Consultant');

      expect(await fakeSecure.read(key: 'access_token'), 'legacy_consultant_access_jwt');
      expect(await fakeSecure.read(key: 'refresh_token'), 'legacy_consultant_refresh_token');
      expect(prefs.getString('access_token'), isNull);
      expect(prefs.getString('refresh_token'), isNull);
    });

    test('Persists across simulated app restart without SharedPreferences token storage and fails closed if keystore errors', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();

      final initial = await LocalStorage.create(prefs: prefs, secureStorage: fakeSecure);
      await initial.saveAuth(
        accessToken: 'persisted_access_123',
        refreshToken: 'persisted_refresh_456',
        userId: 'consultant_restart_1',
        role: 'BRCAdmin',
      );

      // Simulate cold app restart reading from persistent stores
      final restarted = await LocalStorage.create(prefs: prefs, secureStorage: fakeSecure);
      expect(restarted.isAuthenticated, isTrue);
      expect(restarted.accessToken, 'persisted_access_123');
      expect(restarted.refreshToken, 'persisted_refresh_456');
      expect(restarted.userId, 'consultant_restart_1');
      expect(restarted.userRole, 'BRCAdmin');
      expect(prefs.getString('access_token'), isNull);

      // Simulate unreadable Keystore -> fail closed (unauthenticated)
      fakeSecure.throwOnRead = true;
      final failedStorage = await LocalStorage.create(prefs: prefs, secureStorage: fakeSecure);
      expect(failedStorage.isAuthenticated, isFalse);
      expect(failedStorage.accessToken, isNull);
      expect(failedStorage.refreshToken, isNull);
    });

    test('ConsultantApiClient refreshes expired access token with deviceId and replays request', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();
      final storage = await LocalStorage.create(prefs: prefs, secureStorage: fakeSecure);
      await storage.saveAuth(
        accessToken: 'expired_access_token',
        refreshToken: 'valid_refresh_token',
        userId: 'consultant_99',
        role: 'Consultant',
      );

      int apiCalls = 0;
      Map<String, dynamic>? refreshPayload;

      final mainDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      mainDio.httpClientAdapter = _StubAdapter((options) async {
        apiCalls++;
        if (options.headers['Authorization'] == 'Bearer expired_access_token') {
          return ResponseBody.fromString('{"error":"expired"}', 401, headers: {
            Headers.contentTypeHeader: ['application/json'],
          });
        }
        return ResponseBody.fromString('{"tickets":[]}', 200, headers: {
          Headers.contentTypeHeader: ['application/json'],
        });
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      refreshDio.httpClientAdapter = _StubAdapter((options) async {
        refreshPayload = options.data as Map<String, dynamic>?;
        return ResponseBody.fromString(
          '{"accessToken":"new_access_token","refreshToken":"new_refresh_token","user":{"id":"consultant_99","role":"BRCAdmin"}}',
          200,
          headers: {Headers.contentTypeHeader: ['application/json']},
        );
      });

      final client = ConsultantApiClient(storage, dio: mainDio, refreshDio: refreshDio);
      final response = await client.get('/api/advisory/tickets');

      expect(response.statusCode, 200);
      expect(apiCalls, 2);
      expect(refreshPayload?['refreshToken'], 'valid_refresh_token');
      expect(refreshPayload?['deviceId'], 'consultant_app');
      expect(storage.accessToken, 'new_access_token');
      expect(storage.refreshToken, 'new_refresh_token');
      expect(storage.userRole, 'BRCAdmin');
    });

    test('ConsultantApiClient clears auth on refresh expiry and AuthNotifier.logout revokes server session', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeSecure = FakeSecureStorage();
      final storage = await LocalStorage.create(prefs: prefs, secureStorage: fakeSecure);
      await storage.saveAuth(
        accessToken: 'active_access_token',
        refreshToken: 'expired_refresh_token',
        userId: 'consultant_100',
        role: 'Consultant',
      );

      final failingRefreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      failingRefreshDio.httpClientAdapter = _StubAdapter((_) async =>
          ResponseBody.fromString('{"error":"expired"}', 401));

      final failingMainDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      failingMainDio.httpClientAdapter = _StubAdapter((_) async =>
          ResponseBody.fromString('{"error":"unauthorized"}', 401));

      final expiringClient = ConsultantApiClient(storage, dio: failingMainDio, refreshDio: failingRefreshDio);
      await expectLater(expiringClient.get('/api/advisory/tickets'), throwsA(isA<DioException>()));
      expect(storage.isAuthenticated, isFalse);
      expect(await fakeSecure.read(key: 'refresh_token'), isNull);

      // Verify explicit AuthNotifier.logout posts refreshToken to /api/auth/logout and purges tokens
      await storage.saveAuth(
        accessToken: 'logout_access',
        refreshToken: 'logout_refresh',
        userId: 'consultant_101',
      );
      String? loggedOutPath;
      Map<String, dynamic>? loggedOutBody;
      final logoutDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      logoutDio.httpClientAdapter = _StubAdapter((options) async {
        loggedOutPath = options.path;
        loggedOutBody = options.data as Map<String, dynamic>?;
        return ResponseBody.fromString('', 204);
      });

      final notifier = AuthNotifier(
        apiClient: ConsultantApiClient(storage, dio: logoutDio, refreshDio: failingRefreshDio),
        storage: storage,
      );
      await notifier.logout();

      expect(loggedOutPath, endsWith('/api/auth/logout'));
      expect(loggedOutBody?['refreshToken'], 'logout_refresh');
      expect(notifier.isAuthenticated, isFalse);
      expect(await fakeSecure.read(key: 'access_token'), isNull);
    });
  });
}
