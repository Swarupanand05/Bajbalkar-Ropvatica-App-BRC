import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/signalr_client.dart';
import '../constants/api_endpoints.dart';
import 'local_storage.dart';

class SignalRService {
  final LocalStorage storage;
  HubConnection? _hubConnection;

  // Callbacks for UI & outbox updates
  Function(Map<String, dynamic> message)? onMessageReceived;
  Function(String messageId, DateTime deliveredAt)? onMessageDelivered;
  Function(String convId, String userId, DateTime readAt)? onMessageRead;
  Function(Map<String, dynamic> message)? onMessageEdited;
  Function(String messageId, String deleteFor)? onMessageDeleted;
  Function(String messageId, List<dynamic> reactions)? onReactionUpdated;
  Function(String convId, String userId)? onTypingStarted;
  Function(String convId, String userId)? onTypingStopped;
  Function(Map<String, dynamic> callSignal)? onIncomingCall;
  Function(String callId, String answerSdp)? onCallAnswered;
  Function(String callId, String senderId, String candidate)? onIceCandidateReceived;
  Function(String callId, String endReason, int duration)? onCallEnded;
  Function(String callId, String reason)? onCallDeclined;
  Function(bool isConnected)? onConnectionStateChanged;

  /// Called when a contact's online/offline state changes in real-time.
  /// [userId] is the contact, [isOnline] is their new state,
  /// [lastSeenAt] is non-null when they just went offline.
  Function(String userId, bool isOnline, DateTime? lastSeenAt)? onPresenceUpdated;

  /// Called when a new participant is added to a group in real-time.
  /// [groupId] is the group, [userId] the new member, [role] their initial role.
  Function(String groupId, String userId, String role)? onGroupParticipantAdded;

  /// Called when a participant is removed from a group in real-time.
  /// [groupId] is the group, [userId] the removed member.
  Function(String groupId, String userId)? onGroupParticipantRemoved;

  /// Called when a participant's role is updated in real-time.
  Function(String groupId, String userId, String role)? onGroupParticipantRoleUpdated;

  /// Called when a group's settings or details are updated in real-time.
  Function(String groupId, Map<String, dynamic> groupDetails)? onGroupUpdated;

  /// Called when a group is deleted or disbanded in real-time.
  Function(String groupId)? onGroupDeleted;

  /// Called when a conversation's disappearing messages timer is changed in real-time.
  Function(String conversationId, String timerValue, int? durationSeconds, String updatedByUserId)? onDisappearingTimerUpdated;

  /// Called when a message's kept/bookmark status changes in real-time.
  Function(String messageId, bool isKept)? onMessageKept;

  /// Called when a view-once media message is opened and burned in real-time.
  Function(String messageId, String openedByUserId)? onViewOnceOpened;

  SignalRService(this.storage);

  Future<void> connect() async {
    final token = storage.accessToken;
    if (token == null || token.isEmpty) return;

    final url = ApiEndpoints.hubUrl;

    _hubConnection = HubConnectionBuilder()
        .withUrl(
          '$url?access_token=$token',
          options: HttpConnectionOptions(
            accessTokenFactory: () async => storage.accessToken ?? '',
            requestTimeout: 15000,
          ),
        )
        .withAutomaticReconnect(
          retryDelays: [
            0,
            2000 + (DateTime.now().millisecond % 1000),
            5000 + (DateTime.now().millisecond % 2000),
            10000 + (DateTime.now().millisecond % 3000),
            30000,
          ],
        )
        .build();

    _registerHandlers();

    _hubConnection?.onreconnecting(({error}) {
      debugPrint('SignalR reconnecting... $error');
      onConnectionStateChanged?.call(false);
    });

    _hubConnection?.onreconnected(({connectionId}) {
      debugPrint('SignalR reconnected: $connectionId');
      onConnectionStateChanged?.call(true);
    });

    _hubConnection?.onclose(({error}) {
      debugPrint('SignalR closed: $error');
      onConnectionStateChanged?.call(false);
    });

    try {
      await _hubConnection?.start();
      debugPrint('SignalR Hub Connected: ${_hubConnection?.connectionId}');
      onConnectionStateChanged?.call(true);
    } catch (e) {
      debugPrint('SignalR connection error: $e');
      onConnectionStateChanged?.call(false);
    }
  }

  void _registerHandlers() {
    _hubConnection?.on('ReceiveMessage', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = arguments[0] is Map ? Map<String, dynamic>.from(arguments[0] as Map) : <String, dynamic>{};
        onMessageReceived?.call(data);
      }
    });

    _hubConnection?.on('MessageDelivered', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        final msgId = arguments[0].toString();
        final deliveredAt = DateTime.tryParse(arguments[1].toString()) ?? DateTime.now();
        onMessageDelivered?.call(msgId, deliveredAt);
      }
    });

    _hubConnection?.on('MessageRead', (arguments) {
      if (arguments != null && arguments.length >= 3) {
        final convId = arguments[0].toString();
        final userId = arguments[1].toString();
        final readAt = DateTime.tryParse(arguments[2].toString()) ?? DateTime.now();
        onMessageRead?.call(convId, userId, readAt);
      }
    });

    _hubConnection?.on('MessageEdited', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = arguments[0] is Map ? Map<String, dynamic>.from(arguments[0] as Map) : <String, dynamic>{};
        onMessageEdited?.call(data);
      }
    });

    _hubConnection?.on('MessageDeleted', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        final msgId = arguments[0].toString();
        final deleteFor = arguments[1].toString();
        onMessageDeleted?.call(msgId, deleteFor);
      }
    });

    _hubConnection?.on('ReactionUpdated', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        final msgId = arguments[0].toString();
        final reactions = arguments[1] as List<dynamic>;
        onReactionUpdated?.call(msgId, reactions);
      }
    });

    _hubConnection?.on('IncomingCall', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = arguments[0] is Map ? Map<String, dynamic>.from(arguments[0] as Map) : <String, dynamic>{};
        onIncomingCall?.call(data);
      }
    });

    _hubConnection?.on('CallAnswered', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        onCallAnswered?.call(arguments[0].toString(), arguments[1].toString());
      }
    });

    _hubConnection?.on('IceCandidateReceived', (arguments) {
      if (arguments != null && arguments.length >= 3) {
        onIceCandidateReceived?.call(
          arguments[0].toString(),
          arguments[1].toString(),
          arguments[2].toString(),
        );
      }
    });

    _hubConnection?.on('CallEnded', (arguments) {
      if (arguments != null && arguments.length >= 3) {
        onCallEnded?.call(
          arguments[0].toString(),
          arguments[1].toString(),
          int.tryParse(arguments[2].toString()) ?? 0,
        );
      }
    });

    _hubConnection?.on('CallDeclined', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        onCallDeclined?.call(arguments[0].toString(), arguments[1].toString());
      }
    });

    _hubConnection?.on('TypingStarted', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        onTypingStarted?.call(arguments[0].toString(), arguments[1].toString());
      }
    });

    _hubConnection?.on('TypingStopped', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        onTypingStopped?.call(arguments[0].toString(), arguments[1].toString());
      }
    });

    // Real-time presence: server sends {userId, isOnline, lastSeenAt?}
    _hubConnection?.on('PresenceUpdated', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = arguments[0] is Map
            ? Map<String, dynamic>.from(arguments[0] as Map)
            : <String, dynamic>{};
        final userId = data['userId']?.toString() ?? '';
        final isOnline = data['isOnline'] == true;
        final lastSeenAt = data['lastSeenAt'] != null
            ? DateTime.tryParse(data['lastSeenAt'].toString())
            : null;
        if (userId.isNotEmpty) {
          onPresenceUpdated?.call(userId, isOnline, lastSeenAt);
        }
      }
    });

    // Real-time group membership: server sends {groupId, userId, role} or (groupId, userId, role)
    _hubConnection?.on('GroupParticipantAdded', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String groupId = '';
        String userId = '';
        String role = 'Member';
        if (arguments[0] is Map) {
          final data = Map<String, dynamic>.from(arguments[0] as Map);
          groupId = data['groupId']?.toString() ?? '';
          userId = data['userId']?.toString() ?? '';
          role = data['role']?.toString() ?? 'Member';
        } else if (arguments.length >= 3) {
          groupId = arguments[0]?.toString() ?? '';
          userId = arguments[1]?.toString() ?? '';
          role = arguments[2]?.toString() ?? 'Member';
        }
        if (groupId.isNotEmpty && userId.isNotEmpty) {
          onGroupParticipantAdded?.call(groupId, userId, role);
        }
      }
    });

    _hubConnection?.on('GroupParticipantRemoved', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String groupId = '';
        String userId = '';
        if (arguments[0] is Map) {
          final data = Map<String, dynamic>.from(arguments[0] as Map);
          groupId = data['groupId']?.toString() ?? '';
          userId = data['userId']?.toString() ?? '';
        } else if (arguments.length >= 2) {
          groupId = arguments[0]?.toString() ?? '';
          userId = arguments[1]?.toString() ?? '';
        }
        if (groupId.isNotEmpty && userId.isNotEmpty) {
          onGroupParticipantRemoved?.call(groupId, userId);
        }
      }
    });

    _hubConnection?.on('GroupParticipantRoleUpdated', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String groupId = '';
        String userId = '';
        String role = 'member';
        if (arguments[0] is Map) {
          final data = Map<String, dynamic>.from(arguments[0] as Map);
          groupId = data['groupId']?.toString() ?? '';
          userId = data['userId']?.toString() ?? '';
          role = data['role']?.toString() ?? 'member';
        } else if (arguments.length >= 3) {
          groupId = arguments[0]?.toString() ?? '';
          userId = arguments[1]?.toString() ?? '';
          role = arguments[2]?.toString() ?? 'member';
        }
        if (groupId.isNotEmpty && userId.isNotEmpty) {
          onGroupParticipantRoleUpdated?.call(groupId, userId, role);
        }
      }
    });

    _hubConnection?.on('GroupUpdated', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String groupId = '';
        Map<String, dynamic> details = {};
        if (arguments[0] is Map) {
          details = Map<String, dynamic>.from(arguments[0] as Map);
          groupId = details['id']?.toString() ?? (details['groupId']?.toString() ?? '');
        } else if (arguments.length >= 2) {
          groupId = arguments[0]?.toString() ?? '';
          if (arguments[1] is Map) {
            details = Map<String, dynamic>.from(arguments[1] as Map);
          }
        }
        if (groupId.isNotEmpty) {
          onGroupUpdated?.call(groupId, details);
        }
      }
    });

    _hubConnection?.on('GroupDeleted', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String groupId = '';
        if (arguments[0] is Map) {
          final data = Map<String, dynamic>.from(arguments[0] as Map);
          groupId = data['groupId']?.toString() ?? (data['id']?.toString() ?? '');
        } else {
          groupId = arguments[0]?.toString() ?? '';
        }
        if (groupId.isNotEmpty) {
          onGroupDeleted?.call(groupId);
        }
      }
    });

    _hubConnection?.on('DisappearingTimerUpdated', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String convId = arguments[0]?.toString() ?? '';
        String timerVal = arguments.length > 1 ? arguments[1]?.toString() ?? 'off' : 'off';
        int? durationSeconds = arguments.length > 2 ? int.tryParse(arguments[2]?.toString() ?? '') : null;
        String updatedBy = arguments.length > 3 ? arguments[3]?.toString() ?? '' : '';
        if (convId.isNotEmpty) {
          onDisappearingTimerUpdated?.call(convId, timerVal, durationSeconds, updatedBy);
        }
      }
    });

    _hubConnection?.on('MessageKept', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        final messageId = arguments[0]?.toString() ?? '';
        final isKept = arguments[1] == true || arguments[1]?.toString() == 'true';
        if (messageId.isNotEmpty) {
          onMessageKept?.call(messageId, isKept);
        }
      }
    });

    _hubConnection?.on('ViewOnceOpened', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        final messageId = arguments[0]?.toString() ?? '';
        final openedBy = arguments[1]?.toString() ?? '';
        if (messageId.isNotEmpty) {
          onViewOnceOpened?.call(messageId, openedBy);
        }
      }
    });
  }

  bool get isConnected => _hubConnection?.state == HubConnectionState.Connected;

  Future<void> joinConversation(String convId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('JoinConversation', args: [convId]);
    } catch (e) {
      debugPrint('SignalR joinConversation error: $e');
    }
  }

  Future<void> leaveConversation(String convId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('LeaveConversation', args: [convId]);
    } catch (e) {
      debugPrint('SignalR leaveConversation error: $e');
    }
  }

  Future<void> startTyping(String convId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('StartTyping', args: [convId]);
    } catch (e) {
      debugPrint('SignalR startTyping error: $e');
    }
  }

  Future<void> stopTyping(String convId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('StopTyping', args: [convId]);
    } catch (e) {
      debugPrint('SignalR stopTyping error: $e');
    }
  }

  Future<void> markDelivered(String messageId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('MarkDelivered', args: [messageId]);
    } catch (e) {
      debugPrint('SignalR markDelivered error: $e');
    }
  }

  Future<void> markRead(String conversationId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('MarkRead', args: [conversationId]);
    } catch (e) {
      debugPrint('SignalR markRead error: $e');
    }
  }

  Future<void> editMessage(String messageId, String newContent) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('EditMessage', args: [messageId, newContent]);
    } catch (e) {
      debugPrint('SignalR editMessage error: $e');
    }
  }

  Future<void> deleteMessage(String messageId, {bool deleteForEveryone = false}) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('DeleteMessage', args: [messageId, deleteForEveryone ? 'everyone' : 'me']);
    } catch (e) {
      debugPrint('SignalR deleteMessage error: $e');
    }
  }

  Future<void> sendReaction(String messageId, String emoji) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('React', args: [messageId, emoji]);
    } catch (e) {
      debugPrint('SignalR sendReaction error: $e');
    }
  }

  Future<void> sendIceCandidate({
    required String callId,
    required String targetUserId,
    required String candidate,
  }) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('SendIceCandidate', args: [
        {
          'callId': callId,
          'targetUserId': targetUserId,
          'candidate': candidate,
        }
      ]);
    } catch (e) {
      debugPrint('SignalR sendIceCandidate error: $e');
    }
  }

  Future<dynamic> sendMessage(Map<String, dynamic> request) async {
    if (!isConnected) return null;
    try {
      return await _hubConnection?.invoke('SendMessage', args: [request]);
    } catch (e) {
      debugPrint('SignalR sendMessage error: $e');
      return null;
    }
  }

  Future<void> disconnect() async {
    try {
      await _hubConnection?.stop();
      onConnectionStateChanged?.call(false);
    } catch (_) {}
  }
}
