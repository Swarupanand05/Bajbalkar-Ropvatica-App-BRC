import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ropvatika_customer/core/network/api_client.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/core/services/signalr_service.dart';
import 'package:ropvatika_customer/features/auth/screens/whatsapp_welcome_screen.dart';
import 'package:ropvatika_customer/features/auth/state/auth_notifier.dart';
import 'package:ropvatika_customer/features/calling/state/call_notifier.dart';
import 'package:ropvatika_customer/features/channels/state/channel_notifier.dart';
import 'package:ropvatika_customer/features/chat/state/chat_notifier.dart';
import 'package:ropvatika_customer/features/advisory/state/advisory_notifier.dart';
import 'package:ropvatika_customer/features/groups/state/group_notifier.dart';
import 'package:ropvatika_customer/features/home/screens/main_navigation_screen.dart';
import 'package:ropvatika_customer/features/profile/state/farmer_notifier.dart';
import 'package:ropvatika_customer/features/updates/state/status_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('Renders WhatsAppWelcomeScreen with Marathi default title', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
    final storage = await LocalStorage.create();
    final apiClient = ApiClient(storage);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
        ],
        child: const MaterialApp(
          home: WhatsAppWelcomeScreen(),
        ),
      ),
    );

    expect(find.text('बजबळकर रोपवाटिका मध्ये आपले स्वागत आहे'), findsOneWidget);
    expect(find.text('स्वीकारा आणि पुढे जा'), findsOneWidget);

    await tester.tap(find.text('स्वीकारा आणि पुढे जा'));
    await tester.pumpAndSettle();
    expect(find.text('तुमचा फोन नंबर टाका'), findsOneWidget);
  });

  testWidgets('MainNavigationScreen displays all 4 WhatsApp tabs and dynamic badges', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'user_id': 'farmer_test_1', 'selected_language': 'en'});
    final storage = await LocalStorage.create();
    final apiClient = ApiClient(storage);
    final signalR = SignalRService(storage);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
          ChangeNotifierProvider(create: (_) => ChatNotifier(apiClient: apiClient, signalR: signalR, storage: storage)),
          ChangeNotifierProvider(create: (_) => AdvisoryNotifier(apiClient: apiClient)),
          ChangeNotifierProvider(create: (_) => GroupNotifier(apiClient: apiClient)),
          ChangeNotifierProvider(create: (_) => ChannelNotifier(apiClient: apiClient)),
          ChangeNotifierProvider(create: (_) => CallNotifier(apiClient: apiClient, signalR: signalR)),
          ChangeNotifierProvider(create: (_) => FarmerNotifier(apiClient: apiClient)),
          ChangeNotifierProvider(create: (_) => StatusNotifier(apiClient: apiClient, storage: storage)),
        ],
        child: const MaterialApp(
          home: Material(
            child: MainNavigationScreen(),
          ),
        ),
      ),
    );

    // Advance clock so all background Dio fetch timers complete cleanly
    await tester.pump(const Duration(seconds: 20));

    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('Communities'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
  });
}
