import 'package:flutter/foundation.dart';

import '../../app/app_services.dart';
import '../api/api_exception.dart';
import 'app_user.dart';

export 'app_user.dart';

/// Status login yang dipakai SEMUA modul — PIC: Jihan.
///
/// Membaca status:
///   AuthState.instance.isLoggedIn / .isStaff / .user
///
/// Ikut berubah otomatis saat login/logout:
///   ListenableBuilder(
///     listenable: AuthState.instance,
///     builder: (context, _) => ...,
///   )
class AuthState extends ChangeNotifier {
  AuthState._();

  static final AuthState instance = AuthState._();

  AppUser? _user;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isStaff => _user?.isStaff ?? false;

  /// Dipanggil Splash saat aplikasi dibuka: GET /api/auth/me/.
  Future<void> restoreSession() async {
    AppServices.client.onUnauthorized = handleUnauthorized;
    await AppServices.client.loadToken();
    try {
      _user = await AppServices.auth.me();
    } on ApiException {
      _user = null;
    }
    notifyListeners();
  }

  /// POST /api/auth/login/. Gagal → [ApiException] (400 / 429).
  Future<void> login(String username, String password) async {
    _user = await AppServices.auth.login(
      username: username,
      password: password,
    );
    notifyListeners();
  }

  /// POST /api/auth/register/. Berhasil = langsung login.
  Future<void> register({
    required String firstName,
    required String username,
    required String password1,
    required String password2,
  }) async {
    _user = await AppServices.auth.register(
      firstName: firstName,
      username: username,
      password1: password1,
      password2: password2,
    );
    notifyListeners();
  }

  /// Sinkronkan identitas sesi dari respons simpan profil yang berhasil.
  void updateProfileIdentity({
    required int userId,
    required String username,
    required String firstName,
  }) {
    final current = _user;
    if (current == null || current.id != userId) return;
    if (current.username == username && current.firstName == firstName) return;

    _user = AppUser(
      id: current.id,
      username: username,
      firstName: firstName,
      isStaff: current.isStaff,
    );
    notifyListeners();
  }

  /// POST /api/auth/password/. Server memberi token baru (yang lama langsung
  /// mati), dan service menyimpannya, jadi user tetap masuk.
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  }) => AppServices.auth.changePassword(
    oldPassword: oldPassword,
    newPassword1: newPassword1,
    newPassword2: newPassword2,
  );

  /// POST /api/auth/logout/ lalu hapus token. Dipakai juga setelah hapus akun.
  Future<void> logout() async {
    try {
      await AppServices.auth.logout();
    } on ApiException {
      // Tetap keluar di HP walaupun server gagal dihubungi.
    }
    await AppServices.client.clearToken();
    _user = null;
    notifyListeners();
  }

  /// Server menjawab 401 (token tidak berlaku): hapus token lokal → ke Login.
  void handleUnauthorized() {
    AppServices.client.clearToken();
    if (_user == null) return;
    _user = null;
    notifyListeners();
  }
}
