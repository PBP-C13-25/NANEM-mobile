import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/json_utils.dart';
import '../../../core/auth/app_user.dart';

/// Kontrak API autentikasi (Dokumentasi API NANEM → Auth).
/// Halaman tidak memanggil ini langsung, tapi lewat `AuthState`.
abstract class AuthService {
  /// GET auth/me/ → user, atau null kalau belum login / token tidak berlaku (401).
  Future<AppUser?> me();

  /// POST auth/login/ → user; token disimpan.
  /// 400 (errors.__all__), 429 (terkunci 15 menit setelah 5x gagal).
  Future<AppUser> login({required String username, required String password});

  /// POST auth/register/ → langsung login; token disimpan.
  Future<AppUser> register({
    required String firstName,
    required String username,
    required String password1,
    required String password2,
  });

  /// POST auth/password/ → pesan sukses. Token baru langsung disimpan.
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  });

  /// POST auth/logout/ → token di server dihapus.
  Future<void> logout();
}

class HttpAuthService implements AuthService {
  HttpAuthService(this._client);

  final ApiClient _client;

  /// Respons login/register: `{"user": {...}, "token": "..."}`.
  Future<AppUser> _signedIn(dynamic data) async {
    final map = asMap(data);
    final token = asStringOrNull(map['token']);
    if (token != null) await _client.saveToken(token);
    return AppUser.fromJson(asMap(map['user']));
  }

  @override
  Future<AppUser?> me() async {
    if (!_client.hasToken) return null; // belum pernah login di HP ini
    try {
      final data = await _client.get('/api/auth/me/');
      return AppUser.fromJson(asMap(asMap(data)['user']));
    } on ApiException catch (error) {
      if (error.isUnauthorized) return null;
      rethrow;
    }
  }

  @override
  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final data = await _client.post(
      '/api/auth/login/',
      body: {'username': username, 'password': password},
    );
    return _signedIn(data);
  }

  @override
  Future<AppUser> register({
    required String firstName,
    required String username,
    required String password1,
    required String password2,
  }) async {
    final data = await _client.post(
      '/api/auth/register/',
      body: {
        'first_name': firstName,
        'username': username,
        'password1': password1,
        'password2': password2,
      },
    );
    return _signedIn(data);
  }

  @override
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  }) async {
    final data = asMap(
      await _client.post(
        '/api/auth/password/',
        body: {
          'old_password': oldPassword,
          'new_password1': newPassword1,
          'new_password2': newPassword2,
        },
      ),
    );
    // Token lama langsung mati (juga di perangkat lain): ganti dengan yang baru.
    final token = asStringOrNull(data['token']);
    if (token != null) await _client.saveToken(token);
    return asStringOrNull(data['detail']) ?? 'Password berhasil diubah.';
  }

  @override
  Future<void> logout() async {
    if (!_client.hasToken) return;
    await _client.post('/api/auth/logout/');
  }
}
