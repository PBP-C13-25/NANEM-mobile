// Widget test halaman Login & Ganti Password (mode mock).
// Jalankan: flutter test test/auth_pages_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/core/auth/app_user.dart';
import 'package:nanem_mobile/core/config.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/core/theme/app_theme.dart';
import 'package:nanem_mobile/features/auth/screens/login_page.dart';
import 'package:nanem_mobile/features/auth/screens/password_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget app(Widget page) => MaterialApp(theme: AppTheme.light, home: page);

/// Scroll sampai terlihat, lalu ketuk.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

/// Tunggu jeda server tiruan selesai. Tidak bisa pumpAndSettle karena
/// spinner loading berputar terus.
Future<void> waitForServer(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pump();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockSession.user = null;
  });

  testWidgets('Login: kolom kosong ditolak sebelum menghubungi server', (
    tester,
  ) async {
    await tester.pumpWidget(app(const LoginPage()));

    await tapVisible(tester, find.text('MASUK'));
    await tester.pump();

    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
  });

  testWidgets('Login: password salah → kotak error di atas form', (
    tester,
  ) async {
    await tester.pumpWidget(app(const LoginPage()));

    await tester.enterText(find.byType(TextFormField).at(0), 'jihan');
    await tester.enterText(find.byType(TextFormField).at(1), 'salah');
    await tapVisible(tester, find.text('MASUK'));
    await waitForServer(tester);

    expect(find.text('Username atau password salah.'), findsOneWidget);
  }, skip: !Config.useMock);

  testWidgets(
    'Ganti Password: aturan sandi seperti web & semua error server tampil',
    (tester) async {
      MockSession.user = const AppUser(
        id: 1,
        username: 'jihan',
        firstName: 'Jihan',
      );
      await tester.pumpWidget(app(const PasswordPage()));

      expect(find.text('Sandi lama'), findsOneWidget);
      expect(find.text('Sandi baru'), findsOneWidget);
      expect(find.text('Konfirmasi sandi baru'), findsOneWidget);
      expect(
        find.text('Kata sandi Anda harus memuat setidaknya 8 karakter.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Masukkan sandi yang sama seperti sebelumnya, untuk verifikasi.',
        ),
        findsOneWidget,
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'salah');
      await tester.enterText(fields.at(1), '12345678');
      await tester.enterText(fields.at(2), '12345678');
      await tapVisible(tester, find.text('Simpan Password Baru'));
      await waitForServer(tester);

      expect(find.text('Password lama salah.'), findsOneWidget);
      expect(find.text('Password tidak boleh hanya angka.'), findsOneWidget);
    },
    skip: !Config.useMock,
  );
}
