class UserProfile {
  final String id;
  final String phoneNumber;
  final String? fullName;
  final String? avatarKey;
  final String role;
  final String language;

  UserProfile({
    required this.id,
    required this.phoneNumber,
    this.fullName,
    this.avatarKey,
    required this.role,
    this.language = 'mr',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
      fullName: json['fullName'] ?? json['name'] ?? json['displayName'],
      avatarKey: json['avatarKey'],
      role: json['role']?.toString() ?? 'Customer',
      language: json['language']?.toString() ?? 'mr',
    );
  }
}
