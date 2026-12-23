import 'package:flutter_test/flutter_test.dart';
import 'package:ropvatika_customer/core/network/api_client.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/core/services/signalr_service.dart';
import 'package:ropvatika_customer/features/chat/models/message_model.dart';
import 'package:ropvatika_customer/features/chat/state/chat_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorage storage;
  late ApiClient apiClient;
  late SignalRService signalR;
  late ChatNotifier chatNotifier;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'user_id': 'farmer_user_01',
      'access_token': 'mock_jwt_token',
      'refresh_token': 'mock_refresh_token',
    });
    storage = await LocalStorage.create();
    apiClient = ApiClient(storage);
    signalR = SignalRService(storage);
    chatNotifier = ChatNotifier(
      apiClient: apiClient,
      signalR: signalR,
      storage: storage,
    );
  });

  group('ChatNotifier Business Logic Tests', () {
    test('Initial user id is loaded properly from storage', () {
      expect(chatNotifier.currentUserId, 'farmer_user_01');
    });

    test('Locally added message is stored and accessible in active messages', () {
      final msg = ChatMessage(
        id: 'msg_local_1',
        clientMessageId: 'cli_local_1',
        conversationId: 'conv_1',
        senderId: 'farmer_user_01',
        type: ChatMessageType.text,
        text: 'माझ्या डाळिंब बागेत कीड पडली आहे',
        createdAt: DateTime.now(),
      );

      chatNotifier.addMessageLocally(msg);
      expect(chatNotifier.activeMessages.length, 0); // Not selected yet

      // Select conversation
      chatNotifier.selectConversation('conv_1');
      expect(chatNotifier.activeMessages.any((m) => m.id == 'msg_local_1'), true);
    });

    test('Pin, Mute, Archive toggling updates state correctly', () {
      const convId = 'conv_farmer_expert_1';

      // Pin
      expect(chatNotifier.isPinned(convId), false);
      chatNotifier.togglePin(convId);
      expect(chatNotifier.isPinned(convId), true);
      chatNotifier.togglePin(convId);
      expect(chatNotifier.isPinned(convId), false);

      // Mute
      expect(chatNotifier.isMuted(convId), false);
      chatNotifier.toggleMute(convId);
      expect(chatNotifier.isMuted(convId), true);
      chatNotifier.toggleMute(convId);
      expect(chatNotifier.isMuted(convId), false);

      // Archive
      expect(chatNotifier.isArchived(convId), false);
      chatNotifier.archiveConversation(convId);
      expect(chatNotifier.isArchived(convId), true);
      chatNotifier.unarchiveConversation(convId);
      expect(chatNotifier.isArchived(convId), false);
    });

    test('Star and reaction toggling updates message state', () {
      final msg = ChatMessage(
        id: 'msg_star_test',
        clientMessageId: 'cli_star',
        conversationId: 'conv_star',
        senderId: 'expert_1',
        type: ChatMessageType.text,
        text: 'फवारणीचे औषध: १ लिटर पाण्यात २ मिली',
        createdAt: DateTime.now(),
      );
      chatNotifier.addMessageLocally(msg);

      chatNotifier.toggleStarMessage('msg_star_test');
      final list = chatNotifier.searchMessagesInConv('conv_star', 'फवारणीचे');
      expect(list.isNotEmpty, true);
      expect(list.first.isStarred, true);

      chatNotifier.toggleStarMessage('msg_star_test');
      final unstarredList = chatNotifier.searchMessagesInConv('conv_star', 'फवारणीचे');
      expect(unstarredList.first.isStarred, false);
    });

    test('In-conversation search accurately filters messages', () {
      final msg1 = ChatMessage(
        id: 'm1',
        clientMessageId: 'c1',
        conversationId: 'conv_search',
        senderId: 'user_1',
        type: ChatMessageType.text,
        text: 'डाळिंब झाडाची छाटणी कशी करावी?',
        createdAt: DateTime.now(),
      );
      final msg2 = ChatMessage(
        id: 'm2',
        clientMessageId: 'c2',
        conversationId: 'conv_search',
        senderId: 'expert_1',
        type: ChatMessageType.text,
        text: 'सप्टेंबर महिन्यात छाटणी करणे योग्य राहील.',
        createdAt: DateTime.now(),
      );

      chatNotifier.addMessageLocally(msg1);
      chatNotifier.addMessageLocally(msg2);

      final search1 = chatNotifier.searchMessagesInConv('conv_search', 'छाटणी');
      expect(search1.length, 2);

      final search2 = chatNotifier.searchMessagesInConv('conv_search', 'सप्टेंबर');
      expect(search2.length, 1);
      expect(search2.first.id, 'm2');

      final search3 = chatNotifier.searchMessagesInConv('conv_search', 'NonExistentWord');
      expect(search3.length, 0);
    });

    test('SignalR message delivery and read events update statuses', () {
      final msg = ChatMessage(
        id: 'msg_sig_1',
        clientMessageId: 'cli_sig_1',
        conversationId: 'conv_sig',
        senderId: 'farmer_user_01',
        type: ChatMessageType.text,
        text: 'Hello SignalR status test',
        deliveryStatus: 'Sent',
        createdAt: DateTime.now(),
      );
      chatNotifier.addMessageLocally(msg);

      // Trigger MessageDelivered callback directly
      signalR.onMessageDelivered?.call('msg_sig_1', DateTime.now());
      var msgs = chatNotifier.searchMessagesInConv('conv_sig', 'Hello SignalR');
      expect(msgs.first.deliveryStatus, 'Delivered');

      // Trigger MessageRead callback from another user
      signalR.onMessageRead?.call('conv_sig', 'expert_other_user', DateTime.now());
      msgs = chatNotifier.searchMessagesInConv('conv_sig', 'Hello SignalR');
      expect(msgs.first.deliveryStatus, 'Read');
    });

    test('Delete message for everyone marks isDeleted = true', () async {
      final msg = ChatMessage(
        id: 'msg_del_test',
        clientMessageId: 'cli_del_test',
        conversationId: 'conv_del',
        senderId: 'farmer_user_01',
        type: ChatMessageType.text,
        text: 'This should be deleted',
        createdAt: DateTime.now(),
      );
      chatNotifier.addMessageLocally(msg);

      await chatNotifier.deleteMessage('msg_del_test', forEveryone: true);
      final msgs = chatNotifier.searchMessagesInConv('conv_del', 'This should be deleted');
      expect(msgs.first.isDeleted, true);
    });

    test('Delete message for me removes it from list', () async {
      final msg = ChatMessage(
        id: 'msg_del_me',
        clientMessageId: 'cli_del_me',
        conversationId: 'conv_del_me',
        senderId: 'farmer_user_01',
        type: ChatMessageType.text,
        text: 'Remove from my device',
        createdAt: DateTime.now(),
      );
      chatNotifier.addMessageLocally(msg);

      await chatNotifier.deleteMessage('msg_del_me', forEveryone: false);
      final msgs = chatNotifier.searchMessagesInConv('conv_del_me', 'Remove from my device');
      expect(msgs.isEmpty, true);
    });
  });
}
