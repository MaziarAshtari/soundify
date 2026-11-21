class User {
  const User({
    required this.id,
    required this.username,
    required this.email,
    this.displayName,
    this.avatarUrl,
    this.isVerified = false,
    this.createdAt,
  });

  final int id;
  final String username;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  final bool isVerified;
  final DateTime? createdAt;

  String get displayLabel {
    final name = displayName?.trim() ?? '';
    return name.isNotEmpty ? name : username;
  }

  String get initial {
    final label = displayLabel.trim();
    return label.isEmpty ? '?' : String.fromCharCode(label.runes.first).toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final created = json['created_at']?.toString();
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      displayName: json['display_name']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      isVerified: json['is_verified'] == true,
      createdAt: created == null ? null : DateTime.tryParse(created.replaceFirst(' ', 'T')),
    );
  }

  User copyWith({String? displayName, String? avatarUrl}) {
    return User(
      id: id,
      username: username,
      email: email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isVerified: isVerified,
      createdAt: createdAt,
    );
  }
}
