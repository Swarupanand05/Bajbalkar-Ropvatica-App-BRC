import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ropvatika_consultant/core/network/api_client.dart';
import 'package:ropvatika_consultant/core/services/local_storage.dart';
import 'package:ropvatika_consultant/core/theme/consultant_theme.dart';
import 'package:ropvatika_consultant/features/auth/screens/otp_verification_screen.dart';
import 'package:ropvatika_consultant/features/auth/state/auth_notifier.dart';
import 'package:ropvatika_consultant/features/home/main_navigation_screen.dart';
import 'package:ropvatika_consultant/features/profile/consultant_profile_screen.dart';
import 'package:ropvatika_consultant/features/triage/state/triage_notifier.dart';
import 'package:ropvatika_consultant/main.dart';

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> store = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      store[key];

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
      store[key] = value;
    } else {
      store.remove(key);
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
    store.remove(key);
  }
}

class _FakeAuthBackendAdapter implements HttpClientAdapter {
  int sessionCounter = 0;
  final List<String> revokedRefreshTokens = [];
  final List<String> refreshRequests = [];
  bool failLogoutNetwork = false;
  bool expireNextAccess = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    final body = options.data is Map ? Map<String, dynamic>.from(options.data) : <String, dynamic>{};

    if (path.endsWith('/api/auth/otp/send')) {
      return ResponseBody.fromString('{"message":"OTP dispatched"}', 200,
          headers: {Headers.contentTypeHeader: ['application/json']});
    }

    if (path.endsWith('/api/auth/otp/verify')) {
      sessionCounter++;
      return ResponseBody.fromString(
        jsonEncode({
          'accessToken': 'synth_access_token_$sessionCounter',
          'refreshToken': 'synth_refresh_token_$sessionCounter',
          'user': {
            'id': 'consultant_user_$sessionCounter',
            'role': 'BRCAdmin',
          },
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (path.endsWith('/api/auth/token/refresh')) {
      final oldRefresh = body['refreshToken']?.toString() ?? '';
      refreshRequests.add('$oldRefresh|${body['deviceId']}');
      return ResponseBody.fromString(
        jsonEncode({
          'accessToken': 'synth_access_refreshed_$sessionCounter',
          'refreshToken': 'synth_refresh_rotated_$sessionCounter',
          'user': {
            'id': 'consultant_user_$sessionCounter',
            'role': 'BRCAdmin',
          },
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (path.endsWith('/api/auth/logout')) {
      if (failLogoutNetwork) {
        return ResponseBody.fromString('{"error":"offline"}', 503,
            headers: {Headers.contentTypeHeader: ['application/json']});
      }
      final rt = body['refreshToken']?.toString() ?? '';
      if (rt.isNotEmpty) {
        revokedRefreshTokens.add(rt);
      }
      return ResponseBody.fromString('', 204);
    }

    if (path.endsWith('/api/advisory/tickets/shared-inbox')) {
      if (expireNextAccess) {
        expireNextAccess = false;
        return ResponseBody.fromString('{"error":"expired"}', 401,
            headers: {Headers.contentTypeHeader: ['application/json']});
      }
      return ResponseBody.fromString('[]', 200,
          headers: {Headers.contentTypeHeader: ['application/json']});
    }

    return ResponseBody.fromString('{}', 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

Widget _mountConsultantApp({
  required LocalStorage storage,
  required ConsultantApiClient apiClient,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
      ChangeNotifierProvider(create: (_) => TriageNotifier(apiClient: apiClient)),
    ],
    child: BajbaLkarConsultantApp(storage: storage),
  );
}

Future<void> _settleFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  setUpAll(() {
    ConsultantTheme.useSystemFonts = true;
  });

  tearDownAll(() {
    ConsultantTheme.useSystemFonts = false;
  });

  group('Consultant Full Session Lifecycle (Login -> Refresh -> Logout -> Cold Restart -> Re-login)', () {
    testWidgets('Completes full login, refresh, UI logout revocation, cold restart unauthenticated state, and re-login',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final secure = _InMemorySecureStorage();
      final backend = _FakeAuthBackendAdapter();

      ConsultantApiClient createClient(LocalStorage s) {
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
        dio.httpClientAdapter = backend;
        final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
        refreshDio.httpClientAdapter = backend;
        return ConsultantApiClient(s, dio: dio, refreshDio: refreshDio);
      }

      // 1. Initial Cold Launch -> Unauthenticated LanguageSelectionScreen
      var storage = await LocalStorage.create(prefs: prefs, secureStorage: secure);
      expect(storage.isAuthenticated, isFalse);

      var client = createClient(storage);
      await tester.pumpWidget(_mountConsultantApp(storage: storage, apiClient: client));
      await _settleFrames(tester);

      expect(find.text('English'), findsOneWidget);

      // Navigate to PhoneLoginScreen and submit OTP
      await tester.tap(find.text('English'));
      await _settleFrames(tester);

      await tester.enterText(find.byType(TextFormField), '9822000099');
      await tester.tap(find.text('Send OTP'));
      await _settleFrames(tester);

      // Enter 6-digit synthetic OTP across the 6 OTP inputs (triggers auto verifyOtp)
      final otpFields = find.descendant(
        of: find.byType(OtpVerificationScreen),
        matching: find.byType(TextField),
      );
      expect(otpFields, findsNWidgets(6));
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpFields.at(i), '${i + 1}');
        await tester.pump();
      }
      await _settleFrames(tester);

      // Assert Login & Persisted Session in SecureStorage (none in SharedPreferences)
      expect(find.byType(MainNavigationScreen), findsOneWidget);
      expect(storage.isAuthenticated, isTrue);
      expect(storage.accessToken, 'synth_access_token_1');
      expect(storage.refreshToken, 'synth_refresh_token_1');
      expect(await secure.read(key: 'access_token'), 'synth_access_token_1');
      expect(await secure.read(key: 'refresh_token'), 'synth_refresh_token_1');
      expect(prefs.getString('access_token'), isNull);
      expect(prefs.getString('refresh_token'), isNull);
      expect(prefs.getString('user_role'), 'BRCAdmin');

      // 2. Access-Token Refresh under expired access token (use runAsync for Dio real timer/stream handling)
      backend.expireNextAccess = true;
      final inboxResp = await tester.runAsync(() => client.get('/api/advisory/tickets/shared-inbox'));
      expect(inboxResp?.statusCode, 200);
      expect(backend.refreshRequests, ['synth_refresh_token_1|consultant_app']);
      expect(storage.accessToken, 'synth_access_refreshed_1');
      expect(storage.refreshToken, 'synth_refresh_rotated_1');

      // 3. UI Logout via Profile -> Sign Out button
      await tester.tap(find.text('Profile'));
      await _settleFrames(tester);
      expect(find.byType(ConsultantProfileScreen), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await _settleFrames(tester);
      await tester.tap(find.text('Sign Out'));
      await _settleFrames(tester);

      // 4 & 5. Server revocation + Local token deletion + Session state reset
      expect(backend.revokedRefreshTokens, ['synth_refresh_rotated_1']);
      expect(storage.isAuthenticated, isFalse);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(storage.userId, isNull);
      expect(await secure.read(key: 'access_token'), isNull);
      expect(await secure.read(key: 'refresh_token'), isNull);
      expect(prefs.getString('user_role'), isNull);
      expect(find.text('English'), findsOneWidget);

      // 6. Cold Application Restart -> Must remain unauthenticated at LanguageSelectionScreen
      await tester.pumpWidget(const SizedBox.shrink());
      await _settleFrames(tester);
      storage = await LocalStorage.create(prefs: prefs, secureStorage: secure);
      expect(storage.isAuthenticated, isFalse);
      client = createClient(storage);
      await tester.pumpWidget(_mountConsultantApp(storage: storage, apiClient: client));
      await _settleFrames(tester);
      expect(find.text('English'), findsOneWidget);
      expect(find.byType(MainNavigationScreen), findsNothing);

      // 7. Re-Login after Logout -> Fresh session tokens persisted cleanly
      await tester.tap(find.text('English'));
      await _settleFrames(tester);
      await tester.enterText(find.byType(TextFormField), '9822000099');
      await tester.tap(find.text('Send OTP'));
      await _settleFrames(tester);

      final otpFields2 = find.descendant(
        of: find.byType(OtpVerificationScreen),
        matching: find.byType(TextField),
      );
      expect(otpFields2, findsNWidgets(6));
      for (int i = 0; i < 6; i++) {
        await tester.enterText(otpFields2.at(i), '${i + 1}');
        await tester.pump();
      }
      await _settleFrames(tester);

      expect(find.byType(MainNavigationScreen), findsOneWidget);
      expect(storage.isAuthenticated, isTrue);
      expect(storage.accessToken, 'synth_access_token_2');
      expect(storage.refreshToken, 'synth_refresh_token_2');
      expect(await secure.read(key: 'refresh_token'), 'synth_refresh_token_2');
    });

    test('AuthNotifier.logout clears local secure storage and user metadata even if server revocation fails', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final secure = _InMemorySecureStorage();
      final storage = await LocalStorage.create(prefs: prefs, secureStorage: secure);
      await storage.saveAuth(
        accessToken: 'offline_access',
        refreshToken: 'offline_refresh',
        userId: 'consultant_offline_1',
        role: 'Consultant',
      );

      final backend = _FakeAuthBackendAdapter()..failLogoutNetwork = true;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      dio.httpClientAdapter = backend;
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      refreshDio.httpClientAdapter = backend;

      final notifier = AuthNotifier(
        apiClient: ConsultantApiClient(storage, dio: dio, refreshDio: refreshDio),
        storage: storage,
      );
      expect(notifier.isAuthenticated, isTrue);

      await notifier.logout();

      expect(notifier.isAuthenticated, isFalse);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(storage.userId, isNull);
      expect(await secure.read(key: 'access_token'), isNull);
      expect(await secure.read(key: 'refresh_token'), isNull);
    });
  });
}
