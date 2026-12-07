import 'dart:typed_data';

import '../../../core/api/api_client.dart';
import '../../../core/api/json_utils.dart';
import '../models/profile.dart';

abstract class ProfileService {
  /// GET /api/profile/
  Future<UserProfile> getMyProfile();

  /// PATCH /api/profile/edit/
  Future<UserProfile> updateProfile({
    required String firstName,
    required String username,
    required String name,
    Uint8List? photoBytes,
    String? photoFilename,
    bool clearPhoto = false,
  });

  /// DELETE /api/profile/delete/
  Future<void> deleteAccount();

  /// GET /api/users/{username}/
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
    return UserProfile.fromJson(asMap(data));
  }

  @override
  Future<UserProfile> updateProfile({
    required String firstName,
    required String username,
    required String name,
    Uint8List? photoBytes,
    String? photoFilename,
    bool clearPhoto = false,
  }) async {
    final cleanFirst = firstName.trim();
    final cleanUsername = username.trim();
    final cleanName = name.trim();

    dynamic data;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      final safeName = (photoFilename ?? '').trim().isNotEmpty
          ? photoFilename!.trim()
          : 'avatar.jpg';
      data = await _client.multipartBytes(
        '/api/profile/edit/',
        method: 'PATCH',
        fields: {
          'first_name': cleanFirst,
          'username': cleanUsername,
          'name': cleanName,
          if (clearPhoto) 'clear_photo': 'true',
        },
        photoBytes: photoBytes,
        filename: safeName,
      );
    } else {
      data = await _client.patch(
        '/api/profile/edit/',
        body: {
          'first_name': cleanFirst,
          'username': cleanUsername,
          'name': cleanName,
          if (clearPhoto) 'clear_photo': true,
        },
      );
    }

    return UserProfile.fromJson(asMap(data));
  }

  @override
  Future<void> deleteAccount() async {
    await _client.delete('/api/profile/delete/');
  }

  @override
  Future<PublicProfileSummary> getPublicProfile(String username) async {
    final cleanUsername = username.trim();
    final data = await _client.get('/api/users/$cleanUsername/');
    return PublicProfileSummary.fromJson(asMap(data));
  }

  @override
  Future<List<PublicProfileSummary>> searchUsers(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    final data = await _client.get(
      '/api/profile/search/',
      query: {'q': trimmed},
    );
    final map = asMap(data);
    final rawUsers = map['users'];
    return asList(rawUsers)
        .map((item) => PublicProfileSummary.fromJson(asMap(item)))
        .toList();
  }
}
