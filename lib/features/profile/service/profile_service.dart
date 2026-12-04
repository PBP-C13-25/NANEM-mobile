import '../../../core/api/api_client.dart';
import '../../../core/api/json_utils.dart';
import '../models/profile.dart';

abstract class ProfileService {
  /// GET /api/profile/
  Future<UserProfile> getMyProfile();

  /// PATCH /api/profile/ (atau multipart jika ada file foto lokal)
  Future<UserProfile> updateProfile({
    required String firstName,
    required String lastName,
    required String username,
    required String bio,
    String? photoPath,
  });

  /// DELETE /api/profile/
  Future<void> deleteAccount();

  /// GET /api/profile/`<username>`/
  Future<PublicProfileSummary> getPublicProfile(String username);

  /// GET /api/profile/search/?q=
  Future<List<PublicProfileSummary>> searchUsers(String query);
}

class HttpProfileService implements ProfileService {
  HttpProfileService(this._client);

  final ApiClient _client;

  @override
  Future<UserProfile> getMyProfile() async {
    final data = await _client.get('/api/profile/');
    final map = asMap(data);
    final profileMap = map['profile'] is Map ? asMap(map['profile']) : map;
    return UserProfile.fromJson(profileMap);
  }

  @override
  Future<UserProfile> updateProfile({
    required String firstName,
    required String lastName,
    required String username,
    required String bio,
    String? photoPath,
  }) async {
    dynamic data;
    if (photoPath != null && photoPath.trim().isNotEmpty) {
      data = await _client.multipart(
        '/api/profile/',
        method: 'PATCH',
        fields: {
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'username': username.trim(),
          'bio': bio.trim(),
        },
        photoPath: photoPath.trim(),
      );
    } else {
      data = await _client.patch(
        '/api/profile/',
        body: {
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'username': username.trim(),
          'bio': bio.trim(),
        },
      );
    }

    final map = asMap(data);
    final profileMap = map['profile'] is Map ? asMap(map['profile']) : map;
    return UserProfile.fromJson(profileMap);
  }

  @override
  Future<void> deleteAccount() async {
    await _client.delete('/api/profile/');
  }

  @override
  Future<PublicProfileSummary> getPublicProfile(String username) async {
    final cleanUsername = username.trim();
    final data = await _client.get('/api/profile/$cleanUsername/');
    final map = asMap(data);
    final profileMap = map['profile'] is Map ? asMap(map['profile']) : map;
    return PublicProfileSummary.fromJson(profileMap);
  }

  @override
  Future<List<PublicProfileSummary>> searchUsers(String query) async {
    final trimmed = query.trim();
    final data = await _client.get(
      '/api/profile/search/',
      query: trimmed.isEmpty ? null : {'q': trimmed},
    );

    if (data is List) {
      return data
          .map((item) => PublicProfileSummary.fromJson(asMap(item)))
          .toList();
    }

    final map = asMap(data);
    final rawList =
        map['results'] ?? map['users'] ?? map['profiles'] ?? const [];
    return asList(rawList)
        .map((item) => PublicProfileSummary.fromJson(asMap(item)))
        .toList();
  }
}
