enum ChatMessageType { text, image, audio, video, document, location, contact, prescription }

class ReplyReference {
  final String messageId;
  final String senderId;
  final String preview;
  final ChatMessageType messageType;

  ReplyReference({
    required this.messageId,
    required this.senderId,
    required this.preview,
    this.messageType = ChatMessageType.text,
  });

  factory ReplyReference.fromJson(Map<String, dynamic> json) {
    ChatMessageType type = ChatMessageType.text;
    if (json['messageType'] is int) {
      final idx = json['messageType'] as int;
      if (idx >= 0 && idx < ChatMessageType.values.length) {
        type = ChatMessageType.values[idx];
      }
    } else if (json['messageType'] is String) {
      final str = (json['messageType'] as String).toLowerCase();
      type = ChatMessageType.values.firstWhere(
        (e) => e.name.toLowerCase() == str,
        orElse: () => ChatMessageType.text,
      );
    }
    return ReplyReference(
      messageId: json['messageId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      preview: json['preview']?.toString() ?? '',
      messageType: type,
    );
  }

  Map<String, dynamic> toJson() => {
    'messageId': messageId,
    'senderId': senderId,
    'preview': preview,
    'messageType': messageType.index,
  };
}

class ChatMessage {
  final String id;
  final String clientMessageId;
  final String conversationId;
  final String senderId;
  final ChatMessageType type;
  final String? text;
  final String? mediaStorageKey;
  final String? mediaFileName;
  final String? mediaMimeType;
  final int? mediaSize;
  final int? audioDurationSeconds;
  final double? latitude;
  final double? longitude;
  final String? locationAddress;
  final String? contactName;
  final String? contactPhone;
  final ReplyReference? replyTo;
  final bool isStarred;
  final bool isEdited;
  final bool isDeleted;
  final bool isForwarded;
  final bool isViewOnce;
  final bool isOpened;
  final bool isKept;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final String deliveryStatus; // Pending, Sent, Delivered, Read
  final List<String> reactions;
  final DateTime createdAt;
  final DateTime? expiresAt;

  ChatMessage({
    required this.id,
    required this.clientMessageId,
    required this.conversationId,
    required this.senderId,
    required this.type,
    this.text,
    this.mediaStorageKey,
    this.mediaFileName,
    this.mediaMimeType,
    this.mediaSize,
    this.audioDurationSeconds,
    this.latitude,
    this.longitude,
    this.locationAddress,
    this.contactName,
    this.contactPhone,
    this.replyTo,
    this.isStarred = false,
    this.isEdited = false,
    this.isDeleted = false,
    this.isForwarded = false,
    this.isViewOnce = false,
    this.isOpened = false,
    this.isKept = false,
    this.deliveredAt,
    this.readAt,
    this.deliveryStatus = 'Sent',
    this.reactions = const [],
    required this.createdAt,
    this.expiresAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    ChatMessageType parseType(dynamic t) {
      if (t == 1 || t == 'Image') return ChatMessageType.image;
      if (t == 2 || t == 'Audio') return ChatMessageType.audio;
      if (t == 3 || t == 'Video') return ChatMessageType.video;
      if (t == 4 || t == 'Document') return ChatMessageType.document;
      if (t == 5 || t == 'Location') return ChatMessageType.location;
      if (t == 6 || t == 'Contact') return ChatMessageType.contact;
      if (t == 7 || t == 'Prescription' || t == 'prescription') return ChatMessageType.prescription;
      return ChatMessageType.text;
    }

    final media = json['media'];

    return ChatMessage(
      id: json['id'] ?? '',
      clientMessageId: json['clientMessageId'] ?? '',
      conversationId: json['conversationId'] ?? '',
      senderId: json['senderId'] ?? '',
      type: parseType(json['type']),
      text: json['text'],
      mediaStorageKey: media?['storageKey'] ?? json['mediaStorageKey'],
      mediaFileName: media?['fileName'] ?? json['mediaFileName'],
      mediaMimeType: media?['mimeType'] ?? json['mediaMimeType'],
      mediaSize: media?['size'] ?? json['mediaSize'],
      audioDurationSeconds: media?['durationSeconds'] ?? json['audioDurationSeconds'] ?? 5,
      latitude: json['latitude'] != null ? (json['latitude'] as num).toDouble() : null,
      longitude: json['longitude'] != null ? (json['longitude'] as num).toDouble() : null,
      locationAddress: json['locationAddress']?.toString(),
      contactName: json['contactName']?.toString(),
      contactPhone: json['contactPhone']?.toString(),
      replyTo: json['replyTo'] != null ? ReplyReference.fromJson(json['replyTo']) : null,
      isStarred: json['isStarred'] ?? false,
      isEdited: json['isEdited'] ?? false,
      isDeleted: json['isDeleted'] ?? false,
      isForwarded: json['isForwarded'] ?? false,
      isViewOnce: json['isViewOnce'] ?? (media?['isViewOnce'] ?? false),
      isOpened: json['isOpened'] ?? false,
      isKept: json['isKept'] ?? false,
      deliveredAt: json['deliveredAt'] != null ? DateTime.tryParse(json['deliveredAt']) : null,
      readAt: json['readAt'] != null ? DateTime.tryParse(json['readAt']) : null,
      deliveryStatus: json['deliveryStatus']?.toString() ?? 'Sent',
      reactions: (json['reactions'] as List?)
              ?.map((r) => (r is Map ? r['emoji']?.toString() : r?.toString()) ?? '')
              .where((s) => s.isNotEmpty)
              .toList() ??
          [],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt']) : null,
    );
  }

  // Sentinel object so copyWith callers can explicitly pass null to clear replyTo.
  static const Object _replyToSentinel = Object();

  ChatMessage copyWith({
    String? text,
    String? deliveryStatus,
    List<String>? reactions,
    bool? isStarred,
    bool? isEdited,
    bool? isDeleted,
    bool? isForwarded,
    bool? isViewOnce,
    bool? isOpened,
    bool? isKept,
    DateTime? deliveredAt,
    DateTime? readAt,
    DateTime? expiresAt,
    Object? replyTo = _replyToSentinel, // Pass null to explicitly clear
  }) {
    return ChatMessage(
      id: id,
      clientMessageId: clientMessageId,
      conversationId: conversationId,
      senderId: senderId,
      type: type,
      text: text ?? this.text,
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
      replyTo: identical(replyTo, _replyToSentinel) ? this.replyTo : replyTo as ReplyReference?,
      isStarred: isStarred ?? this.isStarred,
      isEdited: isEdited ?? this.isEdited,
      isDeleted: isDeleted ?? this.isDeleted,
      isForwarded: isForwarded ?? this.isForwarded,
      isViewOnce: isViewOnce ?? this.isViewOnce,
      isOpened: isOpened ?? this.isOpened,
      isKept: isKept ?? this.isKept,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      reactions: reactions ?? this.reactions,
      createdAt: createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}

class ConversationSummary {
  final String id;
  final String type; // Direct | Group | Broadcast
  final String title;
  final String? avatarKey;
  final String? lastMessageText;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final bool isOnline;

  final String? participantId;
  final String? participantPhone;

  ConversationSummary({
    required this.id,
    required this.type,
    required this.title,
    this.avatarKey,
    this.lastMessageText,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.isOnline = false,
    this.participantId,
    this.participantPhone,
  });

  ConversationSummary copyWith({
    String? id,
    String? type,
    String? title,
    String? avatarKey,
    String? lastMessageText,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? isOnline,
    String? participantId,
    String? participantPhone,
  }) {
    return ConversationSummary(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      avatarKey: avatarKey ?? this.avatarKey,
      lastMessageText: lastMessageText ?? this.lastMessageText,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline ?? this.isOnline,
      participantId: participantId ?? this.participantId,
      participantPhone: participantPhone ?? this.participantPhone,
    );
  }

  factory ConversationSummary.fromJson(Map<String, dynamic> json, String currentUserId) {
    final meta = json['metadata'];
    final participants = (json['participants'] as List?) ?? [];
    dynamic otherParticipant;
    for (final p in participants) {
      if (p is Map && p['userId'] != currentUserId) {
        otherParticipant = p;
        break;
      }
    }

    final rawId = otherParticipant?['userId']?.toString();
    final displayName = otherParticipant?['displayName']?.toString();
    final phone = otherParticipant?['phoneNumber']?.toString();
    String title;
    if (meta?['name'] != null) {
      title = meta!['name'];
    } else if (displayName != null && displayName.isNotEmpty) {
      title = displayName;
    } else if (rawId != null && RegExp(r'^\d{10,13}$').hasMatch(rawId)) {
      // Format as phone: +91 XXXXX XXXXX
      title = '+91 ${rawId.substring(0, 5)} ${rawId.substring(5)}';
    } else if (rawId != null && rawId.isNotEmpty) {
      // Use initials from first 2 chars of the id as last-resort
      title = rawId.length >= 2 ? rawId.substring(0, 2).toUpperCase() : rawId.toUpperCase();
    } else {
      title = 'Chat';
    }
    final lastMsg = json['lastMessage'];

    return ConversationSummary(
      id: json['id'] ?? '',
      type: json['type']?.toString() ?? 'Direct',
      title: title,
      avatarKey: meta?['avatarKey'],
      lastMessageText: lastMsg?['preview'],
      lastMessageTime: lastMsg?['sentAt'] != null ? DateTime.parse(lastMsg['sentAt']) : null,
      unreadCount: json['unreadCount'] ?? 0,
      participantId: rawId,
      participantPhone: phone ?? (rawId != null && RegExp(r'^\d{10,13}$').hasMatch(rawId) ? '+91$rawId' : null),
    );
  }
}
