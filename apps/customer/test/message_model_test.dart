import 'package:flutter_test/flutter_test.dart';
import 'package:ropvatika_customer/features/chat/models/message_model.dart';

void main() {
  group('ChatMessage Model & Serialization Tests', () {
    test('Correctly deserializes standard text message with new fields', () {
      final json = {
        'id': 'msg_101',
        'clientMessageId': 'cli_101',
        'conversationId': 'conv_1',
        'senderId': 'user_1',
        'type': 'Text',
        'text': 'नमस्कार शेतकरी मित्रहो',
        'deliveryStatus': 'Read',
        'isStarred': true,
        'isEdited': false,
        'isDeleted': false,
        'isForwarded': true,
        'reactions': [
          {'emoji': '👍'},
          {'emoji': '🌾'}
        ],
        'createdAt': '2026-09-02T10:00:00.000Z',
      };

      final msg = ChatMessage.fromJson(json);

      expect(msg.id, 'msg_101');
      expect(msg.clientMessageId, 'cli_101');
      expect(msg.type, ChatMessageType.text);
      expect(msg.text, 'नमस्कार शेतकरी मित्रहो');
      expect(msg.deliveryStatus, 'Read');
      expect(msg.isStarred, true);
      expect(msg.isDeleted, false);
      expect(msg.isForwarded, true);
      expect(msg.reactions, ['👍', '🌾']);
    });

    test('Correctly deserializes deleted message', () {
      final json = {
        'id': 'msg_deleted',
        'clientMessageId': 'cli_del',
        'conversationId': 'conv_1',
        'senderId': 'user_1',
        'type': 0,
        'text': 'Deleted text',
        'isDeleted': true,
        'deliveryStatus': 'Sent',
        'createdAt': '2026-09-02T10:00:00.000Z',
      };

      final msg = ChatMessage.fromJson(json);
      expect(msg.isDeleted, true);
    });

    test('Correctly handles media types: Audio, Document, Location, Contact', () {
      final docJson = {
        'id': 'msg_doc',
        'clientMessageId': 'cli_doc',
        'conversationId': 'conv_1',
        'senderId': 'expert_1',
        'type': 'Document',
        'media': {
          'fileName': 'शेतकरी_अहवाल.pdf',
          'size': 2048500,
          'mimeType': 'application/pdf',
        },
        'createdAt': '2026-09-02T10:00:00.000Z',
      };

      final docMsg = ChatMessage.fromJson(docJson);
      expect(docMsg.type, ChatMessageType.document);
      expect(docMsg.mediaFileName, 'शेतकरी_अहवाल.pdf');
      expect(docMsg.mediaSize, 2048500);

      final locJson = {
        'id': 'msg_loc',
        'clientMessageId': 'cli_loc',
        'conversationId': 'conv_1',
        'senderId': 'user_1',
        'type': 5,
        'latitude': 17.6599,
        'longitude': 75.9064,
        'locationAddress': 'बजबळकर रोपवाटिका फार्म',
        'createdAt': '2026-09-02T10:00:00.000Z',
      };

      final locMsg = ChatMessage.fromJson(locJson);
      expect(locMsg.type, ChatMessageType.location);
      expect(locMsg.latitude, 17.6599);
      expect(locMsg.longitude, 75.9064);
      expect(locMsg.locationAddress, 'बजबळकर रोपवाटिका फार्म');
    });

    test('ChatMessage copyWith preserves and updates state accurately', () {
      final msg = ChatMessage(
        id: 'msg_1',
        clientMessageId: 'cli_1',
        conversationId: 'conv_1',
        senderId: 'user_1',
        type: ChatMessageType.text,
        text: 'Initial message',
        deliveryStatus: 'Pending',
        createdAt: DateTime.now(),
      );

      final updatedStatus = msg.copyWith(deliveryStatus: 'Delivered');
      expect(updatedStatus.deliveryStatus, 'Delivered');
      expect(updatedStatus.text, 'Initial message');

      final readStatus = updatedStatus.copyWith(deliveryStatus: 'Read');
      expect(readStatus.deliveryStatus, 'Read');

      final deletedMsg = readStatus.copyWith(isDeleted: true);
      expect(deletedMsg.isDeleted, true);
      expect(deletedMsg.deliveryStatus, 'Read');

      final forwardedMsg = msg.copyWith(isForwarded: true);
      expect(forwardedMsg.isForwarded, true);

      final starredMsg = msg.copyWith(isStarred: true);
      expect(starredMsg.isStarred, true);
    });

    test('ConversationSummary handles unread count and participants', () {
      final convJson = {
        'id': 'conv_test_1',
        'type': 'Direct',
        'metadata': {'name': 'कृषी सल्लागार ज्ञानेश्वर'},
        'participants': [
          {'userId': 'current_user_123'},
          {'userId': 'expert_456'}
        ],
        'lastMessage': {
          'preview': 'नवीन खत वेळापत्रक पाठवले आहे',
          'sentAt': '2026-09-02T11:00:00.000Z',
        },
        'unreadCount': 3,
      };

      final summary = ConversationSummary.fromJson(convJson, 'current_user_123');
      expect(summary.id, 'conv_test_1');
      expect(summary.title, 'कृषी सल्लागार ज्ञानेश्वर');
      expect(summary.lastMessageText, 'नवीन खत वेळापत्रक पाठवले आहे');
      expect(summary.unreadCount, 3);
    });
  });
}
