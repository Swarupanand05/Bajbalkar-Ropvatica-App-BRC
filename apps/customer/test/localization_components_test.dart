import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ropvatika_customer/core/network/api_client.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/core/services/signalr_service.dart';
import 'package:ropvatika_customer/features/auth/screens/companion_qr_screen.dart';
import 'package:ropvatika_customer/features/auth/screens/language_selection_screen.dart';
import 'package:ropvatika_customer/features/auth/screens/permissions_prompt_screen.dart';
import 'package:ropvatika_customer/features/auth/state/auth_notifier.dart';
import 'package:ropvatika_customer/features/calling/state/call_notifier.dart';
import 'package:ropvatika_customer/features/channels/state/channel_notifier.dart';
import 'package:ropvatika_customer/features/chat/screens/chat_backup_screen.dart';
import 'package:ropvatika_customer/features/chat/screens/chat_list_screen.dart';
import 'package:ropvatika_customer/features/chat/state/chat_notifier.dart';
import 'package:ropvatika_customer/features/advisory/state/advisory_notifier.dart';
import 'package:ropvatika_customer/features/groups/state/group_notifier.dart';
import 'dart:io';
import 'package:ropvatika_customer/features/profile/screens/appearance_settings_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/accessibility_settings_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/linked_devices_screen.dart';
import 'package:ropvatika_customer/features/calling/screens/create_call_link_screen.dart';
import 'package:ropvatika_customer/features/auth/screens/whatsapp_welcome_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/consultant_crm_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/notifications_settings_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/privacy_settings_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/settings_screen.dart';
import 'package:ropvatika_customer/features/profile/screens/storage_data_settings_screen.dart';
import 'package:ropvatika_customer/features/profile/state/farmer_notifier.dart';
import 'package:ropvatika_customer/features/updates/state/status_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildTestApp({required Widget child, required LocalStorage storage, required ApiClient apiClient, SignalRService? signalR}) {
  final sig = signalR ?? SignalRService(storage);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
      ChangeNotifierProvider(create: (_) => ChatNotifier(apiClient: apiClient, signalR: sig, storage: storage)),
      ChangeNotifierProvider(create: (_) => AdvisoryNotifier(apiClient: apiClient)),
      ChangeNotifierProvider(create: (_) => GroupNotifier(apiClient: apiClient)),
      ChangeNotifierProvider(create: (_) => ChannelNotifier(apiClient: apiClient)),
      ChangeNotifierProvider(create: (_) => CallNotifier(apiClient: apiClient, signalR: sig)),
      ChangeNotifierProvider(create: (_) => FarmerNotifier(apiClient: apiClient)),
      ChangeNotifierProvider(create: (_) => StatusNotifier(apiClient: apiClient, storage: storage)),
    ],
    child: MaterialApp(
      home: Material(child: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('1. SettingsScreen Localization Tests', () {
    testWidgets('SettingsScreen renders pure English without bilingual brackets', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'en', 'user_id': 'farmer_1'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const SettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Chats & Backup'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Linked devices'), findsOneWidget);
      expect(find.text('Broadcasts'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Storage and data'), findsOneWidget);
      expect(find.text('Privacy & Security'), findsOneWidget);
      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.text('App language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Version 2.4.0'), findsOneWidget);

      // Check that bracketed Marathi text was removed
      expect(find.textContaining('जोडलेली उपकरणे'), findsNothing);
      expect(find.textContaining('डिव्हाइस भाषा'), findsNothing);
      expect(find.textContaining('नवीनतम'), findsNothing);
    });

    testWidgets('SettingsScreen renders pure Marathi', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'mr', 'user_id': 'farmer_1'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const SettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('सेटिंग्ज'), findsOneWidget);
      expect(find.text('गप्पा आणि बॅकअप'), findsOneWidget);
      expect(find.text('देखावा'), findsOneWidget);
      expect(find.text('जोडलेली उपकरणे'), findsOneWidget);
      expect(find.text('ब्रॉडकास्ट'), findsOneWidget);
      expect(find.text('सूचना'), findsOneWidget);
      expect(find.text('स्टोरेज आणि डेटा'), findsOneWidget);
      expect(find.text('गोपनीयता व सुरक्षा'), findsOneWidget);
      expect(find.text('सुलभता'), findsOneWidget);
      expect(find.text('ॲपची भाषा'), findsOneWidget);
      expect(find.text('मराठी'), findsOneWidget);
      expect(find.text('आवृत्ती २.४.०'), findsOneWidget);
    });
  });

  group('2. PrivacySettingsScreen Localization Tests', () {
    testWidgets('PrivacySettingsScreen renders pure English without (Blue ticks) or (Fingerprint)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const PrivacySettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Privacy & Security'), findsOneWidget);
      expect(find.text('Who can see my personal info'), findsOneWidget);
      expect(find.text('Last seen and online'), findsOneWidget);
      expect(find.text('Profile photo'), findsOneWidget);
      expect(find.text('Read receipts'), findsOneWidget);
      expect(find.text('Disappearing messages'), findsOneWidget);
      expect(find.text('Biometric App Lock'), findsOneWidget);
      expect(find.text('Blocked contacts'), findsOneWidget);

      expect(find.textContaining('Blue ticks'), findsNothing);
      expect(find.textContaining('Fingerprint / Face ID'), findsNothing);
    });

    testWidgets('PrivacySettingsScreen renders pure Marathi', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const PrivacySettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('गोपनीयता आणि सुरक्षा'), findsOneWidget);
      expect(find.text('माझी वैयक्तिक माहिती कोण पाहू शकते'), findsOneWidget);
      expect(find.text('शेवटचे पाहिले आणि ऑनलाइन'), findsOneWidget);
      expect(find.text('प्रोफाइल फोटो'), findsOneWidget);
      expect(find.text('वाचल्याची पोच'), findsOneWidget);
      expect(find.text('गायब होणारे संदेश'), findsOneWidget);
      expect(find.text('बायोमेट्रिक अ‍ॅप लॉक'), findsOneWidget);
      expect(find.text('ब्लॉक केलेले संपर्क'), findsOneWidget);
    });
  });

  group('3. StorageDataSettingsScreen Localization Tests', () {
    testWidgets('StorageDataSettingsScreen renders pure English without (recommended)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const StorageDataSettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Storage and data'), findsOneWidget);
      expect(find.text('Manage storage'), findsOneWidget);
      expect(find.text('Network usage'), findsOneWidget);
      expect(find.text('Use less data for calls'), findsOneWidget);
      expect(find.text('Media auto-download'), findsOneWidget);
      expect(find.text('When using mobile data'), findsOneWidget);
      expect(find.text('When connected on Wi-Fi'), findsOneWidget);
      expect(find.text('When roaming'), findsOneWidget);
      expect(find.text('Auto'), findsOneWidget);
      expect(find.textContaining('Auto (recommended)'), findsNothing);
    });

    testWidgets('StorageDataSettingsScreen renders pure Marathi', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const StorageDataSettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('स्टोरेज आणि डेटा'), findsOneWidget);
      expect(find.text('स्टोरेज व्यवस्थापित करा'), findsOneWidget);
      expect(find.text('नेटवर्क वापर'), findsOneWidget);
      expect(find.text('कॉलसाठी कमी डेटा वापरा'), findsOneWidget);
      expect(find.text('मीडिया आपोआप डाउनलोड'), findsOneWidget);
      expect(find.text('मोबाइल डेटा वापरताना'), findsOneWidget);
      expect(find.text('वाय-फाय कनेक्ट असताना'), findsOneWidget);
      expect(find.text('रोमिंगवर असताना'), findsOneWidget);
      expect(find.text('स्वयंचलित'), findsOneWidget);
    });
  });

  group('4. NotificationsSettingsScreen Localization Tests', () {
    testWidgets('NotificationsSettingsScreen renders pure English without bracketed sound names', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const NotificationsSettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Conversation tones'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Ropvatika Chime'), findsOneWidget);
      expect(find.text('Agro Bell'), findsOneWidget);
      expect(find.text('BRC Melody'), findsOneWidget);
      expect(find.textContaining('Default (Ropvatika Chime)'), findsNothing);
    });

    testWidgets('NotificationsSettingsScreen renders pure Marathi', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const NotificationsSettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('सूचना'), findsOneWidget);
      expect(find.text('संभाषण ध्वनी'), findsOneWidget);
      expect(find.text('संदेश'), findsOneWidget);
      expect(find.text('ग्रुप्स'), findsOneWidget);
      expect(find.text('कॉल'), findsOneWidget);
    });
  });

  group('5. ChatBackupScreen Localization Tests', () {
    testWidgets('ChatBackupScreen renders pure English without bilingual brackets', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const ChatBackupScreen(), storage: storage, apiClient: api));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Chat Backup'), findsOneWidget);
      expect(find.text('Keep your chats safe'), findsOneWidget);
      expect(find.text('Last Backup'), findsOneWidget);
      expect(find.text('Back Up Now'), findsOneWidget);
      expect(find.text('Google Drive Settings'), findsOneWidget);
      expect(find.text('Google Account'), findsOneWidget);
      expect(find.text('Include Videos'), findsOneWidget);
      expect(find.text('End-to-End Encrypted'), findsOneWidget);

      expect(find.textContaining('स्थानिक (Local)'), findsNothing);
      expect(find.textContaining('Back Up Now)'), findsNothing);
    });

    testWidgets('ChatBackupScreen renders pure Marathi without English in brackets', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const ChatBackupScreen(), storage: storage, apiClient: api));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('चॅट बॅकअप'), findsOneWidget);
      expect(find.text('आपले चॅट सुरक्षित ठेवा'), findsOneWidget);
      expect(find.text('शेवटचा बॅकअप'), findsOneWidget);
      expect(find.text('आताच बॅकअप घ्या'), findsOneWidget);
      expect(find.text('गुगल ड्राइव्ह सेटिंग्ज'), findsOneWidget);
      expect(find.text('गुगल खाते'), findsOneWidget);
      expect(find.text('व्हिडिओ समाविष्ट करा'), findsOneWidget);
      expect(find.text('एंड-टू-एंड एन्क्रिप्टेड बॅकअप'), findsOneWidget);

      expect(find.textContaining('(Last Backup)'), findsNothing);
      expect(find.textContaining('(Google Drive)'), findsNothing);
    });
  });

  group('6. PermissionsPromptScreen Localization Tests', () {
    testWidgets('PermissionsPromptScreen renders pure English without bracketed translations', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const PermissionsPromptScreen(phoneNumber: '9822012345'), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Permissions Required'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Photos and Videos'), findsOneWidget);
      expect(find.text('Microphone'), findsOneWidget);
      expect(find.text('Contacts'), findsOneWidget);
      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Allow & Continue'), findsOneWidget);

      expect(find.textContaining('कॅमेरा (Camera)'), findsNothing);
      expect(find.textContaining('(Permissions Required)'), findsNothing);
    });

    testWidgets('PermissionsPromptScreen renders pure Marathi', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const PermissionsPromptScreen(phoneNumber: '9822012345'), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('परवानग्यांची आवश्यकता'), findsOneWidget);
      expect(find.text('कॅमेरा'), findsOneWidget);
      expect(find.text('फोटो आणि व्हिडिओ'), findsOneWidget);
      expect(find.text('मायक्रोफोन'), findsOneWidget);
      expect(find.text('संपर्क यादी'), findsOneWidget);
      expect(find.text('स्थान'), findsOneWidget);
      expect(find.text('सूचना'), findsOneWidget);
      expect(find.text('मान्य करा आणि पुढे जा'), findsOneWidget);
    });
  });

  group('7. ConsultantCrmScreen Localization Tests', () {
    testWidgets('ConsultantCrmScreen renders pure English without (CRM)', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const ConsultantCrmScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Farmer Directory'), findsOneWidget);
      expect(find.text('Search by ROP-ID, Name, or Village...'), findsOneWidget);
      expect(find.textContaining('(CRM)'), findsNothing);
    });

    testWidgets('ConsultantCrmScreen renders pure Marathi', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const ConsultantCrmScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('शेतकरी नोंदणी यादी'), findsOneWidget);
      expect(find.text('ROP-ID, नाव किंवा गावावरून शोधा...'), findsOneWidget);
    });
  });

  group('8. LanguageSelectionScreen & CompanionQrScreen Localization Tests', () {
    testWidgets('LanguageSelectionScreen renders cleanly without bracketed country names', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const LanguageSelectionScreen(isFromSettings: true), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('App language'), findsOneWidget);
      expect(find.text('Select Your Preferred Language'), findsOneWidget);
      expect(find.text('English'), findsWidgets);
      expect(find.text('मराठी'), findsOneWidget);
      expect(find.textContaining('(महाराष्ट्र)'), findsNothing);
      expect(find.textContaining('(Universal)'), findsNothing);
    });

    testWidgets('CompanionQrScreen renders cleanly without bracketed phone login text', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const CompanionQrScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Link as companion device'), findsOneWidget);
      expect(find.text('Link with phone number instead'), findsOneWidget);
      expect(find.textContaining('(फोन नंबरने लॉगिन करा)'), findsNothing);
    });
  });

  group('9. ChatListScreen Home Screen Title Exception Tests', () {
    testWidgets('ChatListScreen retains Marathi title बजबळकर रोपवाटिका even in English mode', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en', 'user_id': 'farmer_test_1'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const ChatListScreen(), storage: storage, apiClient: api));
      await tester.pump(const Duration(seconds: 1));

      // Title MUST remain in Marathi even though language is English
      expect(find.text('बजबळकर रोपवाटिका'), findsOneWidget);
      // Filter chips should be in English
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Unread'), findsOneWidget);
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Consultants'), findsOneWidget);
    });

    testWidgets('ChatListScreen retains Marathi title and Marathi chips in Marathi mode', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr', 'user_id': 'farmer_test_1'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const ChatListScreen(), storage: storage, apiClient: api));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('बजबळकर रोपवाटिका'), findsOneWidget);
      expect(find.text('सर्व'), findsOneWidget);
      expect(find.text('न वाचलेले'), findsOneWidget);
      expect(find.text('गट'), findsOneWidget);
      expect(find.text('सल्लागार'), findsOneWidget);
    });
  });

  group('10. AppearanceSettingsScreen Localization Tests', () {
    testWidgets('AppearanceSettingsScreen renders pure English without Marathi in brackets', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const AppearanceSettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Chat wallpaper'), findsOneWidget);
      expect(find.text('Font size'), findsOneWidget);
      expect(find.textContaining('('), findsNothing);
    });

    testWidgets('AppearanceSettingsScreen renders pure Marathi', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const AppearanceSettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('देखावा'), findsOneWidget);
      expect(find.text('थीम'), findsOneWidget);
      expect(find.text('चॅट वॉलपेपर'), findsOneWidget);
      expect(find.text('फॉन्ट आकार'), findsOneWidget);
    });
  });

  group('11. AccessibilitySettingsScreen Localization Tests', () {
    testWidgets('AccessibilitySettingsScreen renders pure English', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const AccessibilitySettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.text('Vision & Readability'), findsOneWidget);
      expect(find.text('High Contrast Mode'), findsOneWidget);
      expect(find.text('Bold Text'), findsOneWidget);
    });

    testWidgets('AccessibilitySettingsScreen renders pure Marathi', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const AccessibilitySettingsScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('सुलभता'), findsOneWidget);
      expect(find.text('दृष्टी व सुवाच्यता'), findsOneWidget);
      expect(find.text('हाय कॉन्ट्रास्ट मोड'), findsOneWidget);
      expect(find.text('ठळक मजकूर'), findsOneWidget);
    });
  });

  group('12. LinkedDevicesScreen Localization Tests', () {
    testWidgets('LinkedDevicesScreen renders pure English without bilingual brackets', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const LinkedDevicesScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Linked devices'), findsOneWidget);
      expect(find.text('Link a device'), findsOneWidget);
    });

    testWidgets('LinkedDevicesScreen renders pure Marathi', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const LinkedDevicesScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('जोडलेली उपकरणे'), findsOneWidget);
      expect(find.text('डिव्हाइस जोडा'), findsOneWidget);
    });
  });

  group('13. CreateCallLinkScreen Localization Tests', () {
    testWidgets('CreateCallLinkScreen renders pure English without bilingual brackets', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const CreateCallLinkScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Create call link'), findsOneWidget);
      expect(find.text('Call type'), findsOneWidget);
      expect(find.text('Share link'), findsOneWidget);
      expect(find.text('Copy link'), findsOneWidget);
      expect(find.textContaining('(व्हिडिओ/ऑडिओ)'), findsNothing);
    });

    testWidgets('CreateCallLinkScreen renders pure Marathi', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const CreateCallLinkScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('कॉल लिंक तयार करा'), findsOneWidget);
      expect(find.text('कॉल प्रकार'), findsOneWidget);
      expect(find.text('लिंक पाठवा'), findsOneWidget);
      expect(find.text('लिंक कॉपी करा'), findsOneWidget);
    });
  });

  group('14. WhatsAppWelcomeScreen Localization Tests', () {
    testWidgets('WhatsAppWelcomeScreen renders pure English in English mode', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'en'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const WhatsAppWelcomeScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Bajbalkar Ropvatika'), findsOneWidget);
      expect(find.text('Agree and continue'), findsOneWidget);
      expect(find.textContaining('(सहमत व्हा)'), findsNothing);
    });

    testWidgets('WhatsAppWelcomeScreen renders pure Marathi in Marathi mode', (tester) async {
      SharedPreferences.setMockInitialValues({'selected_language': 'mr'});
      final storage = await LocalStorage.create();
      final api = ApiClient(storage);

      await tester.pumpWidget(_buildTestApp(child: const WhatsAppWelcomeScreen(), storage: storage, apiClient: api));
      await tester.pumpAndSettle();

      expect(find.text('बजबळकर रोपवाटिका मध्ये आपले स्वागत आहे'), findsOneWidget);
      expect(find.text('स्वीकारा आणि पुढे जा'), findsOneWidget);
    });
  });

  group('15. Fast Codebase Static Analysis for Bilingual Brackets & Exceptions', () {
    test('All updated component files have zero bilingual bracket strings and retain home title exception', () {
      final featuresDir = Directory('lib/features');
      expect(featuresDir.existsSync(), isTrue);

      final dartFiles = featuresDir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

      // Regular expressions for string literals with brackets
      final singleQuoteRegex = RegExp(r"'([^'\\]|\\.)*'");
      final doubleQuoteRegex = RegExp(r'"([^"\\]|\\.)*"');

      int filesChecked = 0;
      for (final file in dartFiles) {
        // Skip language picker itself which intentionally displays country/native labels
        if (file.path.contains('language_selection_screen.dart')) continue;

        final content = file.readAsStringSync();
        final lines = content.split('\n');

        for (int i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trim().startsWith('//') || line.trim().startsWith('*')) continue;

          // Find all string literals on the line
          final literals = [
            ...singleQuoteRegex.allMatches(line).map((m) => m.group(0)!),
            ...doubleQuoteRegex.allMatches(line).map((m) => m.group(0)!),
          ];

          for (final lit in literals) {
            // Find parenthesized segment inside the string literal
            final parenMatch = RegExp(r"\(([^)]+)\)").firstMatch(lit);
            if (parenMatch != null) {
              final rawInside = parenMatch.group(1)!;
              // Skip dynamic runtime interpolations (e.g. size, counter, phone variable)
              if (rawInside.contains(r'$') || lit.contains(r'$')) continue;

              final inside = rawInside.trim();
              final outside = lit.replaceAll('($rawInside)', '');

              // Check for actual word translations (3+ letters), excluding technical abbreviations/units (MB, KB, AI, etc.)
              final hasMarathiWordInside = RegExp(r'[\u0904-\u0939]{3,}').hasMatch(inside);
              final hasMarathiWordOutside = RegExp(r'[\u0904-\u0939]{3,}').hasMatch(outside);
              final hasEnglishWordInside = RegExp(r'\b(?!MB\b|KB\b|GB\b|TB\b|AI\b|QR\b|SMS\b|HD\b|OTP\b|CRM\b|PIN\b|URL\b|Windows\b)[A-Za-z]{3,}\b').hasMatch(inside);
              final hasEnglishWordOutside = RegExp(r'\b(?!MB\b|KB\b|GB\b|TB\b|AI\b|QR\b|SMS\b|HD\b|OTP\b|CRM\b|PIN\b|URL\b)[A-Za-z]{3,}\b').hasMatch(outside);

              // 1. English literal containing Marathi word translation in brackets
              if (hasEnglishWordOutside && hasMarathiWordInside) {
                fail('Bilingual bracket violation (Marathi in English literal) in ${file.path}:${i + 1} -> $lit');
              }
              // 2. Marathi literal containing English word translation in brackets
              if (hasMarathiWordOutside && hasEnglishWordInside) {
                fail('Bilingual bracket violation (English in Marathi literal) in ${file.path}:${i + 1} -> $lit');
              }
            }
          }
        }
        filesChecked++;
      }

      expect(filesChecked, greaterThan(25));

      // 2. Assert Home Screen Title Exception in chat_list_screen.dart
      final chatListFile = File('lib/features/chat/screens/chat_list_screen.dart');
      expect(chatListFile.existsSync(), isTrue);
      final chatListContent = chatListFile.readAsStringSync();
      expect(chatListContent.contains("'बजबळकर रोपवाटिका'"), isTrue,
          reason: "Home screen title MUST remain in Marathi 'बजबळकर रोपवाटिका' regardless of language");
    });
  });
}

