import 'dart:convert';
import 'dart:typed_data';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/app_user.dart';
import '../../../core/mock/mock_session.dart';
import '../models/profile.dart';
import 'profile_service.dart';

class MockProfileService implements ProfileService {
  static final Map<String, UserProfile> _profiles = {
    'jihan': const UserProfile(
      username: 'jihan',
      firstName: 'Jihan Nabiilah',
      email: 'jihan@nanem.id',
      name: 'Jihan Nabiilah',
      isStaff: false,
      collections: [
        UserProfileCollection(
          id: 1,
          title: 'Koleksi Tanaman Indoor',
          createdAt: '2026-11-01',
        ),
      ],
    ),
    'admin': const UserProfile(
      username: 'admin',
      firstName: 'Admin NANEM',
      email: 'admin@nanem.id',
      name: 'Admin NANEM',
      isStaff: true,
      collections: [
        UserProfileCollection(
          id: 2,
          title: 'Katalog Panduan Dasar',
          createdAt: '2026-11-02',
        ),
      ],
    ),
    'hafidz': const UserProfile(
      username: 'hafidz',
      firstName: 'Hafidz Muazzam',
      email: 'hafidz@nanem.id',
      name: 'Hafidz Muazzam',
      isStaff: false,
      collections: [
        UserProfileCollection(
          id: 3,
          title: 'Kebun Balkon',
          createdAt: '2026-11-03',
        ),
        UserProfileCollection(
          id: 4,
          title: 'Tanaman Tahan Panas',
          createdAt: '2026-11-04',
        ),
      ],
    ),
  };

  @override
  Future<UserProfile> getMyProfile() async {
    await MockSession.delay();
    return _requireCurrentUser();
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
    await MockSession.delay();
    final sessionUser = _requireSessionUser();
    final current = _requireCurrentUser();
    final cleanUsername = username.trim();

    if (cleanUsername.isEmpty) {
      throw const ApiException(
        'Username wajib diisi.',
        statusCode: 400,
        fieldErrors: {
          'username': ['Username wajib diisi.'],
        },
      );
    }

    final duplicate = _profiles.entries.any(
      (entry) =>
          entry.value.username.toLowerCase() == cleanUsername.toLowerCase() &&
          entry.key.toLowerCase() != current.username.toLowerCase(),
    );
    if (duplicate) {
      throw const ApiException(
        'Username sudah digunakan.',
        statusCode: 400,
        fieldErrors: {
          'username': ['Username sudah digunakan.'],
        },
      );
    }

    final resolvedName = name.trim().isNotEmpty
        ? name.trim()
        : firstName.trim();
    final resolvedFirst = firstName.trim().isNotEmpty
        ? firstName.trim()
        : resolvedName;

    String nextPhoto = current.photo;
    if (clearPhoto) {
      nextPhoto = '';
    } else if (photoBytes != null && photoBytes.isNotEmpty) {
      nextPhoto = 'data:image/jpeg;base64,${base64Encode(photoBytes)}';
    }

    _profiles.remove(current.username);
    _profiles.remove(sessionUser.username);

    final updated = current.copyWith(
      username: cleanUsername,
      firstName: resolvedFirst,
      name: resolvedName,
      photo: nextPhoto,
      isStaff: sessionUser.isStaff || current.isStaff,
    );

    _profiles[cleanUsername] = updated;
    MockSession.user = AppUser(
      id: sessionUser.id,
      username: cleanUsername,
      firstName: updated.firstName.isEmpty ? cleanUsername : updated.firstName,
      isStaff: sessionUser.isStaff,
    );

    return updated;
  }

  @override
  Future<void> deleteAccount() async {
    await MockSession.delay();
    final sessionUser = _requireSessionUser();
    _profiles.remove(sessionUser.username);
    _profiles.removeWhere(
      (_, profile) =>
          profile.username.toLowerCase() == sessionUser.username.toLowerCase(),
    );
    MockSession.user = null;
  }

  @override
  Future<PublicProfileSummary> getPublicProfile(String username) async {
    await MockSession.delay();
    _requireSessionUser();
    final key = username.trim().toLowerCase();
    final match = _profiles.values
        .where((p) => p.username.toLowerCase() == key)
        .firstOrNull;
    if (match == null) {
      throw const ApiException('Pengguna tidak ditemukan.', statusCode: 404);
    }
    return PublicProfileSummary(
      username: match.username,
      firstName: match.firstName,
      name: match.name,
      photo: match.photo,
      collections: match.collections,
    );
  }

  @override
  Future<List<PublicProfileSummary>> searchUsers(String query) async {
    await MockSession.delay();
    _requireSessionUser();
    final keyword = query.trim().toLowerCase();
    if (keyword.isEmpty) {
      return const [];
    }
    return _profiles.values
        .where(
          (p) =>
              p.username.toLowerCase().contains(keyword) ||
              p.displayName.toLowerCase().contains(keyword) ||
              p.firstName.toLowerCase().contains(keyword),
        )
        .map(
          (p) => PublicProfileSummary(
            username: p.username,
            firstName: p.firstName,
            name: p.name,
            photo: p.photo,
            collections: p.collections,
          ),
        )
        .toList();
  }

  AppUser _requireSessionUser() {
    final sessionUser = MockSession.user;
    if (sessionUser == null) {
      throw const ApiException(
        'Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }
    return sessionUser;
  }

  UserProfile _requireCurrentUser() {
    final sessionUser = _requireSessionUser();
    return _profiles.putIfAbsent(
      sessionUser.username,
      () => UserProfile(
        username: sessionUser.username,
        firstName: sessionUser.firstName,
        name: sessionUser.firstName,
        isStaff: sessionUser.isStaff,
      ),
    );
  }
}
