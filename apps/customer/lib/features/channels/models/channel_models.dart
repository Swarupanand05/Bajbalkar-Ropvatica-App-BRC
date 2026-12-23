class ChannelPost {
  final String id;
  final String text;
  final String? mediaStorageKey;
  final DateTime publishedAt;

  ChannelPost({
    required this.id,
    required this.text,
    this.mediaStorageKey,
    required this.publishedAt,
  });

  factory ChannelPost.fromJson(Map<String, dynamic> json) {
    return ChannelPost(
      id: json['id'] ?? '',
      text: json['text'] ?? '',
      mediaStorageKey: json['mediaStorageKey'],
      publishedAt: json['publishedAt'] != null ? DateTime.parse(json['publishedAt']) : DateTime.now(),
    );
  }
}

class ChannelSummary {
  final String id;
  final String name;
  final String? description;
  final String category;
  final int subscriberCount;
  final bool isSubscribed;
  final String? avatarKey;

  ChannelSummary({
    required this.id,
    required this.name,
    this.description,
    required this.category,
    this.subscriberCount = 0,
    this.isSubscribed = false,
    this.avatarKey,
  });

  factory ChannelSummary.fromJson(Map<String, dynamic> json) {
    return ChannelSummary(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Channel',
      description: json['description'],
      category: json['category'] ?? 'General',
      subscriberCount: json['subscriberCount'] ?? 0,
      isSubscribed: json['isSubscribed'] ?? false,
      avatarKey: json['avatarKey'],
    );
  }

  ChannelSummary copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    int? subscriberCount,
    bool? isSubscribed,
    String? avatarKey,
  }) {
    return ChannelSummary(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      subscriberCount: subscriberCount ?? this.subscriberCount,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      avatarKey: avatarKey ?? this.avatarKey,
    );
  }
}
