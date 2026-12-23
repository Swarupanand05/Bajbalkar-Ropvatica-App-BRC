import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ropvatika_customer/core/network/api_client.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/features/auth/screens/otp_verification_screen.dart';
import 'package:ropvatika_customer/features/auth/screens/phone_login_screen.dart';
import 'package:ropvatika_customer/features/auth/state/auth_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Phase 9 — Security Label Audit Tests', () {
    testWidgets('PhoneLoginScreen displays "Secure & Encrypted" in English and never claims E2EE', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final apiClient = ApiClient(storage);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
          ],
          child: const MaterialApp(
            home: PhoneLoginScreen(),
          ),
        ),
      );

      // Must find legally accurate transport encryption label
      expect(find.text('Secure & Encrypted'), findsOneWidget);
      // Must NOT claim consumer End-to-End Encrypted on OTP auth screen
      expect(find.text('End-to-End Encrypted'), findsNothing);
    });

    testWidgets('PhoneLoginScreen displays "सुरक्षित व एन्क्रिप्टेड" in Marathi and never claims E2EE', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final apiClient = ApiClient(storage);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
          ],
          child: const MaterialApp(
            home: PhoneLoginScreen(),
          ),
        ),
      );

      expect(find.text('सुरक्षित व एन्क्रिप्टेड'), findsOneWidget);
      expect(find.text('सुरक्षित व एंड-टू-एंड एन्क्रिप्टेड'), findsNothing);
    });
  });

  group('Phase 6 & 8 — Error Mapping and Cooldown Resilience Tests', () {
    testWidgets('OtpVerificationScreen initializes with active 30s resend cooldown', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final apiClient = ApiClient(storage);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
          ],
          child: const MaterialApp(
            home: OtpVerificationScreen(phoneNumber: '9168531107'),
          ),
        ),
      );

      // Button should initially display countdown e.g. "Resend (30s)"
      expect(find.textContaining('Resend (30s)'), findsOneWidget);

      // Advance clock by 10 seconds
      await tester.pump(const Duration(seconds: 10));
      expect(find.textContaining('Resend (20s)'), findsOneWidget);

      // Advance clock past 30 seconds
      await tester.pump(const Duration(seconds: 21));
      expect(find.text('Resend'), findsOneWidget);
    });

    testWidgets('OtpVerificationScreen cooldown in Marathi renders countdown correctly', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final apiClient = ApiClient(storage);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
          ],
          child: const MaterialApp(
            home: OtpVerificationScreen(phoneNumber: '9168531107'),
          ),
        ),
      );

      expect(find.textContaining('पुन्हा पाठवा (३० से.)'), findsNothing); // Checks format with digits
      expect(find.textContaining('पुन्हा पाठवा (30 से.)'), findsOneWidget);
    });
  });
}
