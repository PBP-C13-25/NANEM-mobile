import '../../../core/config.dart';

String resolveProfilePhotoUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('data:image/')) return trimmed;

  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    // Android memblokir http; naikkan ke https kalau host-nya server kita.
    final uri = Uri.tryParse(trimmed);
    final base = Uri.tryParse(Config.baseUrl);
    if (uri != null &&
        base != null &&
        uri.scheme == 'http' &&
        base.scheme == 'https' &&
        uri.host == base.host) {
      return uri.replace(scheme: 'https').toString();
    }
    return trimmed;
  }

  final base = Config.baseUrl.endsWith('/')
      ? Config.baseUrl.substring(0, Config.baseUrl.length - 1)
      : Config.baseUrl;
  final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '$base$path';
}

String _extractPhotoField(Map<String, dynamic> json) {
  for (final key in const [
    'photo',
    'photo_url',
    'avatar',
    'avatar_url',
    'profile_photo',
    'image',
  ]) {
    final value = json[key];
    if (value != null) {
      final str = value.toString().trim();
      if (str.isNotEmpty && str.toLowerCase() != 'null') {
        return resolveProfilePhotoUrl(str);
      }
    }
  }
  return '';
}

class UserProfileCollection {
  const UserProfileCollection({
    required this.id,
    required this.title,
    this.photo = '',
    this.createdAt = '',
  });

  final int id;
  final String title;
  final String photo;
  final String createdAt;

  factory UserProfileCollection.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return UserProfileCollection(
      id: parsedId,
      title: (json['title'] ?? '').toString(),
      photo: _extractPhotoField(json),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.username,
    this.firstName = '',
    this.email = '',
    this.name = '',
    this.photo = '',
    this.isStaff = false,
    this.collections = const [],
  });

  final String username;
  final String firstName;
  final String email;
  final String name;
  final String photo;
  final bool isStaff;
  final List<UserProfileCollection> collections;

  String get displayName {
    final cleanFirst = firstName.trim();
    if (cleanFirst.isNotEmpty) return cleanFirst;
    final cleanName = name.trim();
    if (cleanName.isNotEmpty) return cleanName;
    return username;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawUsername = (json['username'] ?? '').toString().trim();
    final rawFirst = (json['first_name'] ?? '').toString();
    final rawEmail = (json['email'] ?? '').toString();
    final rawName = (json['name'] ?? '').toString();
    final rawPhoto = _extractPhotoField(json);

    final rawCollections = json['collections'];
    final parsedCollections = rawCollections is List
        ? rawCollections
              .whereType()
              .map(
                (item) => UserProfileCollection.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <UserProfileCollection>[];

    return UserProfile(
      username: rawUsername,
      firstName: rawFirst,
      email: rawEmail,
      name: rawName,
      photo: rawPhoto,
      isStaff: (json['is_staff'] ?? false) == true,
      collections: parsedCollections,
    );
  }

  UserProfile copyWith({
    String? username,
    String? firstName,
    String? email,
    String? name,
    String? photo,
    bool? isStaff,
    List<UserProfileCollection>? collections,
  }) {
    return UserProfile(
      username: username ?? this.username,
      firstName: firstName ?? this.firstName,
      email: email ?? this.email,
      name: name ?? this.name,
      photo: photo ?? this.photo,
      isStaff: isStaff ?? this.isStaff,
      collections: collections ?? this.collections,
    );
  }
}

class PublicProfileSummary {
  const PublicProfileSummary({
    required this.username,
    this.firstName = '',
    this.name = '',
    this.initial = '',
    this.photo = '',
    this.collections = const [],
  });

  final String username;
  final String firstName;
  final String name;
  final String initial;
  final String photo;
  final List<UserProfileCollection> collections;

  String get displayName {
    final cleanFirst = firstName.trim();
    if (cleanFirst.isNotEmpty) return cleanFirst;
    final cleanName = name.trim();
    if (cleanName.isNotEmpty) return cleanName;
    return username;
  }

  String get avatarInitial {
    final cleanInitial = initial.trim();
    if (cleanInitial.isNotEmpty) return cleanInitial;
    final source = displayName.isNotEmpty ? displayName : username;
    return source.isEmpty ? '?' : source[0].toUpperCase();
  }

  factory PublicProfileSummary.fromJson(Map<String, dynamic> json) {
    final rawCollections = json['collections'];
    final parsedCollections = rawCollections is List
        ? rawCollections
              .whereType()
              .map(
                (item) => UserProfileCollection.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <UserProfileCollection>[];

    return PublicProfileSummary(
      username: (json['username'] ?? '').toString().trim(),
      firstName: (json['first_name'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      initial: (json['initial'] ?? '').toString(),
      photo: _extractPhotoField(json),
      collections: parsedCollections,
    );
  }
}
