class UserProfile {
  const UserProfile({
    required this.username,
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.bio = '',
    this.avatarUrl = '',
    this.isStaff = false,
  });

  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final String bio;
  final String avatarUrl;
  final bool isStaff;

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? username : combined;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final nestedUser = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawUsername = (json['username'] ?? nestedUser['username'] ?? '')
        .toString()
        .trim();
    final rawFirst = (json['first_name'] ?? nestedUser['first_name'] ?? '')
        .toString();
    final rawLast = (json['last_name'] ?? nestedUser['last_name'] ?? '')
        .toString();
    final rawEmail = (json['email'] ?? nestedUser['email'] ?? '').toString();
    final rawBio = (json['bio'] ?? '').toString();
    final rawAvatar =
        (json['photo_url'] ?? json['avatar_url'] ?? json['photo'] ?? '')
            .toString();

    return UserProfile(
      username: rawUsername,
      firstName: rawFirst,
      lastName: rawLast,
      email: rawEmail,
      bio: rawBio,
      avatarUrl: rawAvatar,
      isStaff: (json['is_staff'] ?? nestedUser['is_staff'] ?? false) == true,
    );
  }

  UserProfile copyWith({
    String? username,
    String? firstName,
    String? lastName,
    String? email,
    String? bio,
    String? avatarUrl,
    bool? isStaff,
  }) {
    return UserProfile(
      username: username ?? this.username,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isStaff: isStaff ?? this.isStaff,
    );
  }
}

class PublicProfileSummary {
  const PublicProfileSummary({
    required this.username,
    this.firstName = '',
    this.lastName = '',
    this.bio = '',
    this.avatarUrl = '',
  });

  final String username;
  final String firstName;
  final String lastName;
  final String bio;
  final String avatarUrl;

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? username : combined;
  }

  factory PublicProfileSummary.fromJson(Map<String, dynamic> json) {
    final nestedUser = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return PublicProfileSummary(
      username: (json['username'] ?? nestedUser['username'] ?? '')
          .toString()
          .trim(),
      firstName: (json['first_name'] ?? nestedUser['first_name'] ?? '')
          .toString(),
      lastName: (json['last_name'] ?? nestedUser['last_name'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      avatarUrl:
          (json['photo_url'] ?? json['avatar_url'] ?? json['photo'] ?? '')
              .toString(),
    );
  }
}
