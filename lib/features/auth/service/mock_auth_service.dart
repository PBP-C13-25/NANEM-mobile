import '../../../core/api/api_exception.dart';
import '../../../core/auth/app_user.dart';
import '../../../core/mock/mock_session.dart';
import 'auth_service.dart';

/// Autentikasi tiruan, meniru aturan server:
/// - akun contoh: jihan / nanem123 (user), admin / nanem123 (admin)
/// - pesan login salah sama untuk username & password
/// - 5x salah → terkunci (429)
/// - aturan password register mirip Django
class MockAuthService implements AuthService {
  static final Map<String, _MockAccount> _accounts = {
    'jihan': _MockAccount(
      const AppUser(id: 1, username: 'jihan', firstName: 'Jihan'),
      'nanem123',
    ),
    'admin': _MockAccount(
      const AppUser(
        id: 2,
        username: 'admin',
        firstName: 'Admin',
        isStaff: true,
      ),
      'nanem123',
    ),
  };
  static final Map<String, int> _failedAttempts = {};
  static final Map<String, DateTime> _lockedUntil = {};
  static int _nextId = 3;

  @override
  Future<AppUser?> me() async {
    await MockSession.delay(200);
    return MockSession.user;
  }

  @override
  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    await MockSession.delay();
    final key = username.trim().toLowerCase();

    final locked = _lockedUntil[key];
    if (locked != null && DateTime.now().isBefore(locked)) {
      throw const ApiException(
        'Terlalu banyak percobaan masuk. Coba lagi dalam 15 menit.',
        statusCode: 429,
      );
    }

    final account = _accounts[key];
    if (account == null || account.password != password) {
      final failed = (_failedAttempts[key] ?? 0) + 1;
      _failedAttempts[key] = failed;
      if (failed >= 5) {
        _lockedUntil[key] = DateTime.now().add(const Duration(minutes: 15));
        _failedAttempts.remove(key);
      }
      throw const ApiException(
        'Username atau password salah.',
        statusCode: 400,
        fieldErrors: {
          '__all__': ['Username atau password salah.'],
        },
      );
    }

    _failedAttempts.remove(key);
    return MockSession.user = account.user;
  }

  @override
  Future<AppUser> register({
    required String firstName,
    required String username,
    required String password1,
    required String password2,
  }) async {
    await MockSession.delay();
    if (MockSession.user != null) {
      throw const ApiException('Kamu sudah masuk.', statusCode: 400);
    }

    final errors = <String, List<String>>{};
    final key = username.trim().toLowerCase();
    if (firstName.trim().isEmpty) errors['first_name'] = ['Nama wajib diisi.'];
    if (key.isEmpty) {
      errors['username'] = ['Username wajib diisi.'];
    } else if (_accounts.containsKey(key)) {
      errors['username'] = ['Username sudah dipakai.'];
    }
    final passwordError = _passwordProblem(password1, password2, key);
    if (passwordError != null) errors['password2'] = [passwordError];

    if (errors.isNotEmpty) {
      throw ApiException(
        errors.values.first.first,
        statusCode: 400,
        fieldErrors: errors,
      );
    }

    final user = AppUser(
      id: _nextId++,
      username: key,
      firstName: firstName.trim(),
    );
    _accounts[key] = _MockAccount(user, password1);
    return MockSession.user = user;
  }

  @override
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  }) async {
    await MockSession.delay();
    final user = MockSession.user;
    if (user == null) {
      throw const ApiException(
        'Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }
    final account = _accounts[user.username]!;

    final errors = <String, List<String>>{};
    if (account.password != oldPassword) {
      errors['old_password'] = ['Password lama salah.'];
    }
    final passwordError = _passwordProblem(
      newPassword1,
      newPassword2,
      user.username,
    );
    if (passwordError != null) errors['new_password2'] = [passwordError];

    if (errors.isNotEmpty) {
      throw ApiException(
        errors.values.first.first,
        statusCode: 400,
        fieldErrors: errors,
      );
    }
    account.password = newPassword1;
    return 'Password berhasil diubah.';
  }

  @override
  Future<void> logout() async {
    await MockSession.delay(200);
    MockSession.user = null;
  }

  static String? _passwordProblem(
    String password,
    String confirmation,
    String username,
  ) {
    if (password != confirmation) return 'Kedua password tidak sama.';
    if (password.length < 8) {
      return 'Password terlalu pendek, minimal 8 karakter.';
    }
    if (RegExp(r'^\d+$').hasMatch(password)) {
      return 'Password tidak boleh hanya angka.';
    }
    if (username.isNotEmpty && password.toLowerCase().contains(username)) {
      return 'Password terlalu mirip dengan username.';
    }
    const common = {'password', '12345678', 'qwertyui', 'password1'};
    if (common.contains(password.toLowerCase())) {
      return 'Password terlalu umum.';
    }
    return null;
  }
}

class _MockAccount {
  _MockAccount(this.user, this.password);

  final AppUser user;
  String password;
}
