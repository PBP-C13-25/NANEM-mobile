// Submit dua kali saat request pertama masih berjalan (Enter di keyboard
// tetap bisa memanggil submit walaupun tombolnya sedang nonaktif).
// Jalankan: flutter test test/auth_submit_test.dart

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/auth/app_user.dart';
import 'package:nanem_mobile/core/theme/app_theme.dart';
import 'package:nanem_mobile/features/auth/screens/login_page.dart';
import 'package:nanem_mobile/features/auth/screens/password_page.dart';
import 'package:nanem_mobile/features/auth/screens/register_page.dart';
import 'package:nanem_mobile/features/auth/service/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// AuthService palsu: menghitung request, dan menahan jawabannya sampai
/// [respond] dipanggil, jadi test bisa submit lagi saat request masih jalan.
class SlowAuthService implements AuthService {
  int loginCalls = 0;
  int registerCalls = 0;
  int changePasswordCalls = 0;

  /// Request yang sedang ditahan. Dibuat saat request masuk (di dalam zona
  /// test), bukan di setUp: Completer dari luar testWidgets tidak ikut jam
  /// palsu `tester.pump`, jadi jawabannya tidak pernah sampai.
  Completer<void>? _pending;

  /// Error yang dilempar saat request dijawab.
  ApiException error = const ApiException(
    'Username atau password salah.',
    statusCode: 400,
    fieldErrors: {
      '__all__': ['Username atau password salah.'],
    },
  );

  /// Jawab request yang sedang ditahan.
  void respond() {
    _pending?.complete();
    _pending = null;
  }

  Future<Never> _answer() async {
    final gate = _pending = Completer<void>();
    await gate.future;
    throw error;
  }

  @override
  Future<AppUser> login({required String username, required String password}) {
    loginCalls++;
    return _answer();
  }

  @override
  Future<AppUser> register({
    required String firstName,
    required String username,
    required String password1,
    required String password2,
  }) {
    registerCalls++;
    return _answer();
  }

  @override
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  }) {
    changePasswordCalls++;
    return _answer();
  }

  @override
  Future<AppUser?> me() async => null;

  @override
  Future<void> logout() async {}
}

Widget app(Widget page) => MaterialApp(theme: AppTheme.light, home: page);

/// Fokus ke kolom lalu tekan Enter/Done di keyboard.
Future<void> pressEnter(WidgetTester tester, Finder field) async {
  await tester.showKeyboard(field);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pump();
}

void main() {
  late SlowAuthService auth;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = SlowAuthService();
    AppServices.auth = auth;
  });

  testWidgets(
    'Login: Enter lagi saat request masih berjalan tidak mengirim request kedua',
    (tester) async {
      await tester.pumpWidget(app(const LoginPage()));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'jihan');
      await tester.enterText(fields.at(1), 'nanem123');

      await pressEnter(tester, fields.at(1));
      expect(auth.loginCalls, 1);

      await pressEnter(tester, fields.at(1)); // request pertama belum dijawab
      expect(auth.loginCalls, 1);

      auth.respond();
      await tester.pump();
      await tester.pump();
      expect(find.text('Username atau password salah.'), findsOneWidget);

      // Setelah selesai, submit lagi boleh.
      await pressEnter(tester, fields.at(1));
      expect(auth.loginCalls, 2);
      auth.respond();
      await tester.pump();
    },
  );

  testWidgets(
    'Login: Enter saat terkunci (429, cooldown) tidak mengirim request',
    (tester) async {
      auth.error = const ApiException(
        'Coba lagi dalam 15 menit.',
        statusCode: 429,
      );
      await tester.pumpWidget(app(const LoginPage()));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'jihan');
      await tester.enterText(fields.at(1), 'nanem123');

      await pressEnter(tester, fields.at(1));
      auth.respond();
      await tester.pump();
      await tester.pump();
      expect(auth.loginCalls, 1);

      await pressEnter(tester, fields.at(1)); // masih cooldown
      expect(auth.loginCalls, 1);

      // Cooldown 15 detik habis → boleh mencoba lagi.
      await tester.pump(const Duration(seconds: 16));
      await pressEnter(tester, fields.at(1));
      expect(auth.loginCalls, 2);
      auth.respond();
      await tester.pump();
      await tester.pump(
        const Duration(seconds: 16),
      ); // habiskan timer cooldown kedua
    },
  );

  testWidgets(
    'Daftar: Enter lagi saat request masih berjalan tidak mengirim request kedua',
    (tester) async {
      auth.error = const ApiException(
        'Username sudah dipakai.',
        statusCode: 400,
        fieldErrors: {
          'username': ['Username sudah dipakai.'],
        },
      );
      await tester.pumpWidget(app(const RegisterPage()));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Jihan');
      await tester.enterText(fields.at(1), 'jihan');
      await tester.enterText(fields.at(2), 'kebunku2026');
      await tester.enterText(fields.at(3), 'kebunku2026');

      await pressEnter(tester, fields.at(3));
      await pressEnter(tester, fields.at(3));
      expect(auth.registerCalls, 1);

      auth.respond();
      await tester.pump();
      await tester.pump();
      expect(find.text('Username sudah dipakai.'), findsOneWidget);
    },
  );

  testWidgets(
    'Ganti Password: Enter lagi saat request masih berjalan tidak mengirim request kedua',
    (tester) async {
      auth.error = const ApiException(
        'Password lama salah.',
        statusCode: 400,
        fieldErrors: {
          'old_password': ['Password lama salah.'],
        },
      );
      await tester.pumpWidget(app(const PasswordPage()));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'salah');
      await tester.enterText(fields.at(1), 'tanamanhijau9');
      await tester.enterText(fields.at(2), 'tanamanhijau9');

      await pressEnter(tester, fields.at(2));
      await pressEnter(tester, fields.at(2));
      expect(auth.changePasswordCalls, 1);

      auth.respond();
      await tester.pump();
      await tester.pump();
      expect(find.text('Password lama salah.'), findsOneWidget);
    },
  );
}
