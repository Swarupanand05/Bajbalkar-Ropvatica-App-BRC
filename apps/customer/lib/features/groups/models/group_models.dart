class GroupParticipant {
  final String userId;
  final String role; // owner | admin | member
  final DateTime joinedAt;
  final bool hasLeft;
  final bool isDeleted;
  final String? displayName;
  final String? phoneNumber;

  GroupParticipant({
    required this.userId,
    required this.role,
    required this.joinedAt,
    this.hasLeft = false,
    this.isDeleted = false,
    this.displayName,
    this.phoneNumber,
  });

  bool get isAdmin => role == 'admin' || role == 'owner';
  bool get isOwner => role == 'owner';

  factory GroupParticipant.fromJson(Map<String, dynamic> json) {
    return GroupParticipant(
      userId: json['userId'] ?? '',
      role: json['role'] ?? 'member',
      joinedAt: json['joinedAt'] != null ? DateTime.parse(json['joinedAt']) : DateTime.now(),
      hasLeft: json['leftAt'] != null,
      isDeleted: json['isDeleted'] == true,
      displayName: json['displayName'],
      phoneNumber: json['phoneNumber'],
    );
  }

  GroupParticipant copyWith({
    String? userId,
    String? role,
    DateTime? joinedAt,
    bool? hasLeft,
    bool? isDeleted,
    String? displayName,
    String? phoneNumber,
  }) {
    return GroupParticipant(
      userId: userId ?? this.userId,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      hasLeft: hasLeft ?? this.hasLeft,
      isDeleted: isDeleted ?? this.isDeleted,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
    );
  }
}

class GroupDetails {
  final String id;
  final String name;
  final String? description;
  final String? avatarKey;
  final List<GroupParticipant> participants;
  final DateTime createdAt;
  final String whoCanEditGroupInfo; // all | admins
  final String whoCanSendMessages; // all | admins
  final String whoCanAddMembers; // all | admins
  final String? inviteCode;
  final int? disappearingMessagesDuration;
  final String? createdBy;
  final bool isDisbanded;
  final String? rules;

  GroupDetails({
    required this.id,
    required this.name,
    this.description,
    this.avatarKey,
    required this.participants,
    required this.createdAt,
    this.whoCanEditGroupInfo = 'all',
    this.whoCanSendMessages = 'all',
    this.whoCanAddMembers = 'all',
    this.inviteCode,
    this.disappearingMessagesDuration,
    this.createdBy,
    this.isDisbanded = false,
    this.rules,
  });

  List<GroupParticipant> get activeParticipants =>
      participants.where((p) => !p.hasLeft && !p.isDeleted).toList();

  bool isUserAdmin(String userId) {
    final p = participants.firstWhere(
      (p) => p.userId == userId && !p.hasLeft && !p.isDeleted,
      orElse: () => GroupParticipant(userId: '', role: '', joinedAt: DateTime.now(), hasLeft: true),
    );
    return p.isAdmin;
  }

  bool isUserActive(String userId) {
    return participants.any((p) => p.userId == userId && !p.hasLeft && !p.isDeleted);
  }

  bool canUserSendMessages(String userId) {
    if (!isUserActive(userId)) return false;
    if (whoCanSendMessages == 'admins') {
      return isUserAdmin(userId);
    }
    return true;
  }

  bool canUserEditInfo(String userId) {
    if (!isUserActive(userId)) return false;
    if (whoCanEditGroupInfo == 'admins') {
      return isUserAdmin(userId);
    }
    return true;
  }

  factory GroupDetails.fromJson(Map<String, dynamic> json) {
    final meta = json['metadata'];
    final pList = (json['participants'] as List?) ?? [];

    return GroupDetails(
      id: json['id'] ?? '',
      name: meta?['name'] ?? (json['name'] ?? 'Group'),
      description: meta?['description'] ?? json['description'],
      avatarKey: meta?['avatarKey'] ?? json['avatarKey'],
      participants: pList.map((p) => GroupParticipant.fromJson(p)).toList(),
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
      whoCanEditGroupInfo: meta?['whoCanEditGroupInfo'] ?? 'all',
      whoCanSendMessages: meta?['whoCanSendMessages'] ?? 'all',
      whoCanAddMembers: meta?['whoCanAddMembers'] ?? 'all',
      inviteCode: meta?['inviteCode'],
      disappearingMessagesDuration: meta?['disappearingMessagesDuration'],
      createdBy: meta?['createdBy'],
      isDisbanded: meta?['isDisbanded'] == true,
      rules: meta?['rules'],
    );
  }

  GroupDetails copyWith({
    String? id,
    String? name,
    String? description,
    String? avatarKey,
    List<GroupParticipant>? participants,
    DateTime? createdAt,
    String? whoCanEditGroupInfo,
    String? whoCanSendMessages,
    String? whoCanAddMembers,
    String? inviteCode,
    int? disappearingMessagesDuration,
    String? createdBy,
    bool? isDisbanded,
    String? rules,
  }) {
    return GroupDetails(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      avatarKey: avatarKey ?? this.avatarKey,
      participants: participants ?? this.participants,
      createdAt: createdAt ?? this.createdAt,
      whoCanEditGroupInfo: whoCanEditGroupInfo ?? this.whoCanEditGroupInfo,
      whoCanSendMessages: whoCanSendMessages ?? this.whoCanSendMessages,
      whoCanAddMembers: whoCanAddMembers ?? this.whoCanAddMembers,
      inviteCode: inviteCode ?? this.inviteCode,
      disappearingMessagesDuration: disappearingMessagesDuration ?? this.disappearingMessagesDuration,
      createdBy: createdBy ?? this.createdBy,
      isDisbanded: isDisbanded ?? this.isDisbanded,
      rules: rules ?? this.rules,
    );
  }
}
