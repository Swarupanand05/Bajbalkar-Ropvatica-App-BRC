import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ropvatika_customer/core/services/app_startup_service.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/core/network/api_client.dart';
import 'package:ropvatika_customer/features/auth/screens/app_splash_screen.dart';
import 'package:ropvatika_customer/features/auth/state/auth_notifier.dart';

class MockInterceptorSuccess extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.path.contains('/api/users/me')) {
      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {'id': 'test_user_01', 'name': 'Kisan Farmer'},
        ),
      );
    }
    return handler.next(options);
  }
}

class MockInterceptorAuth401 extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.path.contains('/api/users/me')) {
      return handler.reject(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 401,
            data: {'error': 'Unauthorized'},
          ),
          type: DioExceptionType.badResponse,
        ),
      );
    }
    return handler.next(options);
  }
}

class MockInterceptorConnectionError extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.path.contains('/api/users/me')) {
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: 'Connection refused: Docker service offline',
        ),
      );
    }
    return handler.next(options);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppStartupService State Machine & Lifecycle Tests', () {
    test('1. First-time launch (unauthenticated) transitions to unauthenticated', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorage.create();
      final startup = AppStartupService.testInstance(storage: storage);

      expect(startup.status, AppStartupStatus.coldStart);
      expect(startup.isInitialized, false);

      await startup.initialize(preloadedStorage: storage);

      expect(startup.status, AppStartupStatus.unauthenticated);
      expect(startup.isInitialized, true);
      expect(startup.storage?.isAuthenticated, false);

      // Verify logout followed by offline relaunch stays unauthenticated
      await startup.logout();
      expect(startup.status, AppStartupStatus.unauthenticated);
      expect(storage.isAuthenticated, false);
    });

    test('2. Idempotency: multiple initialize() calls execute only once', () async {
      SharedPreferences.setMockInitialValues({'access_token': 'valid_token_123', 'user_id': 'u1'});
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorSuccess());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      // Call twice concurrently
      final f1 = startup.initialize(preloadedStorage: storage);
      final f2 = startup.initialize(preloadedStorage: storage);
      await Future.wait([f1, f2]);

      expect(startup.status, AppStartupStatus.authenticated);
      expect(startup.isInitialized, true);

      // Repeated third call after completion must be ignored
      await startup.initialize(preloadedStorage: storage);
      expect(startup.status, AppStartupStatus.authenticated);
    });

    test('3. Valid saved session transitions to authenticated', () async {
      SharedPreferences.setMockInitialValues({'access_token': 'valid_token_123', 'user_id': 'u1'});
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorSuccess());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await startup.initialize(preloadedStorage: storage);

      expect(startup.status, AppStartupStatus.authenticated);
      expect(startup.isInitialized, true);
      expect(startup.diagnostics.any((d) => d.stage == 'session_verified_valid'), true);
    });

    test('4. Expired token (401) clears storage and transitions to unauthenticated', () async {
      // Case A: Token rejected by server with HTTP 401
      SharedPreferences.setMockInitialValues({'access_token': 'rejected_token_401', 'user_id': 'u1'});
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorAuth401());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await startup.initialize(preloadedStorage: storage);

      expect(startup.status, AppStartupStatus.unauthenticated);
      expect(storage.isAuthenticated, false);
      expect(startup.diagnostics.any((d) => d.stage == 'session_token_expired'), true);

      // Case B: Token expired locally via JWT check
      SharedPreferences.setMockInitialValues({'access_token': 'local_expired_jwt', 'user_id': 'u2'});
      final storageB = await LocalStorage.create();
      final startupB = AppStartupService.testInstance(storage: storageB, apiClient: client);
      await startupB.initialize(preloadedStorage: storageB);

      expect(startupB.status, AppStartupStatus.unauthenticated);
      expect(storageB.isAuthenticated, false);
      expect(startupB.diagnostics.any((d) => d.stage == 'session_token_expired_locally'), true);

      // Case C: Corrupted / invalid credentials
      SharedPreferences.setMockInitialValues({'access_token': 'corrupted_token_payload', 'user_id': 'u3'});
      final storageC = await LocalStorage.create();
      final startupC = AppStartupService.testInstance(storage: storageC, apiClient: client);
      await startupC.initialize(preloadedStorage: storageC);

      expect(startupC.status, AppStartupStatus.unauthenticated);
      expect(storageC.isAuthenticated, false);
    });

    test('5. Backend offline / connection error transitions to offline mode without logout', () async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'cached_valid_token',
        'user_id': 'farmer_offline_01',
        'user_name': 'Ramesh Patil',
      });
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorConnectionError());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await startup.initialize(preloadedStorage: storage);

      // Crucial: Must NOT log out the customer when offline!
      expect(startup.status, AppStartupStatus.offline);
      expect(storage.isAuthenticated, true);
      expect(storage.userName, 'Ramesh Patil');
      expect(startup.diagnostics.any((d) => d.stage == 'session_offline_mode'), true);
    });

    test('6. Diagnostics do not leak sensitive information', () async {
      SharedPreferences.setMockInitialValues({'access_token': 'sensitive_jwt_secret_token_12345'});
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorSuccess());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await startup.initialize(preloadedStorage: storage);

      for (final entry in startup.diagnostics) {
        final repr = entry.toString();
        expect(repr.contains('sensitive_jwt_secret_token_12345'), false);
        expect(repr.contains('password'), false);
      }
    });
  });

  group('AppSplashScreen Widget & Navigation Regression Tests', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
    });

    testWidgets('Renders splash UI in light mode cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorage.create();
      final startup = AppStartupService.testInstance(storage: storage);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: AppSplashScreen(
            storage: storage,
            startupService: startup,
            onFinished: () {},
          ),
        ),
      );

      expect(find.text('बजबळकर रोपवाटिका & कन्सल्टन्सी'), findsOneWidget);
      expect(find.text('BAJBALKAR AGRO'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('Renders splash UI in dark mode without white flash', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorage.create();
      final startup = AppStartupService.testInstance(storage: storage);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: AppSplashScreen(
            storage: storage,
            startupService: startup,
            onFinished: () {},
          ),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      // Dark mode background must match AppColors.backgroundDark
      expect(scaffold.backgroundColor, const Color(0xFF0B141A));
      expect(find.text('बजबळकर रोपवाटिका & कन्सल्टन्सी'), findsOneWidget);
    });

    testWidgets('Navigates to /welcome when unauthenticated', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: client, storage: storage)),
          ],
          child: MaterialApp(
            home: AppSplashScreen(
              storage: storage,
              startupService: startup,
            ),
            routes: {
              '/welcome': (_) => const Scaffold(body: Text('Welcome Screen Arrived')),
              '/home': (_) => const Scaffold(body: Text('Home Screen Arrived')),
            },
          ),
        ),
      );

      // Trigger initialization
      await startup.initialize(preloadedStorage: storage);
      await tester.pumpAndSettle();

      expect(find.text('Welcome Screen Arrived'), findsOneWidget);
      expect(find.text('Home Screen Arrived'), findsNothing);
    });

    testWidgets('Navigates to /home when authenticated', (tester) async {
      SharedPreferences.setMockInitialValues({'access_token': 'valid_token', 'user_id': 'u1'});
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorSuccess());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: client, storage: storage)),
          ],
          child: MaterialApp(
            home: AppSplashScreen(
              storage: storage,
              startupService: startup,
            ),
            routes: {
              '/welcome': (_) => const Scaffold(body: Text('Welcome Screen Arrived')),
              '/home': (_) => const Scaffold(body: Text('Home Screen Arrived')),
            },
          ),
        ),
      );

      // Execute postFrameCallback and allow future & route transition to complete
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Home Screen Arrived'), findsOneWidget);
      expect(find.text('Welcome Screen Arrived'), findsNothing);
    });

    testWidgets('Preserves Biometric Lock Guard when navigating to /home', (tester) async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'valid_token',
        'user_id': 'u1',
        'biometric_app_lock_enabled': true,
      });
      final storage = await LocalStorage.create();
      final client = ApiClient(storage);
      client.dio.interceptors.insert(0, MockInterceptorSuccess());
      final startup = AppStartupService.testInstance(storage: storage, apiClient: client);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: client, storage: storage)),
          ],
          child: MaterialApp(
            home: AppSplashScreen(
              storage: storage,
              startupService: startup,
            ),
            routes: {
              '/welcome': (_) => const Scaffold(body: Text('Welcome Screen Arrived')),
              '/home': (_) => startup.isAppLocked
                  ? const Scaffold(body: Text('Biometric Lock Screen Active'))
                  : const Scaffold(body: Text('Main Navigation Dashboard')),
            },
          ),
        ),
      );

      // Execute postFrameCallback and allow future & route transition to complete
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      // Guard test: BiometricLockScreen MUST be visible!
      expect(find.text('Biometric Lock Screen Active'), findsOneWidget);
      expect(find.text('Main Navigation Dashboard'), findsNothing);
    });
  });
}
