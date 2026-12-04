import '../../../core/api/api_exception.dart';
import '../../../core/auth/app_user.dart';
import '../../../core/mock/mock_session.dart';
import '../models/profile.dart';
import 'profile_service.dart';

class MockProfileService implements ProfileService {
  static final Map<String, UserProfile> _profiles = {
    'jihan': const UserProfile(
      username: 'jihan',
      firstName: 'Jihan',
      lastName: 'Nabiilah',
      email: 'jihan@nanem.id',
      bio: 'Pengembang fondasi & rekomendasi NANEM.',
      isStaff: false,
    ),
    'admin': const UserProfile(
      username: 'admin',
      firstName: 'Admin',
      lastName: 'NANEM',
      email: 'admin@nanem.id',
      bio: 'Pengelola katalog tanaman dan panduan.',
      isStaff: true,
    ),
    'hafidz': const UserProfile(
      username: 'hafidz',
      firstName: 'Hafidz',
      lastName: 'Muazzam',
      email: 'hafidz@nanem.id',
      bio: 'PIC modul Profil NANEM.',
      isStaff: false,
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
    required String lastName,
    required String username,
    required String bio,
    String? photoPath,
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

    final cleanFirst = firstName.trim();
    final cleanLast = lastName.trim();
    final cleanBio = bio.trim();
    final cleanPhoto = (photoPath != null && photoPath.trim().isNotEmpty)
        ? photoPath.trim()
        : current.avatarUrl;

    _profiles.remove(current.username);
    _profiles.remove(sessionUser.username);

    final updated = current.copyWith(
      username: cleanUsername,
      firstName: cleanFirst,
      lastName: cleanLast,
      bio: cleanBio,
      avatarUrl: cleanPhoto,
      isStaff: sessionUser.isStaff || current.isStaff,
    );

    _profiles[cleanUsername] = updated;
    MockSession.user = AppUser(
      id: sessionUser.id,
      username: cleanUsername,
      firstName: cleanFirst.isEmpty ? cleanUsername : cleanFirst,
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
      lastName: match.lastName,
      bio: match.bio,
      avatarUrl: match.avatarUrl,
    );
  }

  @override
  Future<List<PublicProfileSummary>> searchUsers(String query) async {
    await MockSession.delay();
    _requireSessionUser();
    final keyword = query.trim().toLowerCase();
    return _profiles.values
        .where(
          (p) =>
              keyword.isEmpty ||
              p.username.toLowerCase().contains(keyword) ||
              p.fullName.toLowerCase().contains(keyword),
        )
        .map(
          (p) => PublicProfileSummary(
            username: p.username,
            firstName: p.firstName,
            lastName: p.lastName,
            bio: p.bio,
            avatarUrl: p.avatarUrl,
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
        isStaff: sessionUser.isStaff,
      ),
    );
  }
}
