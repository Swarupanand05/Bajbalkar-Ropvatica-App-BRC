import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/database/chat_database_helper.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/chat_media_service.dart';
import '../../../core/services/signalr_service.dart';
import '../../../core/services/local_storage.dart';
import '../models/message_model.dart';

class ChatNotifier extends ChangeNotifier {
  final ApiClient apiClient;
  final SignalRService signalR;
  final LocalStorage storage;
  final ChatMediaService _chatMediaService = ChatMediaService();

  List<ConversationSummary> _conversations = [];
  final Map<String, List<ChatMessage>> _messagesByConv = {};
  bool _isLoading = false;
  String? _activeConversationId;
  bool _isTyping = false;

  // Presence map: peerId -> (isOnline, lastSeenAt)
  final Map<String, ({bool isOnline, DateTime? lastSeenAt})> _peerPresence = {};

  // Archive / mute / pin state (local)
  final Set<String> _archivedConvIds = {};
  final Set<String> _mutedConvIds = {};
  final List<String> _pinnedConvIds = [];

  // Disappearing message timers: convId -> timer value ('off','24h','7d','90d')
  final Map<String, String> _disappearingTimers = {};
  String _globalDisappearingTimer = 'off';
  Timer? _expiryWatcherTimer;

  ChatNotifier({
    required this.apiClient,
    required this.signalR,
    required this.storage,
  }) {
    _initSignalRListeners();
    _loadInitialCache();
    _startExpiryWatcher();
  }

  List<ConversationSummary> get conversations => _conversations;

  List<ConversationSummary> get pinnedConversations =>
      _conversations.where((c) => _pinnedConvIds.contains(c.id)).toList();

  List<ConversationSummary> get unpinnedConversations => _conversations
      .where((c) => !_pinnedConvIds.contains(c.id) && !_archivedConvIds.contains(c.id))
      .toList();

  List<ConversationSummary> get archivedConversations =>
      _conversations.where((c) => _archivedConvIds.contains(c.id)).toList();

  List<ChatMessage> get activeMessages => _messagesByConv[_activeConversationId] ?? [];

  bool get isLoading => _isLoading;
  bool get isTyping => _isTyping;
  String get currentUserId => storage.userId ?? '';
  String? get activeConversationId => _activeConversationId;

  int get totalUnreadCount =>
      _conversations.fold(0, (sum, c) => sum + c.unreadCount);

  bool isMuted(String convId) => _mutedConvIds.contains(convId);
  bool isArchived(String convId) => _archivedConvIds.contains(convId);
  bool isPinned(String convId) => _pinnedConvIds.contains(convId);

  String getDisappearingTimer(String convId) =>
      _disappearingTimers[convId] ?? _globalDisappearingTimer;

  String get globalDisappearingTimer => _globalDisappearingTimer;

  /// Returns cached presence for [peerId]. Used by chat_conversation_screen
  /// to reflect live online/offline state without an extra REST call.
  ({bool isOnline, DateTime? lastSeenAt}) getPeerPresence(String peerId) =>
      _peerPresence[peerId] ?? (isOnline: false, lastSeenAt: null);

  /// Seeds the presence cache from an external REST result (e.g., initial screen load).
  /// Does NOT call notifyListeners() — the caller's setState / build handles the refresh.
  void seedPeerPresence(String peerId, {required bool isOnline, DateTime? lastSeenAt}) {
    _peerPresence[peerId] = (isOnline: isOnline, lastSeenAt: lastSeenAt);
    // Update matching conversation isOnline badge too
    final convIdx = _conversations.indexWhere((c) => c.id == peerId);
    if (convIdx != -1) {
      _conversations[convIdx] = _conversations[convIdx].copyWith(isOnline: isOnline);
    }
    notifyListeners();
  }

  Future<void> _loadInitialCache() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final savedPinned = sp.getStringList('pinned_conv_ids_v1');
      if (savedPinned != null) {
        _pinnedConvIds.clear();
        _pinnedConvIds.addAll(savedPinned);
      }
      // Load disappearing timers
      final timerJson = sp.getString('disappearing_timers_v1');
      if (timerJson != null) {
        final map = jsonDecode(timerJson) as Map<String, dynamic>;
        _disappearingTimers.addAll(map.map((k, v) => MapEntry(k, v.toString())));
      }
      _globalDisappearingTimer = sp.getString('global_disappearing_timer') ?? 'off';
      final cachedConvs = await ChatDatabaseHelper.instance.getCachedConversations();
      if (cachedConvs.isNotEmpty && _conversations.isEmpty) {
        _conversations = cachedConvs;
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Starts a periodic timer (every 5s) to prune expired messages from memory and SQLite in real time.
  void _startExpiryWatcher() {
    _expiryWatcherTimer?.cancel();
    _expiryWatcherTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final now = DateTime.now();
      bool changed = false;
      for (final convId in _messagesByConv.keys) {
        final list = _messagesByConv[convId]!;
        final before = list.length;
        list.removeWhere((m) => m.expiresAt != null && !m.isKept && m.expiresAt!.isBefore(now));
        if (list.length != before) changed = true;
      }
      if (changed) {
        await ChatDatabaseHelper.instance.deleteExpiredMessages();
        notifyListeners();
      }
    });
  }

  void _initSignalRListeners() {
    // 1. Connection status & offline outbox draining
    signalR.onConnectionStateChanged = (connected) {
      if (connected) {
        drainOutbox();
      }
    };

    // 2. Incoming message
    signalR.onMessageReceived = (data) {
      final msg = ChatMessage.fromJson(data);
      final list = _messagesByConv[msg.conversationId] ?? [];
      if (!list.any((m) => m.id == msg.id)) {
        list.insert(0, msg);
        _messagesByConv[msg.conversationId] = list;
      }

      // Update conversations preview
      final convIdx = _conversations.indexWhere((c) => c.id == msg.conversationId);
      if (convIdx != -1) {
        final old = _conversations[convIdx];
        final isCurrentActive = msg.conversationId == _activeConversationId;
        _conversations[convIdx] = ConversationSummary(
          id: old.id,
          type: old.type,
          title: old.title,
          avatarKey: old.avatarKey,
          lastMessageText: msg.text ?? '[${msg.type.name}]',
          lastMessageTime: msg.createdAt,
          unreadCount: isCurrentActive ? 0 : old.unreadCount + 1,
          isOnline: old.isOnline,
        );
      }

      // Automatically send delivery ack & read receipt
      if (msg.senderId != currentUserId) {
        signalR.markDelivered(msg.id);
        if (msg.conversationId == _activeConversationId) {
          signalR.markRead(msg.conversationId);
        }
      }

      // Persist to local SQLite
      ChatDatabaseHelper.instance.saveMessages([msg]);
      notifyListeners();
    };

    // 3. Delivery status acks: Sent (✓) → Delivered (✓✓)
    signalR.onMessageDelivered = (messageId, deliveredAt) {
      _updateMessageStatusById(messageId, 'Delivered', deliveredAt: deliveredAt);
    };

    // 4. Read receipts: Delivered (✓✓) → Read (blue ✓✓)
    signalR.onMessageRead = (convId, userId, readAt) {
      if (userId != currentUserId) {
        final list = _messagesByConv[convId];
        if (list != null) {
          bool changed = false;
          for (var i = 0; i < list.length; i++) {
            if (list[i].senderId == currentUserId && list[i].deliveryStatus != 'Read') {
              list[i] = list[i].copyWith(deliveryStatus: 'Read', readAt: readAt);
              changed = true;
            }
          }
          if (changed) {
            ChatDatabaseHelper.instance.saveMessages(list);
            notifyListeners();
          }
        }
      }
    };

    // 5. Message edited
    signalR.onMessageEdited = (data) {
      final updated = ChatMessage.fromJson(data);
      final list = _messagesByConv[updated.conversationId];
      if (list != null) {
        final idx = list.indexWhere((m) => m.id == updated.id);
        if (idx != -1) {
          list[idx] = updated;
          ChatDatabaseHelper.instance.saveMessages([updated]);
          notifyListeners();
        }
      }
    };

    // 6. Message deleted
    signalR.onMessageDeleted = (messageId, deleteFor) {
      for (final list in _messagesByConv.values) {
        final idx = list.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          if (deleteFor == 'everyone') {
            list[idx] = list[idx].copyWith(isDeleted: true);
            ChatDatabaseHelper.instance.saveMessages([list[idx]]);
          } else {
            list.removeAt(idx);
          }
          notifyListeners();
          break;
        }
      }
    };

    // 7. Message reactions
    signalR.onReactionUpdated = (messageId, reactionsList) {
      final emojis = reactionsList
          .map((r) => (r is Map ? r['emoji']?.toString() : r?.toString()) ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
      for (final list in _messagesByConv.values) {
        final idx = list.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          list[idx] = list[idx].copyWith(reactions: emojis);
          ChatDatabaseHelper.instance.saveMessages([list[idx]]);
          notifyListeners();
          break;
        }
      }
    };

    // 8. Typing indicators
    signalR.onTypingStarted = (convId, userId) {
      if (convId == _activeConversationId && userId != currentUserId) {
        _isTyping = true;
        notifyListeners();
      }
    };

    signalR.onTypingStopped = (convId, userId) {
      if (convId == _activeConversationId && userId != currentUserId) {
        _isTyping = false;
        notifyListeners();
      }
    };

    // 9. Live presence updates from other contacts
    signalR.onPresenceUpdated = (userId, isOnline, lastSeenAt) {
      _peerPresence[userId] = (isOnline: isOnline, lastSeenAt: lastSeenAt);
      // Update isOnline flag on any matching conversation summary
      final convIdx = _conversations.indexWhere((c) => c.id == userId || c.title == userId);
      if (convIdx != -1) {
        _conversations[convIdx] = _conversations[convIdx].copyWith(isOnline: isOnline);
      }
      notifyListeners();
    };

    // 10. Disappearing timer updated in real time
    signalR.onDisappearingTimerUpdated = (convId, timerVal, durationSeconds, updatedBy) async {
      _disappearingTimers[convId] = timerVal;
      try {
        final sp = await SharedPreferences.getInstance();
        await sp.setString('disappearing_timers_v1', jsonEncode(_disappearingTimers));
      } catch (_) {}

      final isMe = updatedBy == currentUserId;
      final text = isMe
          ? (timerVal == 'off'
              ? 'You turned off disappearing messages.'
              : 'You set disappearing messages to $timerVal.')
          : (timerVal == 'off'
              ? 'Disappearing messages were turned off.'
              : 'Disappearing messages were set to $timerVal.');

      final systemMsg = ChatMessage(
        id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
        clientMessageId: 'sys_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: convId,
        senderId: 'system',
        type: ChatMessageType.text,
        text: text,
        createdAt: DateTime.now(),
      );
      final list = _messagesByConv[convId] ?? [];
      list.insert(0, systemMsg);
      _messagesByConv[convId] = list;
      notifyListeners();
    };

    // 11. Message kept/unkept in real time
    signalR.onMessageKept = (messageId, isKept) {
      for (final list in _messagesByConv.values) {
        final idx = list.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          list[idx] = list[idx].copyWith(isKept: isKept);
          ChatDatabaseHelper.instance.updateMessageKept(messageId, isKept);
          notifyListeners();
          break;
        }
      }
    };

    // 12. View once opened in real time
    signalR.onViewOnceOpened = (messageId, openedBy) {
      for (final list in _messagesByConv.values) {
        final idx = list.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          list[idx] = list[idx].copyWith(isOpened: true);
          ChatDatabaseHelper.instance.updateViewOnceOpened(messageId);
          notifyListeners();
          break;
        }
      }
    };
  }

  void _updateMessageStatusById(String messageId, String status, {DateTime? deliveredAt, DateTime? readAt}) {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == messageId);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(
          deliveryStatus: status,
          deliveredAt: deliveredAt ?? list[idx].deliveredAt,
          readAt: readAt ?? list[idx].readAt,
        );
        ChatDatabaseHelper.instance.saveMessages([list[idx]]);
        notifyListeners();
        return;
      }
    }
  }

  Future<void> markViewOnceOpened(String messageId) async {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == messageId);
      if (idx != -1) {
        final old = list[idx];
        list[idx] = old.copyWith(isOpened: true);
        ChatDatabaseHelper.instance.updateViewOnceOpened(messageId);
        notifyListeners();
        try {
          await apiClient.post('/api/messages/$messageId/view-once-opened');
        } catch (_) {}
        return;
      }
    }
  }

  Future<void> toggleKeepMessage(ChatMessage msg) async {
    final newKept = !msg.isKept;
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == msg.id);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(isKept: newKept);
        ChatDatabaseHelper.instance.updateMessageKept(msg.id, newKept);
        notifyListeners();
        break;
      }
    }
    try {
      await apiClient.post('/api/messages/${msg.id}/keep');
    } catch (_) {}
  }

  Future<void> fetchConversations() async {
    // Only show loading indicator on empty initial state (Stale-While-Revalidate)
    if (_conversations.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }

    // 1. Load SQLite cache first for instant UX if memory is empty
    if (_conversations.isEmpty) {
      try {
        final cached = await ChatDatabaseHelper.instance.getCachedConversations();
        if (cached.isNotEmpty) {
          _conversations = cached;
          _isLoading = false;
          notifyListeners();
        }
      } catch (_) {
        // Ignored if local SQLite is unavailable in tests or constrained environment
      }
    }

    // 2. Fetch fresh conversations from API in background
    try {
      final res = await apiClient.get(ApiEndpoints.conversations);
      if (res.statusCode == 200) {
        final List list = res.data;
        _conversations = list.map((c) => ConversationSummary.fromJson(c, currentUserId)).toList();
        await ChatDatabaseHelper.instance.saveConversations(_conversations);
      }
    } catch (e) {
      debugPrint('Error fetching conversations: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _updateConversationPreview(
    String convId,
    String previewText,
    DateTime time, {
    String? defaultTitle,
    /// Pass true only when the local user sent the message (always zero unread).
    /// Pass false (default) for incoming messages from others so we only reset
    /// unread when the conversation is currently active.
    bool isOutgoing = true,
  }) {
    final convIdx = _conversations.indexWhere((c) => c.id == convId);
    if (convIdx != -1) {
      final old = _conversations[convIdx];
      final isActive = convId == _activeConversationId;
      // Keep existing unread for background conversations receiving a message
      final newUnread = isOutgoing || isActive ? 0 : old.unreadCount + 1;
      final updated = ConversationSummary(
        id: old.id,
        type: old.type,
        title: old.title,
        avatarKey: old.avatarKey,
        lastMessageText: previewText,
        lastMessageTime: time,
        unreadCount: newUnread,
        isOnline: old.isOnline,
      );
      _conversations.removeAt(convIdx);
      _conversations.insert(0, updated);
    } else {
      _conversations.insert(
        0,
        ConversationSummary(
          id: convId,
          type: 'Direct',
          title: defaultTitle ?? 'बजबळकर रोपवाटिका कृषी सल्लागार',
          lastMessageText: previewText,
          lastMessageTime: time,
          unreadCount: 0,
          isOnline: true,
        ),
      );
    }
    ChatDatabaseHelper.instance.saveConversations(_conversations);
  }

  Future<void> selectConversation(String convId, {ConversationSummary? summary}) async {
    // Leave the previous conversation's SignalR group to stop receiving events
    // from it while the user is in a different chat.
    if (_activeConversationId != null && _activeConversationId != convId) {
      unawaited(signalR.leaveConversation(_activeConversationId!));
    }

    _activeConversationId = convId;

    if (summary != null) {
      final idx = _conversations.indexWhere((c) => c.id == convId);
      if (idx == -1) {
        _conversations.insert(0, summary);
        unawaited(ChatDatabaseHelper.instance.saveConversations(_conversations));
      }
    }

    // 1. Reset unread count locally immediately for instant feedback
    final convIdx = _conversations.indexWhere((c) => c.id == convId);
    if (convIdx != -1) {
      final old = _conversations[convIdx];
      _conversations[convIdx] = ConversationSummary(
        id: old.id, type: old.type, title: old.title,
        avatarKey: old.avatarKey, lastMessageText: old.lastMessageText,
        lastMessageTime: old.lastMessageTime, unreadCount: 0,
        isOnline: old.isOnline,
      );
      unawaited(ChatDatabaseHelper.instance.saveConversations(_conversations));
      notifyListeners();
    }

    // 2. Instantly populate cached messages from memory or SQLite
    if (_messagesByConv[convId] == null || _messagesByConv[convId]!.isEmpty) {
      final cached = await ChatDatabaseHelper.instance.getCachedMessages(convId);
      if (cached.isNotEmpty) {
        _messagesByConv[convId] = cached;
        notifyListeners();
      }
    }

    // 3. Fire real-time join, mark-read, and server message sync in parallel without blocking screen transition
    unawaited(Future.wait([
      signalR.joinConversation(convId),
      signalR.markRead(convId),
      apiClient.post(ApiEndpoints.markConversationRead(convId)).then((_) {}).catchError((_) => null),
      fetchMessages(convId),
    ]));
  }

  Future<void> fetchMessages(String convId) async {
    final now = DateTime.now();
    // 1. Load cached messages from SQLite
    final cached = await ChatDatabaseHelper.instance.getCachedMessages(convId);
    final validCached = cached.where((m) => m.expiresAt == null || m.isKept || m.expiresAt!.isAfter(now)).toList();
    if (validCached.isNotEmpty) {
      _messagesByConv[convId] = validCached;
      notifyListeners();
    }

    // 2. Fetch from API
    try {
      final res = await apiClient.get(ApiEndpoints.conversationMessages(convId));
      if (res.statusCode == 200) {
        final List list = res.data;
        if (list.isNotEmpty) {
          final serverMsgs = list
              .map((m) => ChatMessage.fromJson(m))
              .where((m) => m.expiresAt == null || m.isKept || m.expiresAt!.isAfter(DateTime.now()))
              .toList();
          _messagesByConv[convId] = serverMsgs;
          await ChatDatabaseHelper.instance.saveMessages(serverMsgs);
          notifyListeners();
          return;
        }
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    }

    // AI welcome greeting only if brand new AI chat
    if ((_messagesByConv[convId] ?? []).isEmpty) {
      if (convId == 'agri_ai_copilot') {
        _messagesByConv[convId] = [
          ChatMessage(
            id: 'ai_welcome_1',
            clientMessageId: 'ai_welcome_1',
            conversationId: convId,
            senderId: 'agri_ai_copilot',
            type: ChatMessageType.text,
            text: 'नमस्कार शेतकरी बंधूंनो! 🌱 मी बजबळकर कृषी AI मित्र आहे. कीड-रोग नियंत्रण, फवारणीचे वेळापत्रक किंवा खत व्यवस्थापनाविषयी काहीही विचारा.\n(उदा. "@AI डाळिंब तेलकट डाग औषध", "@AI टोमॅटो करपा नियंत्रण")',
            deliveryStatus: 'Read',
            createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
          ),
        ];
        notifyListeners();
      }
    }
  }

  Future<void> addReceivedMessage(ChatMessage msg) async {
    final list = _messagesByConv[msg.conversationId] ?? [];
    if (!list.any((m) => m.id == msg.id && m.clientMessageId == msg.clientMessageId)) {
      list.insert(0, msg);
      _messagesByConv[msg.conversationId] = list;
    }
    _updateConversationPreview(
      msg.conversationId,
      msg.text ?? 'Advisory message',
      msg.createdAt,
      isOutgoing: false,
    );
    await ChatDatabaseHelper.instance.saveMessages([msg]);
    notifyListeners();
  }

  Future<void> sendTextMessage(String text, {ChatMessage? replyTo}) async {
    if (_activeConversationId == null || text.trim().isEmpty) return;

    final clientMsgId = DateTime.now().millisecondsSinceEpoch.toString();
    final replyRef = replyTo != null
        ? ReplyReference(
            messageId: replyTo.id,
            senderId: replyTo.senderId,
            preview: replyTo.text ?? (replyTo.type == ChatMessageType.image ? 'Photo' : 'Media attachment'),
            messageType: replyTo.type,
          )
        : null;

    // Compute expiry if timer active
    final timerVal = getDisappearingTimer(_activeConversationId!);
    DateTime? expiresAt;
    if (timerVal != 'off') {
      final now = DateTime.now();
      if (timerVal == '24h') {
        expiresAt = now.add(const Duration(hours: 24));
      } else if (timerVal == '7d') {
        expiresAt = now.add(const Duration(days: 7));
      } else if (timerVal == '90d') {
        expiresAt = now.add(const Duration(days: 90));
      }
    }

    final optimisticMsg = ChatMessage(
      id: 'msg_$clientMsgId', clientMessageId: clientMsgId,
      conversationId: _activeConversationId!, senderId: currentUserId,
      type: ChatMessageType.text, text: text.trim(),
      replyTo: replyRef,
      deliveryStatus: 'Pending', createdAt: DateTime.now(),
      expiresAt: expiresAt,
    );

    final list = _messagesByConv[_activeConversationId!] ?? [];
    list.insert(0, optimisticMsg);
    _messagesByConv[_activeConversationId!] = list;
    _updateConversationPreview(
      _activeConversationId!,
      text.trim(),
      optimisticMsg.createdAt,
      isOutgoing: true,
    );
    notifyListeners();

    // Cache locally
    await ChatDatabaseHelper.instance.saveMessages([optimisticMsg]);

    final payload = {
      'clientMessageId': clientMsgId,
      'type': 0,
      'text': text.trim(),
      if (replyRef != null)
        'replyTo': {
          'messageId': replyRef.messageId,
          'senderId': replyRef.senderId,
          'preview': replyRef.preview,
        },
    };

    await ChatDatabaseHelper.instance.enqueueOutbox(
      clientMessageId: clientMsgId,
      conversationId: _activeConversationId!,
      payload: payload,
    );

    await _dispatchPayload(clientMsgId, _activeConversationId!, payload);
  }

  Future<void> sendMediaMessage({
    required String conversationId,
    required ChatMessageType type,
    String? text,
    String? mediaStorageKey,
    String? mediaFileName,
    String? mediaMimeType,
    int? mediaSize,
    int? audioDurationSeconds,
    double? latitude,
    double? longitude,
    String? locationAddress,
    String? contactName,
    String? contactPhone,
    bool isViewOnce = false,
    String? localFilePath,
  }) async {
    final clientMsgId = DateTime.now().millisecondsSinceEpoch.toString();
    final timerVal = getDisappearingTimer(conversationId);
    DateTime? expiresAt;
    if (!isViewOnce && timerVal != 'off') {
      final now = DateTime.now();
      if (timerVal == '24h') {
        expiresAt = now.add(const Duration(hours: 24));
      } else if (timerVal == '7d') {
        expiresAt = now.add(const Duration(days: 7));
      } else if (timerVal == '90d') {
        expiresAt = now.add(const Duration(days: 90));
      }
    }

    final optimisticMsg = ChatMessage(
      id: 'msg_$clientMsgId',
      clientMessageId: clientMsgId,
      conversationId: conversationId,
      senderId: currentUserId,
      type: type,
      text: text,
      mediaStorageKey: mediaStorageKey,
      mediaFileName: mediaFileName,
      mediaMimeType: mediaMimeType,
      mediaSize: mediaSize,
      audioDurationSeconds: audioDurationSeconds,
      latitude: latitude,
      longitude: longitude,
      locationAddress: locationAddress,
      contactName: contactName,
      contactPhone: contactPhone,
      isViewOnce: isViewOnce,
      isOpened: false,
      deliveryStatus: 'Pending',
      createdAt: DateTime.now(),
      expiresAt: expiresAt,
    );

    final list = _messagesByConv[conversationId] ?? [];
    list.insert(0, optimisticMsg);
    _messagesByConv[conversationId] = list;
    final previewText = isViewOnce
        ? 'Photo (View once)'
        : (text != null && text.isNotEmpty
            ? text
            : (type == ChatMessageType.image
                ? 'Photo'
                : (type == ChatMessageType.audio
                    ? 'Voice message'
                    : (type == ChatMessageType.location ? 'Location' : 'Media'))));
    _updateConversationPreview(
      conversationId,
      previewText,
      optimisticMsg.createdAt,
      isOutgoing: true,
    );
    notifyListeners();

    // Cache locally
    await ChatDatabaseHelper.instance.saveMessages([optimisticMsg]);

    final payload = {
      'clientMessageId': clientMsgId,
      'type': type.index,
      'text': text,
      'isViewOnce': isViewOnce,
      if (mediaStorageKey != null || localFilePath != null)
        'media': {
          'storageKey': mediaStorageKey ?? '',
          'fileName': mediaFileName ?? 'file',
          'mimeType': mediaMimeType ?? 'application/octet-stream',
          'size': mediaSize ?? 0,
          'durationSeconds': audioDurationSeconds ?? 0,
        },
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (locationAddress != null) 'locationAddress': locationAddress,
      if (contactName != null) 'contactName': contactName,
      if (contactPhone != null) 'contactPhone': contactPhone,
    };

    await ChatDatabaseHelper.instance.enqueueOutbox(
      clientMessageId: clientMsgId,
      conversationId: conversationId,
      payload: payload,
      localFilePath: localFilePath,
    );

    await _dispatchPayload(clientMsgId, conversationId, payload, localFilePath: localFilePath);
  }

  Future<void> drainOutbox() async {
    try {
      final pending = await ChatDatabaseHelper.instance.getPendingOutbox();
      for (final item in pending) {
        final clientMsgId = item['clientMessageId'] as String;
        final convId = item['conversationId'] as String;
        final payloadJson = item['payloadJson'] as String;
        final localFilePath = item['localFilePath'] as String?;
        final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
        await _dispatchPayload(clientMsgId, convId, payload, localFilePath: localFilePath);
      }
    } catch (e) {
      debugPrint('Error draining outbox: $e');
    }
  }

  Future<void> _dispatchPayload(
    String clientMsgId,
    String conversationId,
    Map<String, dynamic> payload, {
    String? localFilePath,
  }) async {
    try {
      // If media storageKey is missing and we have local file, attempt upload now
      if (payload.containsKey('media') && localFilePath != null) {
        final mediaMap = payload['media'] as Map<String, dynamic>;
        final currentKey = mediaMap['storageKey'] as String?;
        if (currentKey == null || currentKey.isEmpty) {
          final file = File(localFilePath);
          if (await file.exists()) {
            final typeIdx = (payload['type'] as int?) ?? 1;
            final typeStr = typeIdx == 2 ? 'audio' : (typeIdx == 3 ? 'video' : 'image');
            final uploaded = await _chatMediaService.uploadFile(
              file,
              mediaType: typeStr,
              token: storage.accessToken,
            );
            if (uploaded != null) {
              mediaMap['storageKey'] = uploaded.storageKey;
              mediaMap['fileName'] = uploaded.fileName;
              mediaMap['mimeType'] = uploaded.mimeType;
              mediaMap['size'] = uploaded.size;
            }
          }
        }
      }

      final res = await apiClient.post(
        ApiEndpoints.conversationMessages(conversationId),
        data: payload,
      );
      if (res.statusCode == 200) {
        final sent = ChatMessage.fromJson(res.data);
        final list = _messagesByConv[conversationId] ?? [];
        final idx = list.indexWhere((m) => m.clientMessageId == clientMsgId);
        if (idx != -1) {
          list[idx] = sent;
        }
        await ChatDatabaseHelper.instance.removeOutbox(clientMsgId);
        await ChatDatabaseHelper.instance.saveMessages([sent]);
        notifyListeners();
      } else {
        _updateLocalClientStatus(clientMsgId, 'Sent');
      }
    } catch (e) {
      debugPrint('Dispatch outbox item error: $e');
      _updateLocalClientStatus(clientMsgId, 'Pending');
    }
  }

  void _updateLocalClientStatus(String clientMsgId, String status) {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.clientMessageId == clientMsgId);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(deliveryStatus: status);
        ChatDatabaseHelper.instance.saveMessages([list[idx]]);
        notifyListeners();
        return;
      }
    }
  }

  Future<void> deleteMessage(String msgId, {bool forEveryone = false}) async {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == msgId);
      if (idx != -1) {
        if (forEveryone) {
          list[idx] = list[idx].copyWith(isDeleted: true);
          ChatDatabaseHelper.instance.saveMessages([list[idx]]);
        } else {
          list.removeAt(idx);
        }
        notifyListeners();
        break;
      }
    }
    await signalR.deleteMessage(msgId, deleteForEveryone: forEveryone);
    try {
      await apiClient.delete(
        ApiEndpoints.messageAction(msgId),
        data: {'deleteForEveryone': forEveryone},
      );
    } catch (e) {
      debugPrint('Error deleting message: $e');
    }
  }

  Future<void> addReaction(String msgId, String emoji) async {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == msgId);
      if (idx != -1) {
        final existing = List<String>.from(list[idx].reactions);
        if (!existing.contains(emoji)) existing.add(emoji);
        list[idx] = list[idx].copyWith(reactions: existing);
        ChatDatabaseHelper.instance.saveMessages([list[idx]]);
        notifyListeners();
        break;
      }
    }
    await signalR.sendReaction(msgId, emoji);
    try {
      await apiClient.post(ApiEndpoints.messageReactions(msgId), data: {'emoji': emoji});
    } catch (e) {
      debugPrint('Error adding reaction: $e');
    }
  }

  void toggleStarMessage(String msgId) {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == msgId);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(isStarred: !list[idx].isStarred);
        ChatDatabaseHelper.instance.saveMessages([list[idx]]);
        notifyListeners();
        // Sync with cloud farm diary in background
        () async {
          try {
            await apiClient.post(ApiEndpoints.starMessage(msgId));
          } catch (e) {
            debugPrint('Error syncing star to cloud: $e');
          }
        }();
        return;
      }
    }
  }

  Future<void> forwardMessage(ChatMessage msg, String targetConvId) async {
    final clientMsgId = DateTime.now().millisecondsSinceEpoch.toString();
    final forwarded = ChatMessage(
      id: 'fwd_$clientMsgId', clientMessageId: clientMsgId,
      conversationId: targetConvId, senderId: currentUserId,
      type: msg.type, text: msg.text,
      mediaStorageKey: msg.mediaStorageKey,
      mediaFileName: msg.mediaFileName, mediaSize: msg.mediaSize,
      latitude: msg.latitude, longitude: msg.longitude,
      locationAddress: msg.locationAddress,
      contactName: msg.contactName, contactPhone: msg.contactPhone,
      deliveryStatus: 'Pending', createdAt: DateTime.now(),
      isForwarded: true,
    );
    final list = _messagesByConv[targetConvId] ?? [];
    list.insert(0, forwarded);
    _messagesByConv[targetConvId] = list;
    notifyListeners();

    try {
      await apiClient.post(
        ApiEndpoints.conversationMessages(targetConvId),
        data: {
          'clientMessageId': clientMsgId,
          'type': msg.type.index,
          'text': msg.text,
          'forwardedFrom': msg.id,
        },
      );
    } catch (e) {
      debugPrint('Error forwarding message: $e');
    }
  }

  void addMessageLocally(ChatMessage msg) {
    final convId = msg.conversationId;
    final list = _messagesByConv[convId] ?? [];
    list.insert(0, msg);
    _messagesByConv[convId] = list;
    ChatDatabaseHelper.instance.saveMessages([msg]);
    notifyListeners();
  }

  // ── Archive / Mute / Pin ──────────────────────────────────────────
  void archiveConversation(String convId) {
    _archivedConvIds.add(convId);
    notifyListeners();
  }

  void unarchiveConversation(String convId) {
    _archivedConvIds.remove(convId);
    notifyListeners();
  }

  void toggleMute(String convId) {
    if (_mutedConvIds.contains(convId)) {
      _mutedConvIds.remove(convId);
    } else {
      _mutedConvIds.add(convId);
    }
    notifyListeners();
  }

  Future<void> _savePinnedToPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setStringList('pinned_conv_ids_v1', _pinnedConvIds);
    } catch (_) {}
  }

  void togglePin(String convId) {
    if (_pinnedConvIds.contains(convId)) {
      _pinnedConvIds.remove(convId);
    } else {
      _pinnedConvIds.insert(0, convId);
    }
    _savePinnedToPrefs();
    notifyListeners();
  }

  Future<void> markAllAsRead() async {
    for (int i = 0; i < _conversations.length; i++) {
      _conversations[i] = _conversations[i].copyWith(unreadCount: 0);
    }
    await ChatDatabaseHelper.instance.markAllConversationsRead();
    notifyListeners();
  }

  Future<void> editMessage(String messageId, String newText) async {
    for (final list in _messagesByConv.values) {
      final idx = list.indexWhere((m) => m.id == messageId);
      if (idx != -1) {
        final updatedMsg = list[idx].copyWith(
          text: newText,
          isEdited: true,
        );
        list[idx] = updatedMsg;
        await ChatDatabaseHelper.instance.updateMessageText(messageId, newText);

        final convIdx = _conversations.indexWhere((c) => c.id == updatedMsg.conversationId);
        if (convIdx != -1 && list.first.id == messageId) {
          _conversations[convIdx] = _conversations[convIdx].copyWith(
            lastMessageText: newText,
          );
        }

        notifyListeners();

        try {
          await apiClient.put(
            '${ApiEndpoints.conversationMessages(updatedMsg.conversationId)}/$messageId',
            data: {'text': newText},
          );
        } catch (_) {}
        break;
      }
    }
  }

  Future<void> deleteConversation(String conversationId) async {
    _conversations.removeWhere((c) => c.id == conversationId);
    _messagesByConv.remove(conversationId);
    _pinnedConvIds.remove(conversationId);
    _archivedConvIds.remove(conversationId);
    _mutedConvIds.remove(conversationId);
    _savePinnedToPrefs();
    await ChatDatabaseHelper.instance.deleteConversation(conversationId);
    notifyListeners();
    try {
      await apiClient.delete('${ApiEndpoints.conversations}/$conversationId');
    } catch (_) {}
  }

  Future<void> clearConversationMessages(String conversationId) async {
    _messagesByConv[conversationId] = [];
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx != -1) {
      _conversations[idx] = _conversations[idx].copyWith(
        lastMessageText: '',
        unreadCount: 0,
      );
    }
    await ChatDatabaseHelper.instance.clearConversationMessages(conversationId);
    notifyListeners();
  }

  void addConversationLocally(ConversationSummary conversation) {
    final idx = _conversations.indexWhere((c) => c.id == conversation.id);
    if (idx != -1) {
      _conversations[idx] = conversation;
    } else {
      _conversations.insert(0, conversation);
    }
    ChatDatabaseHelper.instance.saveConversations([conversation]);
    notifyListeners();
  }

  /// Fetches starred messages with cloud-first strategy:
  /// 1. Load local SQLite cache immediately (instant display).
  /// 2. Fetch from server endpoint and merge, updating local cache.
  /// Returns the merged list sorted newest-first.
  Future<List<ChatMessage>> fetchStarredMessages() async {
    // 1. Local cache as the immediate baseline
    final local = await ChatDatabaseHelper.instance.getStarredMessages();
    final localMap = {for (final m in local) m.id: m};

    try {
      final res = await apiClient.get(ApiEndpoints.starredMessages);
      if (res.statusCode == 200 && res.data is List) {
        final serverMsgs = (res.data as List)
            .whereType<Map<String, dynamic>>()
            .map((j) => ChatMessage.fromJson(j))
            .toList();

        // Merge: server truth wins for isStarred, local wins for presence of msg
        for (final msg in serverMsgs) {
          localMap[msg.id] = msg;
        }
        // Mark any local-only starred messages that server no longer has as unstarred
        for (final localMsg in local) {
          if (!serverMsgs.any((s) => s.id == localMsg.id)) {
            localMap[localMsg.id] = localMsg.copyWith(isStarred: false);
          }
        }

        // Persist server-synced state
        final toSave = serverMsgs.isNotEmpty ? serverMsgs : local;
        if (toSave.isNotEmpty) {
          await ChatDatabaseHelper.instance.saveMessages(toSave);
        }
      }
    } catch (e) {
      debugPrint('[ChatNotifier] fetchStarredMessages cloud sync failed: $e — using local');
    }

    return (localMap.values.where((m) => m.isStarred).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  // Keep old name as alias for backward compatibility
  Future<List<ChatMessage>> getStarredMessages() => fetchStarredMessages();


  // ── Search ────────────────────────────────────────────────────────
  List<ChatMessage> searchMessagesInConv(String convId, String query) {
    if (query.trim().isEmpty) return [];
    final list = _messagesByConv[convId] ?? [];
    return list
        .where((m) => m.text != null && m.text!.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  DateTime? _lastTypingSentTime;

  // ── Typing ───────────────────────────────────────────────────────
  void startTyping() {
    if (_activeConversationId != null) {
      final now = DateTime.now();
      if (_lastTypingSentTime == null || now.difference(_lastTypingSentTime!).inMilliseconds > 3000) {
        _lastTypingSentTime = now;
        signalR.startTyping(_activeConversationId!);
      }
    }
  }

  void stopTyping() {
    if (_activeConversationId != null) {
      _lastTypingSentTime = null;
      signalR.stopTyping(_activeConversationId!);
    }
  }

  // ── Disappearing Message Timers ───────────────────────────────────

  /// Set per-conversation disappearing timer, notify backend, insert system message, and persist to SharedPreferences.
  Future<void> setDisappearingTimer(String convId, String timerValue) async {
    _disappearingTimers[convId] = timerValue;
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('disappearing_timers_v1', jsonEncode(_disappearingTimers));
    } catch (_) {}

    int? durationSeconds;
    if (timerValue == '24h') {
      durationSeconds = 86400;
    } else if (timerValue == '7d') {
      durationSeconds = 604800;
    } else if (timerValue == '90d') {
      durationSeconds = 7776000;
    } else {
      durationSeconds = 0;
    }

    try {
      await apiClient.put(
        '/api/conversations/$convId/disappearing-timer',
        data: {
          'durationSeconds': durationSeconds,
          'timerValue': timerValue,
        },
      );
    } catch (e) {
      debugPrint('[ChatNotifier] setDisappearingTimer API error: $e');
    }

    // Insert local system message
    final systemMsg = ChatMessage(
      id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
      clientMessageId: 'sys_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: convId,
      senderId: 'system',
      type: ChatMessageType.text,
      text: timerValue == 'off'
          ? 'You turned off disappearing messages.'
          : 'You set disappearing messages to $timerValue.',
      createdAt: DateTime.now(),
    );
    final list = _messagesByConv[convId] ?? [];
    list.insert(0, systemMsg);
    _messagesByConv[convId] = list;

    notifyListeners();
  }

  /// Set global default timer applied to all new conversations.
  Future<void> setGlobalDisappearingTimer(String timerValue) async {
    _globalDisappearingTimer = timerValue;
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('global_disappearing_timer', timerValue);
    } catch (_) {}
    notifyListeners();
  }

  /// Resets in-memory conversation list and message cache.
  /// Called when user skips restore or logs out.
  void clearConversations() {
    _conversations.clear();
    _messagesByConv.clear();
    _activeConversationId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _expiryWatcherTimer?.cancel();
    super.dispose();
  }
}
