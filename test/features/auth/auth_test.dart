// Modul Autentikasi: service HTTP (sesuai Dokumentasi API), service mock
// (aturan meniru server Django), dan AuthState.
// Jalankan: flutter test test/auth_test.dart

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/auth/auth_state.dart';
import 'package:nanem_mobile/core/config.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/features/auth/service/auth_service.dart';
import 'package:nanem_mobile/features/auth/service/mock_auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockSession.user = null;
  });

  group('HttpAuthService', () {
    test('register mengirim field sesuai API lalu menyimpan token', () async {
      late http.Request sent;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          sent = request;
          return jsonResponse({'user': userJson, 'token': 'tok-baru'}, 201);
        }),
      );

      final user = await HttpAuthService(client).register(
        firstName: 'Jihan',
        username: 'jihan',
        password1: 'kebunku2026',
        password2: 'kebunku2026',
      );

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/auth/register/');
      expect(jsonDecode(sent.body), {
        'first_name': 'Jihan',
        'username': 'jihan',
        'password1': 'kebunku2026',
        'password2': 'kebunku2026',
      });
      expect(user.username, 'jihan');
      expect(client.hasToken, isTrue);
    });

    test('me() tanpa token tidak menghubungi server', () async {
      var calls = 0;
      final client = ApiClient(
        httpClient: MockClient((_) async {
          calls++;
          return jsonResponse({'user': userJson}, 200);
        }),
      );

      expect(await HttpAuthService(client).me(), isNull);
      expect(calls, 0);
    });

    test(
      'me() dengan token yang sudah tidak berlaku → null & token dihapus',
      () async {
        final client = ApiClient(
          httpClient: MockClient(
            (_) async => jsonResponse({'detail': 'Token tidak valid.'}, 401),
          ),
        );
        await client.saveToken('kedaluwarsa');

        expect(await HttpAuthService(client).me(), isNull);
        expect(client.hasToken, isFalse);
      },
    );

    test('login gagal 400 → pesan umum dari errors.__all__', () async {
      final client = ApiClient(
        httpClient: MockClient(
          (_) async => jsonResponse({
            'errors': {
              '__all__': ['Username atau password salah.'],
            },
          }, 400),
        ),
      );

      await expectLater(
        HttpAuthService(client).login(username: 'jihan', password: 'salah'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.generalError,
            'generalError',
            'Username atau password salah.',
          ),
        ),
      );
      expect(client.hasToken, isFalse);
    });

    test('login terkunci 429 → pesan detail', () async {
      final client = ApiClient(
        httpClient: MockClient(
          (_) async =>
              jsonResponse({'detail': 'Coba lagi dalam 15 menit.'}, 429),
        ),
      );

      await expectLater(
        HttpAuthService(client).login(username: 'jihan', password: 'salah'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
              .having((e) => e.message, 'message', 'Coba lagi dalam 15 menit.'),
        ),
      );
    });

    test('logout mengirim POST auth/logout/ dengan token', () async {
      late http.Request sent;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          sent = request;
          return jsonResponse({'detail': 'Berhasil keluar.'}, 200);
        }),
      );
      await client.saveToken('abc123');

      await HttpAuthService(client).logout();

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/auth/logout/');
      expect(sent.headers['Authorization'], 'Token abc123');
    });

    test('logout tanpa token tidak menghubungi server', () async {
      var calls = 0;
      final client = ApiClient(
        httpClient: MockClient((_) async {
          calls++;
          return jsonResponse({}, 200);
        }),
      );

      await HttpAuthService(client).logout();
      expect(calls, 0);
    });
  });

  group('MockAuthService (aturan meniru server)', () {
    final auth = MockAuthService();

    test('login benar → user tersimpan di sesi', () async {
      final user = await auth.login(username: 'Jihan', password: 'nanem123');

      expect(user.displayName, 'Jihan');
      expect(MockSession.user?.username, 'jihan');
    });

    test('login salah: pesannya sama untuk username & password', () async {
      final sameMessage = throwsA(
        isA<ApiException>().having(
          (e) => e.generalError,
          'generalError',
          'Username atau password salah.',
        ),
      );

      await expectLater(
        auth.login(username: 'jihan', password: 'salah'),
        sameMessage,
      );
      await expectLater(
        auth.login(username: 'tidak_ada', password: 'nanem123'),
        sameMessage,
      );
    });

    test('5x gagal → terkunci (429)', () async {
      for (var i = 0; i < 5; i++) {
        await expectLater(
          auth.login(username: 'penyusup', password: 'x'),
          throwsA(apiError(400)),
        );
      }
      await expectLater(
        auth.login(username: 'penyusup', password: 'x'),
        throwsA(apiError(429)),
      );
    });

    test('register: semua kolom divalidasi seperti Django', () async {
      await expectLater(
        auth.register(
          firstName: '',
          username: 'jihan',
          password1: '12345678',
          password2: '12345678',
        ),
        throwsA(
          isA<ApiException>()
              .having(
                (e) => e.fieldError('first_name'),
                'first_name',
                'Nama wajib diisi.',
              )
              .having(
                (e) => e.fieldError('username'),
                'username',
                'Username sudah dipakai.',
              )
              .having(
                (e) => e.fieldError('password2'),
                'password2',
                'Password tidak boleh hanya angka.',
              ),
        ),
      );
    });

    test('register: kedua password harus sama', () async {
      await expectLater(
        auth.register(
          firstName: 'Rina',
          username: 'rina',
          password1: 'kebunku2026',
          password2: 'kebunku2027',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldError('password2'),
            'password2',
            'Kedua password tidak sama.',
          ),
        ),
      );
    });

    test('register berhasil → langsung masuk, username huruf kecil', () async {
      final user = await auth.register(
        firstName: 'Budi',
        username: 'Budi_Baru',
        password1: 'kebunku2026',
        password2: 'kebunku2026',
      );

      expect(user.username, 'budi_baru');
      expect(MockSession.user?.username, 'budi_baru');
    });

    test(
      'ganti password: password lama salah & sandi terlalu mirip username',
      () async {
        await auth.login(username: 'jihan', password: 'nanem123');

        await expectLater(
          auth.changePassword(
            oldPassword: 'salah',
            newPassword1: 'jihan123x',
            newPassword2: 'jihan123x',
          ),
          throwsA(
            isA<ApiException>()
                .having(
                  (e) => e.fieldError('old_password'),
                  'old_password',
                  'Password lama salah.',
                )
                .having(
                  (e) => e.fieldError('new_password2'),
                  'new_password2',
                  'Password terlalu mirip dengan username.',
                ),
          ),
        );
      },
    );

    test(
      'ganti password berhasil → login berikutnya pakai password baru',
      () async {
        await auth.register(
          firstName: 'Sari',
          username: 'sari',
          password1: 'kebunku2026',
          password2: 'kebunku2026',
        );
        await auth.changePassword(
          oldPassword: 'kebunku2026',
          newPassword1: 'tanamanhijau9',
          newPassword2: 'tanamanhijau9',
        );
        await auth.logout();

        await expectLater(
          auth.login(username: 'sari', password: 'kebunku2026'),
          throwsA(apiError(400)),
        );
        final user = await auth.login(
          username: 'sari',
          password: 'tanamanhijau9',
        );
        expect(user.username, 'sari');
      },
    );

    test('ganti password tanpa login → 401', () async {
      await expectLater(
        auth.changePassword(
          oldPassword: 'a',
          newPassword1: 'b',
          newPassword2: 'b',
        ),
        throwsA(apiError(401)),
      );
    });
  });

  group('AuthState (mode mock)', () {
    tearDown(() => AuthState.instance.logout());

    test(
      'login admin → isStaff; logout → keluar; listener diberi tahu',
      () async {
        var notified = 0;
        void listener() => notified++;
        AuthState.instance.addListener(listener);

        await AuthState.instance.login('admin', 'nanem123');
        expect(AuthState.instance.isLoggedIn, isTrue);
        expect(AuthState.instance.isStaff, isTrue);

        await AuthState.instance.logout();
        expect(AuthState.instance.isLoggedIn, isFalse);
        expect(notified, 2);

        AuthState.instance.removeListener(listener);
      },
    );

    test('401 dari server (handleUnauthorized) → keluar', () async {
      await AuthState.instance.login('jihan', 'nanem123');

      AuthState.instance.handleUnauthorized();

      expect(AuthState.instance.isLoggedIn, isFalse);
      expect(AuthState.instance.user, isNull);
    });

    test('restoreSession memakai sesi yang masih ada', () async {
      await MockAuthService().login(username: 'jihan', password: 'nanem123');

      await AuthState.instance.restoreSession();

      expect(AuthState.instance.user?.username, 'jihan');
    });
  }, skip: Config.useMock ? false : 'Hanya untuk mode mock (USE_MOCK=true)');
}
