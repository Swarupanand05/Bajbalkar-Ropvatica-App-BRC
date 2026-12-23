import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropvatika_customer/features/calling/screens/widgets/post_call_prescription_sheet.dart';
import 'package:ropvatika_customer/features/chat/widgets/audio_waveform_player.dart';
import 'package:ropvatika_customer/features/updates/widgets/status_viewers_sheet.dart';
import 'package:ropvatika_customer/core/services/biometric_auth_service.dart';
import 'package:ropvatika_customer/features/chat/models/message_model.dart';
import 'package:ropvatika_customer/features/chat/widgets/disappearing_timer_sheet.dart';
import 'package:ropvatika_customer/features/updates/models/status_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BiometricAuthService Tests', () {
    test('Defaults and preferences persistence', () async {
      SharedPreferences.setMockInitialValues({});
      final bio = BiometricAuthService.instance;

      expect(await bio.isBiometricLockEnabled(), false);
      expect(await bio.getAutoLockTimeout(), 'immediately');
      expect(await bio.isScreenSecurityEnabled(), false);
      expect(await bio.isReadReceiptsEnabled(), true);

      await bio.setBiometricLockEnabled(true);
      expect(await bio.isBiometricLockEnabled(), true);

      await bio.setAutoLockTimeout('15m');
      expect(await bio.getAutoLockTimeout(), '15m');

      await bio.setReadReceiptsEnabled(false);
      expect(await bio.isReadReceiptsEnabled(), false);
    });

    test('Auto-lock timeout logic on app resume', () async {
      SharedPreferences.setMockInitialValues({'biometric_app_lock_enabled': true, 'biometric_auto_lock_timeout': '1m'});
      final bio = BiometricAuthService.instance;

      // With no session, should prompt
      bio.invalidateSession();
      expect(await bio.shouldPromptBiometricOnResume(), true);
    });
  });

  group('AudioWaveformPlayer Widget Tests', () {
    testWidgets('Renders waveform and speed controls', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AudioWaveformPlayer(
              audioUrl: 'https://example.com/voice_sample.m4a',
              durationSeconds: 24,
              isSender: true,
            ),
          ),
        ),
      );

      expect(find.byType(AudioWaveformPlayer), findsOneWidget);
      expect(find.text('1x'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.mic), findsOneWidget);

      // Tap speed button to cycle to 1.5x
      await tester.tap(find.text('1x'));
      await tester.pump();
      expect(find.text('1.5x'), findsOneWidget);
    });
  });

  group('StatusViewersSheet Widget Tests', () {
    testWidgets('Renders viewer list and counters', (tester) async {
      final now = DateTime.now();
      final viewers = [
        StatusViewerItem(name: 'Suresh Patil', phone: '+91 98220 12345', viewedAt: now.subtract(const Duration(minutes: 5))),
        StatusViewerItem(name: 'Ramesh Jadhav', phone: '+91 94230 67890', viewedAt: now.subtract(const Duration(hours: 1))),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatusViewersSheet(
              viewsCount: 2,
              viewers: viewers,
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('Viewed by 2'), findsOneWidget);
      expect(find.text('Suresh Patil'), findsOneWidget);
      expect(find.text('Ramesh Jadhav'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });
  });

  group('View-Once & Delivery Receipts Tests', () {
    test('ChatMessage model correctly parses and copies View-Once and delivery timestamps', () {
      final now = DateTime.now();
      final msg = ChatMessage(
        id: 'msg_vo_1',
        clientMessageId: 'cli_vo_1',
        conversationId: 'conv_1',
        senderId: 'user_1',
        type: ChatMessageType.image,
        isViewOnce: true,
        isOpened: false,
        deliveryStatus: 'Delivered',
        deliveredAt: now,
        createdAt: now,
      );

      expect(msg.isViewOnce, true);
      expect(msg.isOpened, false);
      expect(msg.deliveredAt, now);

      final opened = msg.copyWith(isOpened: true);
      expect(opened.isOpened, true);
    });
  });

  group('Phase 3 Features Tests', () {
    test('StatusPrivacy enum serialization, labels and parsing', () {
      expect(StatusPrivacy.myContacts.key, 'myContacts');
      expect(StatusPrivacy.myContactsExcept.key, 'myContactsExcept');
      expect(StatusPrivacy.onlyShareWith.key, 'onlyShareWith');

      expect(StatusPrivacy.myContacts.label(isMr: false), 'My contacts');
      expect(StatusPrivacy.myContacts.label(isMr: true), 'माझे संपर्क');

      expect(StatusPrivacyExt.fromKey('myContacts'), StatusPrivacy.myContacts);
      expect(StatusPrivacyExt.fromKey('myContactsExcept'), StatusPrivacy.myContactsExcept);
      expect(StatusPrivacyExt.fromKey('onlyShareWith'), StatusPrivacy.onlyShareWith);
      expect(StatusPrivacyExt.fromKey('unknown'), StatusPrivacy.myContacts);
    });

    test('StatusActionChip serialization and Agricultural Action Types', () {
      const chip = StatusActionChip(
        type: StatusActionChipType.graftingInquiry,
        payload: 'mango_kesar',
      );

      final json = chip.toJson();
      expect(json['type'], 'graftingInquiry');
      expect(json['payload'], 'mango_kesar');

      final fromJson = StatusActionChip.fromJson(json);
      expect(fromJson.type, StatusActionChipType.graftingInquiry);
      expect(fromJson.label(isMr: true), 'कलम चौकशी करा');
      expect(fromJson.label(isMr: false), 'Inquire Grafting');

      // Test backward-compatibility for legacy preOrderGrafting key
      final legacyChip = StatusActionChip.fromJson({'type': 'preOrderGrafting', 'payload': 'mango_kesar'});
      expect(legacyChip.type, StatusActionChipType.graftingInquiry);
    });


    test('Disappearing message timer labels and ChatMessage expiresAt', () {
      expect(disappearingTimerLabel('24h', isMr: false), '24 hours');
      expect(disappearingTimerLabel('24h', isMr: true), '२४ तास');
      expect(disappearingTimerLabel('7d', isMr: false), '7 days');
      expect(disappearingTimerLabel('90d', isMr: false), '90 days');
      expect(disappearingTimerLabel('off', isMr: false), 'Off');
      expect(disappearingTimerLabel('off', isMr: true), 'बंद');

      final now = DateTime.now();
      final expiry = now.add(const Duration(hours: 24));
      final msg = ChatMessage(
        id: 'msg_ephemeral_1',
        clientMessageId: 'cli_eph_1',
        conversationId: 'conv_1',
        senderId: 'farmer_1',
        type: ChatMessageType.text,
        text: 'कांदा बियाणे दर किती आहे?',
        createdAt: now,
        expiresAt: expiry,
      );

      expect(msg.expiresAt, expiry);
      expect(msg.expiresAt!.isAfter(DateTime.now()), true);

      final cloned = msg.copyWith(text: 'सुधारित संदेश');
      expect(cloned.expiresAt, expiry);
      expect(cloned.text, 'सुधारित संदेश');
    });
  });

  group('Phase 4 Features Tests', () {
    test('ChatMessageType.prescription enum parsing and JSON round-trip', () {
      final now = DateTime.now();
      final rxPayload = {
        'crop': 'डाळिंब (Pomegranate)',
        'diagnosis': 'जिवाणूजन्य तेलकट डाग (बॅक्टेरियल ब्लाइट / तेल्या)',
        'chemicalTreatment': 'कॉपर ऑक्सिक्लोराईड (COC 50% WP) २.५ ग्रॅम + स्ट्रेप्टोसायक्लिन ०.५ ग्रॅम',
        'bioAlternative': 'स्यूडोमोनास फ्लुरोसेन्स ५ मिली प्रति लिटर',
        'applicationAdvice': 'सकाळी ९ च्या आत किंवा संध्याकाळी ऊन कमी झाल्यावर फवारावे.',
        'prescribedBy': 'डॉ. बजबळकर (वरिष्ठ कृषी तज्ज्ञ)',
      };

      final msgJson = {
        'id': 'rx_101',
        'clientMessageId': 'cli_rx_101',
        'conversationId': 'conv_rx',
        'senderId': 'agri_ai_copilot',
        'type': 7,
        'text': jsonEncode(rxPayload),
        'createdAt': now.toIso8601String(),
      };

      final msg = ChatMessage.fromJson(msgJson);
      expect(msg.type, ChatMessageType.prescription);
      expect(msg.senderId, 'agri_ai_copilot');
      expect(msg.text, isNotNull);

      final decoded = jsonDecode(msg.text!) as Map<String, dynamic>;
      expect(decoded['crop'], 'डाळिंब (Pomegranate)');
      expect(decoded['diagnosis'], contains('तेल्या'));
      expect(decoded['chemicalTreatment'], contains('COC 50% WP'));
      expect(decoded['bioAlternative'], contains('स्यूडोमोनास'));
    });

    test('ChatMessageType.prescription string type parsing', () {
      final msgJson = {
        'id': 'rx_102',
        'clientMessageId': 'cli_rx_102',
        'conversationId': 'conv_rx',
        'senderId': 'agri_ai_copilot',
        'type': 'Prescription',
        'text': 'Tomato Early Blight Rx',
        'createdAt': DateTime.now().toIso8601String(),
      };

      final msg = ChatMessage.fromJson(msgJson);
      expect(msg.type, ChatMessageType.prescription);
    });

    testWidgets('PostCallPrescriptionSheet renders agronomist fields and buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: ctx,
                    isScrollControlled: true,
                    builder: (_) => const PostCallPrescriptionSheet(
                      callDurationText: '04:32',
                      consultantName: 'डॉ. बजबळकर (वरिष्ठ कृषी तज्ज्ञ)',
                    ),
                  );
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(PostCallPrescriptionSheet), findsOneWidget);
      expect(find.textContaining('04:32'), findsOneWidget);
      expect(find.textContaining('बजबळकर'), findsWidgets);
      expect(find.byType(TextField), findsNWidgets(5));
      expect(find.byIcon(Icons.verified_user_rounded), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    });
  });
}

