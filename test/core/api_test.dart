// Test integrasi API tanpa backend (Langkah 8 tutorial: MockClient).
// Jalankan: flutter test
//
// Kalau `name:` di pubspec.yaml bukan `nanem_mobile`, ganti awalan
// `package:nanem_mobile/...` di bawah sesuai nama itu.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/features/auth/service/auth_service.dart';
import 'package:nanem_mobile/features/history/models/history.dart';
import 'package:nanem_mobile/features/history/service/history_service.dart';
import 'package:nanem_mobile/features/recommendation/models/recommendation.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResponse(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const userJson = {
  'id': 3,
  'username': 'jihan',
  'first_name': 'Jihan',
  'is_staff': false,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Auth & token', () {
    test(
      'login menyimpan token, lalu token dikirim di request berikutnya',
      () async {
        final requests = <http.BaseRequest>[];
        final client = ApiClient(
          httpClient: MockClient((request) async {
            requests.add(request);
            if (request.url.path == '/api/auth/login/') {
              expect(jsonDecode(request.body), {
                'username': 'jihan',
                'password': 'rahasia123',
              });
              return jsonResponse({'user': userJson, 'token': 'abc123'}, 200);
            }
            return jsonResponse({'user': userJson}, 200);
          }),
        );
        final auth = HttpAuthService(client);

        final user = await auth.login(
          username: 'jihan',
          password: 'rahasia123',
        );
        expect(user.displayName, 'Jihan');
        expect(client.hasToken, isTrue);

        await auth.me();
        // Sebelum login tidak ada header token; sesudahnya ada.
        expect(requests.first.headers.containsKey('Authorization'), isFalse);
        expect(requests.last.headers['Authorization'], 'Token abc123');
      },
    );

    test('ganti password menyimpan token baru', () async {
      final seen = <String?>[];
      final client = ApiClient(
        httpClient: MockClient((request) async {
          seen.add(request.headers['Authorization']);
          if (request.url.path == '/api/auth/password/') {
            return jsonResponse({
              'detail': 'Password berhasil diubah.',
              'token': 'baru',
            }, 200);
          }
          return jsonResponse({'user': userJson}, 200);
        }),
      );
      await client.saveToken('lama');
      final auth = HttpAuthService(client);

      await auth.changePassword(
        oldPassword: 'a',
        newPassword1: 'b',
        newPassword2: 'b',
      );
      await auth.me();

      expect(seen, ['Token lama', 'Token baru']);
    });

    test('401 menghapus token lokal dan memberi tahu AuthState', () async {
      var notified = false;
      final client = ApiClient(
        httpClient: MockClient(
          (_) async => jsonResponse({'detail': 'Token tidak valid.'}, 401),
        ),
      )..onUnauthorized = () => notified = true;
      await client.saveToken('rusak');

      await expectLater(
        client.get('/api/history/'),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
        ),
      );
      expect(client.hasToken, isFalse);
      expect(notified, isTrue);
    });
  });

  group('Parser error', () {
    test('errors per field dan __all__', () {
      final error = ApiException.fromResponse(400, {
        'errors': {
          'username': ['Username sudah dipakai.'],
          '__all__': ['Username atau password salah.'],
        },
      });
      expect(error.fieldError('username'), 'Username sudah dipakai.');
      expect(error.generalError, 'Username atau password salah.');
      expect(error.message, 'Username atau password salah.');
    });

    test('semua pesan per field ikut tampil, seperti web', () {
      final error = ApiException.fromResponse(400, {
        'errors': {
          'new_password1': ['Sandi terlalu pendek.', 'Sandi terlalu umum.'],
          'non_field_errors': ['Ada yang salah.'],
          'field_lain': ['Error kolom yang tidak ada di form.'],
        },
      });
      expect(
        error.fieldError('new_password1'),
        'Sandi terlalu pendek.\nSandi terlalu umum.',
      );
      expect(error.generalError, 'Ada yang salah.');
      expect(
        error.formError(const ['new_password1']),
        '• Ada yang salah.\n• Error kolom yang tidak ada di form.',
      );
    });

    test('formError tanpa error per field = pesan utama', () {
      final error = ApiException.fromResponse(503, {'detail': 'Server sibuk.'});
      expect(error.formError(const ['username']), 'Server sibuk.');
    });

    test('detail (429, 503, dll.)', () {
      final error = ApiException.fromResponse(429, {
        'detail': 'Terlalu banyak percobaan gagal. Coba lagi dalam 15 menit.',
      });
      expect(error.isRateLimited, isTrue);
      expect(error.message, startsWith('Terlalu banyak percobaan'));
    });

    test('tidak ada koneksi → pesan jaringan', () async {
      final client = ApiClient(
        httpClient: MockClient(
          (_) async => throw http.ClientException('offline'),
        ),
      );
      await expectLater(
        client.get('/api/history/'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isNetworkError,
            'jaringan',
            isTrue,
          ),
        ),
      );
    });
  });

  group('Rekomendasi & riwayat', () {
    test('respons rekomendasi: result_token & data cuaca', () {
      final response = RecommendationResponse.fromJson({
        'result': {
          'land_name': 'Kebun Belakang',
          'latitude': -6.36,
          'longitude': 106.83,
          'land_area': 20, // int dari server tetap terbaca sebagai double
          'planting_medium': 'hydroponic',
          'environment': {
            'raw': {
              'temperature': 27.4,
              'humidity': 82.0,
              'rainfall': 5.2,
              'period_days': 91,
            },
            'summary': {'humidity_label': 'Lembap'},
          },
          'plants': [
            {
              'plant_id': 1,
              'plant_name': 'Kangkung',
              'match_percentage': 95,
              'criteria_count': 3,
              'matched_count': 2,
              'reasons': [
                {'text': 'Suhu: 100% cocok', 'matched': true},
              ],
            },
          ],
        },
        'can_save': false,
        'result_token': 'eyJsYW5k',
      });

      expect(response.resultToken, 'eyJsYW5k');
      expect(response.result.landArea, 20.0);
      expect(response.result.plantingMediumLabel, 'Hidroponik');
      expect(response.result.environment.humidityLabel, 'Lembap');
      expect(response.result.environment.temperatureLabel, isNull);
      expect(response.result.plants.single.allCriteriaMatched, isFalse);
    });

    test(
      'riwayat format lama (alasan berupa teks, tanpa badge) tetap terbaca',
      () {
        final detail = HistoryDetail.fromJson({
          'id': 12,
          'land_name': 'Pot Balkon',
          'latitude': -6.2,
          'longitude': 106.8,
          'land_area': 2,
          'planting_medium': 'soil',
          'environment': {
            'raw': {'temperature': 28.1, 'humidity': 79, 'rainfall': 6.4},
          },
          'plants': [
            {
              'plant_id': 2,
              'plant_name': 'Bayam',
              'match_percentage': 88,
              'reasons': ['Suhu sesuai'],
            },
          ],
          'created_at': '2026-11-09T19:30:00+07:00',
        });

        final plant = detail.plants.single;
        expect(detail.plantingMediumLabel, 'Tanah');
        expect(plant.reasons.single.matched, isNull); // tampil sebagai centang
        expect(plant.hasCriteria, isFalse);
        expect(plant.indoor, isNull);
      },
    );

    test('simpan riwayat mengirim result_token dengan header token', () async {
      late http.Request sent;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          sent = request;
          return jsonResponse({'id': 12, 'created': true}, 201);
        }),
      );
      await client.saveToken('abc123');

      final saved = await HttpHistoryService(client).save('eyJsYW5k');

      expect(sent.url.path, '/api/history/');
      expect(sent.headers['Authorization'], 'Token abc123');
      expect(jsonDecode(sent.body), {'result_token': 'eyJsYW5k'});
      expect(saved.id, 12);
      expect(saved.created, isTrue);
    });
  });
}
