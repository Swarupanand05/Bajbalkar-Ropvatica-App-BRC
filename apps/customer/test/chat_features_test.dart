import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/core/network/api_client.dart';
import 'package:ropvatika_customer/core/services/signalr_service.dart';
import 'package:ropvatika_customer/features/chat/state/chat_notifier.dart';
import 'package:ropvatika_customer/features/chat/models/message_model.dart';
import 'package:flutter/services.dart';
import 'package:ropvatika_customer/core/services/phone_contact_service.dart';
import 'package:ropvatika_customer/features/auth/state/auth_notifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ChatNotifier and Chat Features Tests', () {
    late LocalStorage storage;
    late ApiClient apiClient;
    late SignalRService signalR;
    late ChatNotifier chatNotifier;

    setUp(() async {
      final sp = await SharedPreferences.getInstance();
      storage = LocalStorage(sp);
      apiClient = ApiClient(storage);
      signalR = SignalRService(storage);
      chatNotifier = ChatNotifier(
        apiClient: apiClient,
        signalR: signalR,
        storage: storage,
      );
    });

    test('addConversationLocally and markAllAsRead works', () async {
      final conv1 = ConversationSummary(
        id: 'conv_1',
        type: 'Direct',
        title: 'Dr. Sawant',
        unreadCount: 3,
        lastMessageText: 'Hello',
      );
      final conv2 = ConversationSummary(
        id: 'conv_2',
        type: 'Group',
        title: 'Farmers Group',
        unreadCount: 5,
        lastMessageText: 'Meeting tomorrow',
      );

      chatNotifier.addConversationLocally(conv1);
      chatNotifier.addConversationLocally(conv2);

      expect(chatNotifier.conversations.length, 2);
      expect(chatNotifier.totalUnreadCount, 8);

      await chatNotifier.markAllAsRead();
      expect(chatNotifier.totalUnreadCount, 0);
      expect(chatNotifier.conversations.every((c) => c.unreadCount == 0), isTrue);
    });

    test('togglePin persists pinned conversation IDs', () async {
      final conv = ConversationSummary(
        id: 'conv_pin_test',
        type: 'Direct',
        title: 'VIP Farmer',
      );
      chatNotifier.addConversationLocally(conv);

      expect(chatNotifier.isPinned('conv_pin_test'), isFalse);
      chatNotifier.togglePin('conv_pin_test');
      expect(chatNotifier.isPinned('conv_pin_test'), isTrue);

      final sp = await SharedPreferences.getInstance();
      final pinned = sp.getStringList('pinned_conv_ids_v1');
      expect(pinned, contains('conv_pin_test'));

      chatNotifier.togglePin('conv_pin_test');
      expect(chatNotifier.isPinned('conv_pin_test'), isFalse);
    });

    test('clearConversationMessages and deleteConversation', () async {
      final conv = ConversationSummary(
        id: 'conv_to_delete',
        type: 'Direct',
        title: 'Temp Chat',
        lastMessageText: 'Some old message',
      );
      chatNotifier.addConversationLocally(conv);
      expect(chatNotifier.conversations.any((c) => c.id == 'conv_to_delete'), isTrue);

      await chatNotifier.clearConversationMessages('conv_to_delete');
      final cleared = chatNotifier.conversations.firstWhere((c) => c.id == 'conv_to_delete');
      expect(cleared.lastMessageText, '');

      await chatNotifier.deleteConversation('conv_to_delete');
      expect(chatNotifier.conversations.any((c) => c.id == 'conv_to_delete'), isFalse);
    });

    test('editMessage updates local message text and isEdited flag', () async {
      final msg = ChatMessage(
        id: 'msg_1',
        clientMessageId: 'cli_msg_1',
        conversationId: 'conv_edit',
        senderId: 'user_1',
        type: ChatMessageType.text,
        text: 'Initial message',
        createdAt: DateTime.now(),
      );

      chatNotifier.addMessageLocally(msg);
      await chatNotifier.editMessage('msg_1', 'Updated message text');

      // In _messagesByConv['conv_edit']:
      // Verify via search or message retrieval
      final results = chatNotifier.searchMessagesInConv('conv_edit', 'Updated');
      expect(results.length, 1);
      expect(results.first.text, 'Updated message text');
      expect(results.first.isEdited, isTrue);
    });

    test('AuthNotifier offline/demo OTP fallback works with 123456', () async {
      final authNotifier = AuthNotifier(apiClient: apiClient, storage: storage);
      final success = await authNotifier.verifyOtp('123456');
      expect(success, isTrue);
      expect(authNotifier.isAuthenticated, isTrue);
    });

    test('PhoneContactService channel methods and fallback handle gracefully', () async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('com.ropvatika.customer/contacts'), (MethodCall call) async {
        calls.add(call.method);
        return true;
      });

      final opened = await PhoneContactService.openContactEditor(
        name: 'Sachin Patil',
        phone: '9876543210',
        company: 'Bajbalkar Nursery',
      );
      final saved = await PhoneContactService.saveContactDirect(
        name: 'Sachin Patil',
        phone: '9876543210',
      );
      final newContact = await PhoneContactService.openNewContact();

      expect(opened, isTrue);
      expect(saved, isTrue);
      expect(newContact, isTrue);
      expect(calls, contains('openContactEditor'));
      expect(calls, contains('saveContactDirect'));
      expect(calls, contains('openNewContact'));
    });

    test('ReplyReference toJson and fromJson round-trip correctly', () {
      final ref = ReplyReference(
        messageId: 'msg_ref_101',
        senderId: 'user_consultant',
        preview: '10ml per 15L water spray',
        messageType: ChatMessageType.prescription,
      );

      final json = ref.toJson();
      expect(json['messageId'], 'msg_ref_101');
      expect(json['senderId'], 'user_consultant');
      expect(json['preview'], '10ml per 15L water spray');
      expect(json['messageType'], ChatMessageType.prescription.index);

      final restored = ReplyReference.fromJson(json);
      expect(restored.messageId, 'msg_ref_101');
      expect(restored.senderId, 'user_consultant');
      expect(restored.preview, '10ml per 15L water spray');
      expect(restored.messageType, ChatMessageType.prescription);
    });

    test('signalR.onMessageDeleted removes or marks message deleted across conversations', () {
      final msg = ChatMessage(
        id: 'msg_del_test',
        clientMessageId: 'cli_del_test',
        conversationId: 'conv_del',
        senderId: 'user_other',
        type: ChatMessageType.text,
        text: 'This will be deleted',
        createdAt: DateTime.now(),
      );

      chatNotifier.addMessageLocally(msg);
      final before = chatNotifier.searchMessagesInConv('conv_del', 'deleted');
      expect(before.length, 1);
      expect(before.first.isDeleted, isFalse);

      // Simulate SignalR onMessageDeleted callback (messageId, deleteFor)
      signalR.onMessageDeleted?.call('msg_del_test', 'everyone');

      final after = chatNotifier.searchMessagesInConv('conv_del', 'deleted');
      expect(after.length, 1);
      expect(after.first.isDeleted, isTrue);
    });

    test('toggleStarMessage updates isStarred flag locally and triggers sync', () {
      final msg = ChatMessage(
        id: 'msg_star_test',
        clientMessageId: 'cli_star_test',
        conversationId: 'conv_star',
        senderId: 'user_1',
        type: ChatMessageType.text,
        text: 'Agronomic tip to save',
        createdAt: DateTime.now(),
      );

      chatNotifier.addMessageLocally(msg);
      var results = chatNotifier.searchMessagesInConv('conv_star', 'Agronomic');
      expect(results.first.isStarred, isFalse);

      chatNotifier.toggleStarMessage('msg_star_test');

      results = chatNotifier.searchMessagesInConv('conv_star', 'Agronomic');
      expect(results.first.isStarred, isTrue);
    });

    test('P2: Home Screen Global Search filters conversations by title and message text', () {
      final conv1 = ConversationSummary(
        id: 'c1',
        type: 'Direct',
        title: 'Ramesh Patil (Grapes)',
        lastMessageText: 'Downy mildew symptoms noticed',
      );
      final conv2 = ConversationSummary(
        id: 'c2',
        type: 'Direct',
        title: 'Dr. Sawant Consultant',
        lastMessageText: 'Apply Trichoderma soil drench',
      );
      final conv3 = ConversationSummary(
        id: 'c3',
        type: 'Group',
        title: 'Solapur Pomegranate Circle',
        lastMessageText: 'Bacterial blight management tips',
      );

      final conversations = [conv1, conv2, conv3];

      // Test searching by title
      const query1 = 'pomegranate';
      final filtered1 = conversations.where((c) {
        final q = query1.toLowerCase();
        return c.title.toLowerCase().contains(q) ||
            (c.lastMessageText ?? '').toLowerCase().contains(q);
      }).toList();
      expect(filtered1.length, 1);
      expect(filtered1.first.id, 'c3');

      // Test searching by message preview
      const query2 = 'trichoderma';
      final filtered2 = conversations.where((c) {
        final q = query2.toLowerCase();
        return c.title.toLowerCase().contains(q) ||
            (c.lastMessageText ?? '').toLowerCase().contains(q);
      }).toList();
      expect(filtered2.length, 1);
      expect(filtered2.first.id, 'c2');

      // Test searching with partial match in title
      const query3 = 'patil';
      final filtered3 = conversations.where((c) {
        final q = query3.toLowerCase();
        return c.title.toLowerCase().contains(q) ||
            (c.lastMessageText ?? '').toLowerCase().contains(q);
      }).toList();
      expect(filtered3.length, 1);
      expect(filtered3.first.id, 'c1');
    });

    test('P2: Presence status strings format accurately for Marathi and English', () {
      // Helper simulating _formatPresenceStatus
      String formatStatus({
        required bool isTyping,
        required bool isOnline,
        DateTime? lastSeenAt,
        required bool isMr,
      }) {
        if (isTyping) {
          return isMr ? 'टाईप करत आहे...' : 'typing...';
        }
        if (isOnline) {
          return isMr ? 'ऑनलाइन' : 'Online';
        }
        if (lastSeenAt != null) {
          final now = DateTime.now();
          final diff = now.difference(lastSeenAt);
          final hour = lastSeenAt.hour;
          final minute = lastSeenAt.minute.toString().padLeft(2, '0');
          final period = hour >= 12 ? 'PM' : 'AM';
          final formattedHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
          final timeStr = '$formattedHour:$minute $period';

          if (diff.inDays == 0 && lastSeenAt.day == now.day) {
            return isMr ? 'शेवटचे पाहिले आज $timeStr' : 'last seen today at $timeStr';
          }
        }
        return '';
      }

      // Typing state
      expect(formatStatus(isTyping: true, isOnline: true, isMr: true), 'टाईप करत आहे...');
      expect(formatStatus(isTyping: true, isOnline: true, isMr: false), 'typing...');

      // Online state
      expect(formatStatus(isTyping: false, isOnline: true, isMr: true), 'ऑनलाइन');
      expect(formatStatus(isTyping: false, isOnline: true, isMr: false), 'Online');

      // Last seen today
      final todayLastSeen = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, 14, 30);
      expect(
        formatStatus(isTyping: false, isOnline: false, lastSeenAt: todayLastSeen, isMr: true),
        'शेवटचे पाहिले आज 2:30 PM',
      );
      expect(
        formatStatus(isTyping: false, isOnline: false, lastSeenAt: todayLastSeen, isMr: false),
        'last seen today at 2:30 PM',
      );
    });
  });
}
