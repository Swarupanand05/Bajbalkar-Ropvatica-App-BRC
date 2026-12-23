import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ── Status Privacy ────────────────────────────────────────────────────────────

enum StatusPrivacy { myContacts, myContactsExcept, onlyShareWith }

extension StatusPrivacyExt on StatusPrivacy {
  String get key {
    switch (this) {
      case StatusPrivacy.myContacts: return 'myContacts';
      case StatusPrivacy.myContactsExcept: return 'myContactsExcept';
      case StatusPrivacy.onlyShareWith: return 'onlyShareWith';
    }
  }

  String label({bool isMr = false}) {
    switch (this) {
      case StatusPrivacy.myContacts:
        return isMr ? 'माझे संपर्क' : 'My contacts';
      case StatusPrivacy.myContactsExcept:
        return isMr ? 'यांच्या व्यतिरिक्त सर्व…' : 'My contacts except…';
      case StatusPrivacy.onlyShareWith:
        return isMr ? 'फक्त यांच्यासोबत…' : 'Only share with…';
    }
  }

  static StatusPrivacy fromKey(String? key) {
    switch (key) {
      case 'myContactsExcept': return StatusPrivacy.myContactsExcept;
      case 'onlyShareWith': return StatusPrivacy.onlyShareWith;
      default: return StatusPrivacy.myContacts;
    }
  }
}

// ── Agricultural Action Chips ─────────────────────────────────────────────────

enum StatusActionChipType { graftingInquiry, callAgronomist, nurseryDirections, requestAdvisory }

extension StatusActionChipTypeExt on StatusActionChipType {
  String get key {
    switch (this) {
      case StatusActionChipType.graftingInquiry: return 'graftingInquiry';
      case StatusActionChipType.callAgronomist: return 'callAgronomist';
      case StatusActionChipType.nurseryDirections: return 'nurseryDirections';
      case StatusActionChipType.requestAdvisory: return 'requestAdvisory';
    }
  }

  String emoji() {
    switch (this) {
      case StatusActionChipType.graftingInquiry: return '🌱';
      case StatusActionChipType.callAgronomist: return '📞';
      case StatusActionChipType.nurseryDirections: return '📍';
      case StatusActionChipType.requestAdvisory: return '🌿';
    }
  }

  String label({bool isMr = false}) {
    switch (this) {
      case StatusActionChipType.graftingInquiry:
        return isMr ? 'कलम चौकशी करा' : 'Inquire Grafting';
      case StatusActionChipType.callAgronomist:
        return isMr ? 'कृषी सल्लागाराला कॉल करा' : 'Call Agronomist';
      case StatusActionChipType.nurseryDirections:
        return isMr ? 'रोपवाटिका दिशा' : 'Nursery Directions';
      case StatusActionChipType.requestAdvisory:
        return isMr ? 'सल्ला मागवा' : 'Request Advisory';
    }
  }

  static StatusActionChipType fromKey(String? key) {
    switch (key) {
      case 'callAgronomist': return StatusActionChipType.callAgronomist;
      case 'nurseryDirections': return StatusActionChipType.nurseryDirections;
      case 'requestAdvisory': return StatusActionChipType.requestAdvisory;
      case 'graftingInquiry':
      case 'preOrderGrafting': // backward compatibility for existing status items
      default: return StatusActionChipType.graftingInquiry;
    }
  }
}

class StatusActionChip {
  final StatusActionChipType type;
  final String? payload; // phone number for callAgronomist, coordinates for nursery, etc.

  const StatusActionChip({ required this.type, this.payload });

  factory StatusActionChip.fromJson(Map<String, dynamic> json) {
    return StatusActionChip(
      type: StatusActionChipTypeExt.fromKey(json['type']?.toString()),
      payload: json['payload']?.toString(),
    );
  }

  String label({bool isMr = false}) => type.label(isMr: isMr);
  String get key => type.key;

  Map<String, dynamic> toJson() => {
    'type': type.key,
    if (payload != null) 'payload': payload,
  };
}


class StatusViewer {
  final String userId;
  final String userName;
  final String? userAvatarKey;
  final DateTime viewedAt;

  StatusViewer({
    required this.userId,
    required this.userName,
    this.userAvatarKey,
    required this.viewedAt,
  });

  factory StatusViewer.fromJson(Map<String, dynamic> json) {
    return StatusViewer(
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? 'User',
      userAvatarKey: json['userAvatarKey']?.toString(),
      viewedAt: json['viewedAt'] != null
          ? DateTime.tryParse(json['viewedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'userAvatarKey': userAvatarKey,
        'viewedAt': viewedAt.toIso8601String(),
      };
}

class StatusStory {
  final String id;
  final String statusType; // "image" | "video" | "text"
  final String? mediaStorageKey;
  final String? mediaUrl;
  final String? localPath;
  final String? caption;
  final String? textContent;
  final Color backgroundColor;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int viewCount;
  final bool viewedByMe;
  final List<StatusViewer> viewers;
  final bool isUploading;
  final StatusPrivacy privacy;
  final List<String> privacyExcludeIds; // used when privacy == myContactsExcept
  final List<String> privacyIncludeIds; // used when privacy == onlyShareWith
  final List<StatusActionChip> actionChips;

  StatusStory({
    required this.id,
    required this.statusType,
    this.mediaStorageKey,
    this.mediaUrl,
    this.localPath,
    this.caption,
    this.textContent,
    this.backgroundColor = const Color(0xFF008069),
    required this.createdAt,
    required this.expiresAt,
    this.viewCount = 0,
    this.viewedByMe = false,
    this.viewers = const [],
    this.isUploading = false,
    this.privacy = StatusPrivacy.myContacts,
    this.privacyExcludeIds = const [],
    this.privacyIncludeIds = const [],
    this.actionChips = const [],
  });

  bool get isVideo => statusType == 'video';
  bool get isImage => statusType == 'image';
  bool get isText => statusType == 'text';

  File? get localFile =>
      (localPath != null && localPath!.isNotEmpty && File(localPath!).existsSync())
          ? File(localPath!)
          : null;

  String? get localFilePath => localPath;
  String get formattedTime => DateFormat('hh:mm a').format(createdAt);

  String get displayText =>
      textContent ?? caption ?? '';

  factory StatusStory.fromJson(Map<String, dynamic> json) {
    Color bgColor = const Color(0xFF008069);
    if (json['backgroundColor'] != null) {
      try {
        final hex = json['backgroundColor'].toString().replaceAll('#', '');
        bgColor = Color(int.parse('FF$hex', radix: 16));
      } catch (_) {}
    }

    final createdAt = json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
        : DateTime.now();

    final expiresAt = json['expiresAt'] != null
        ? DateTime.tryParse(json['expiresAt'].toString()) ?? createdAt.add(const Duration(hours: 24))
        : createdAt.add(const Duration(hours: 24));

    final viewersRaw = json['viewers'] as List? ?? [];
    final viewersList = viewersRaw
        .map((v) => v is Map<String, dynamic> ? StatusViewer.fromJson(v) : null)
        .whereType<StatusViewer>()
        .toList();

    final chipRaw = json['actionChips'] as List? ?? [];
    final chipList = chipRaw
        .map((c) => c is Map<String, dynamic> ? StatusActionChip.fromJson(c) : null)
        .whereType<StatusActionChip>()
        .toList();

    return StatusStory(
      id: json['id']?.toString() ?? '',
      statusType: json['statusType']?.toString().toLowerCase() ?? 'text',
      mediaStorageKey: json['mediaStorageKey']?.toString(),
      mediaUrl: json['mediaUrl']?.toString(),
      localPath: json['localPath']?.toString(),
      caption: json['caption']?.toString(),
      textContent: json['textContent']?.toString(),
      backgroundColor: bgColor,
      createdAt: createdAt,
      expiresAt: expiresAt,
      viewCount: (json['viewCount'] as num?)?.toInt() ?? viewersList.length,
      viewedByMe: json['viewedByMe'] == true,
      viewers: viewersList,
      isUploading: json['isUploading'] == true,
      privacy: StatusPrivacyExt.fromKey(json['privacy']?.toString()),
      privacyExcludeIds: (json['privacyExcludeIds'] as List?)?.map((e) => e.toString()).toList() ?? [],
      privacyIncludeIds: (json['privacyIncludeIds'] as List?)?.map((e) => e.toString()).toList() ?? [],
      actionChips: chipList,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'statusType': statusType,
        'mediaStorageKey': mediaStorageKey,
        'mediaUrl': mediaUrl,
        'localPath': localPath,
        'caption': caption,
        'textContent': textContent,
        'backgroundColor': '#${backgroundColor.value.toRadixString(16).padLeft(8, '0').substring(2)}',
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'viewCount': viewCount,
        'viewedByMe': viewedByMe,
        'viewers': viewers.map((v) => v.toJson()).toList(),
        'isUploading': isUploading,
        'privacy': privacy.key,
        'privacyExcludeIds': privacyExcludeIds,
        'privacyIncludeIds': privacyIncludeIds,
        'actionChips': actionChips.map((c) => c.toJson()).toList(),
      };

  StatusStory copyWith({
    String? id,
    String? statusType,
    String? mediaStorageKey,
    String? mediaUrl,
    String? localPath,
    String? caption,
    String? textContent,
    Color? backgroundColor,
    DateTime? createdAt,
    DateTime? expiresAt,
    int? viewCount,
    bool? viewedByMe,
    List<StatusViewer>? viewers,
    bool? isUploading,
    StatusPrivacy? privacy,
    List<String>? privacyExcludeIds,
    List<String>? privacyIncludeIds,
    List<StatusActionChip>? actionChips,
  }) {
    return StatusStory(
      id: id ?? this.id,
      statusType: statusType ?? this.statusType,
      mediaStorageKey: mediaStorageKey ?? this.mediaStorageKey,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      localPath: localPath ?? this.localPath,
      caption: caption ?? this.caption,
      textContent: textContent ?? this.textContent,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      viewCount: viewCount ?? this.viewCount,
      viewedByMe: viewedByMe ?? this.viewedByMe,
      viewers: viewers ?? this.viewers,
      isUploading: isUploading ?? this.isUploading,
      privacy: privacy ?? this.privacy,
      privacyExcludeIds: privacyExcludeIds ?? this.privacyExcludeIds,
      privacyIncludeIds: privacyIncludeIds ?? this.privacyIncludeIds,
      actionChips: actionChips ?? this.actionChips,
    );
  }
}

class UserStatusGroup {
  final String userId;
  final String userName;
  final String? userAvatarKey;
  final List<StatusStory> stories;
  final bool allViewed;

  UserStatusGroup({
    required this.userId,
    required this.userName,
    this.userAvatarKey,
    required this.stories,
    this.allViewed = false,
  });

  bool get hasActiveStories => stories.isNotEmpty;
  List<StatusStory> get activeStories => stories;
  StatusStory? get latestStory => stories.isNotEmpty ? stories.last : null;

  factory UserStatusGroup.fromJson(Map<String, dynamic> json) {
    final storiesRaw = json['stories'] as List? ?? [];
    final storiesList = storiesRaw
        .map((s) => s is Map<String, dynamic> ? StatusStory.fromJson(s) : null)
        .whereType<StatusStory>()
        .toList();

    return UserStatusGroup(
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? json['displayName']?.toString() ?? 'User',
      userAvatarKey: json['userAvatarKey']?.toString(),
      stories: storiesList,
      allViewed: json['allViewed'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'userAvatarKey': userAvatarKey,
        'stories': stories.map((s) => s.toJson()).toList(),
        'allViewed': allViewed,
      };

  UserStatusGroup copyWith({
    String? userId,
    String? userName,
    String? userAvatarKey,
    List<StatusStory>? stories,
    bool? allViewed,
  }) {
    return UserStatusGroup(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatarKey: userAvatarKey ?? this.userAvatarKey,
      stories: stories ?? this.stories,
      allViewed: allViewed ?? this.allViewed,
    );
  }
}
