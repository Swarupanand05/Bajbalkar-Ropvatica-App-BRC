import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropvatika_customer/features/chat/models/message_model.dart';
import 'package:ropvatika_customer/features/chat/screens/widgets/message_bubble.dart';
import 'package:ropvatika_customer/features/chat/widgets/audio_waveform_player.dart';

void main() {
  group('MessageBubble Widget UI Component Tests', () {
    testWidgets('Renders standard text message with time and sent tick', (tester) async {
      final msg = ChatMessage(
        id: 'msg_test_1',
        clientMessageId: 'cli_1',
        conversationId: 'conv_1',
        senderId: 'user_me',
        type: ChatMessageType.text,
        text: 'बजबळकर रोपवाटिका डाळिंब कलमे उपलब्ध आहेत का?',
        deliveryStatus: 'Sent',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: msg,
              isMe: true,
            ),
          ),
        ),
      );

      expect(find.text('बजबळकर रोपवाटिका डाळिंब कलमे उपलब्ध आहेत का?'), findsOneWidget);
      expect(find.byIcon(Icons.done_rounded), findsOneWidget);
    });

    testWidgets('Renders deleted message state with icon and text', (tester) async {
      final deletedMsg = ChatMessage(
        id: 'msg_del_1',
        clientMessageId: 'cli_del',
        conversationId: 'conv_1',
        senderId: 'user_me',
        type: ChatMessageType.text,
        text: 'Hidden text',
        isDeleted: true,
        deliveryStatus: 'Sent',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: deletedMsg,
              isMe: true,
            ),
          ),
        ),
      );

      expect(find.text('This message was deleted'), findsOneWidget);
      expect(find.byIcon(Icons.block_rounded), findsOneWidget);
      expect(find.text('Hidden text'), findsNothing);
    });

    testWidgets('Renders forwarded label on forwarded message', (tester) async {
      final forwardedMsg = ChatMessage(
        id: 'msg_fwd_1',
        clientMessageId: 'cli_fwd',
        conversationId: 'conv_1',
        senderId: 'expert_1',
        type: ChatMessageType.text,
        text: 'नवीन कृषी योजना २०२६ बद्दल माहिती',
        isForwarded: true,
        deliveryStatus: 'Read',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: forwardedMsg,
              isMe: false,
            ),
          ),
        ),
      );

      expect(find.text('Forwarded'), findsOneWidget);
      expect(find.byIcon(Icons.reply_all_rounded), findsOneWidget);
      expect(find.text('नवीन कृषी योजना २०२६ बद्दल माहिती'), findsOneWidget);
    });

    testWidgets('Renders blue double tick for Read delivery status', (tester) async {
      final readMsg = ChatMessage(
        id: 'msg_read_1',
        clientMessageId: 'cli_read',
        conversationId: 'conv_1',
        senderId: 'user_me',
        type: ChatMessageType.text,
        text: 'Delivered and Read test',
        deliveryStatus: 'Read',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: readMsg,
              isMe: true,
            ),
          ),
        ),
      );

      final iconFinder = find.byIcon(Icons.done_all_rounded);
      expect(iconFinder, findsOneWidget);

      final iconWidget = tester.widget<Icon>(iconFinder);
      expect(iconWidget.color, const Color(0xFF34B7F1)); // WhatsApp Blue Tick Color
    });

    testWidgets('Renders Document attachment bubble with file name and PDF icon', (tester) async {
      final docMsg = ChatMessage(
        id: 'msg_doc_1',
        clientMessageId: 'cli_doc',
        conversationId: 'conv_1',
        senderId: 'expert_1',
        type: ChatMessageType.document,
        mediaFileName: 'माती_परीक्षण_अहवाल.pdf',
        mediaSize: 3145728, // 3 MB
        deliveryStatus: 'Delivered',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: docMsg,
              isMe: false,
            ),
          ),
        ),
      );

      expect(find.text('माती_परीक्षण_अहवाल.pdf'), findsOneWidget);
      expect(find.text('3.0 MB • PDF'), findsOneWidget);
      expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
    });

    testWidgets('Renders Voice note bubble with duration', (tester) async {
      final audioMsg = ChatMessage(
        id: 'msg_audio_1',
        clientMessageId: 'cli_audio',
        conversationId: 'conv_1',
        senderId: 'expert_1',
        type: ChatMessageType.audio,
        audioDurationSeconds: 24,
        deliveryStatus: 'Read',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: audioMsg,
              isMe: false,
            ),
          ),
        ),
      );

      expect(find.byType(AudioWaveformPlayer), findsOneWidget);
      expect(find.text('00:24'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    });



    testWidgets('Renders Location card bubble with address', (tester) async {
      final locMsg = ChatMessage(
        id: 'msg_loc_1',
        clientMessageId: 'cli_loc',
        conversationId: 'conv_1',
        senderId: 'user_1',
        type: ChatMessageType.location,
        locationAddress: 'बजबळकर रोपवाटिका व नर्सरी, सांगोला रोड',
        deliveryStatus: 'Delivered',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: locMsg,
              isMe: false,
            ),
          ),
        ),
      );

      expect(find.text('बजबळकर रोपवाटिका व नर्सरी, सांगोला रोड'), findsOneWidget);
      expect(find.text('Google Maps वर पहा'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    });

    testWidgets('Renders Contact card with phone number and action button', (tester) async {
      final contactMsg = ChatMessage(
        id: 'msg_cnt_1',
        clientMessageId: 'cli_cnt',
        conversationId: 'conv_1',
        senderId: 'user_1',
        type: ChatMessageType.contact,
        contactName: 'ज्ञानेश्वर बजबळकर',
        contactPhone: '+91 9765797782',
        deliveryStatus: 'Delivered',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: contactMsg,
              isMe: false,
            ),
          ),
        ),
      );

      expect(find.text('ज्ञानेश्वर बजबळकर'), findsOneWidget);
      expect(find.text('+91 9765797782'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
    });

    testWidgets('Renders Quoted Reply preview Header properly', (tester) async {
      final replyMsg = ChatMessage(
        id: 'msg_reply_1',
        clientMessageId: 'cli_reply',
        conversationId: 'conv_1',
        senderId: 'user_me',
        type: ChatMessageType.text,
        text: 'होय, मी आजच फवारणी करतो.',
        replyTo: ReplyReference(
          messageId: 'original_msg_1',
          senderId: 'expert_1',
          preview: 'फवारणी करताना सुरक्षा कीटचा वापर करा.',
        ),
        deliveryStatus: 'Sent',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: replyMsg,
              isMe: true,
            ),
          ),
        ),
      );

      expect(find.text('फवारणी करताना सुरक्षा कीटचा वापर करा.'), findsOneWidget);
      expect(find.text('होय, मी आजच फवारणी करतो.'), findsOneWidget);
    });

    testWidgets('Renders Star and Reaction emoji pills', (tester) async {
      final reactedMsg = ChatMessage(
        id: 'msg_react_1',
        clientMessageId: 'cli_react',
        conversationId: 'conv_1',
        senderId: 'user_me',
        type: ChatMessageType.text,
        text: 'धन्यवाद सर!',
        isStarred: true,
        reactions: ['🙏', '❤️'],
        deliveryStatus: 'Read',
        createdAt: DateTime(2026, 9, 2, 10, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: reactedMsg,
              isMe: true,
            ),
          ),
        ),
      );

      expect(find.text('धन्यवाद सर!'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.text('🙏'), findsOneWidget);
      expect(find.text('❤️'), findsOneWidget);
    });
  });
}
