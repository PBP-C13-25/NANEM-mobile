// Modul Riwayat: request/respons sesuai Dokumentasi API dan service mock
// (simpan tidak dobel, 401/404, ubah nama, hapus, pencarian).
// Jalankan: flutter test test/history_test.dart

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/auth/app_user.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/features/history/service/history_service.dart';
import 'package:nanem_mobile/features/history/service/mock_history_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_helpers.dart';

const budi = AppUser(id: 10, username: 'budi', firstName: 'Budi');
const sari = AppUser(id: 11, username: 'sari', firstName: 'Sari');
const jihan = AppUser(id: 1, username: 'jihan', firstName: 'Jihan');

/// ApiClient yang mencatat request terakhir dan selalu menjawab [response].
(ApiClient, List<http.Request>) recordingClient(http.Response response) {
  final requests = <http.Request>[];
  final client = ApiClient(
    httpClient: MockClient((request) async {
      requests.add(request);
      return response;
    }),
  );
  return (client, requests);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('HttpHistoryService', () {
    test('daftar: kata kunci dikirim sebagai ?q=, label media dari kode kalau kosong', () async {
      final (client, requests) = recordingClient(
        jsonResponse({
          'histories': [
            {
              'id': 1,
              'land_name': 'Kebun Atap',
              'land_area': 10,
              'planting_medium': 'hydroponic',
              'planting_medium_label': '',
              'top_plant': 'Selada',
              'plant_count': 5,
              'created_at': '2026-11-09T12:30:00Z',
            },
          ],
        }, 200),
      );

      final items = await HttpHistoryService(client).list(query: '  kebun ');

      expect(requests.single.url.path, '/api/history/');
      expect(requests.single.url.queryParameters, {'q': 'kebun'});
      final item = items.single;
      expect(item.landArea, 10.0);
      expect(item.plantingMediumLabel, 'Hidroponik');
      expect(item.topPlant, 'Selada');
      expect(
        item.topMatchPercentage,
        isNull,
      ); // belum ada di API → label disembunyikan
      expect(item.createdAt.isUtc, isFalse); // ditampilkan dalam waktu lokal
    });

    test('daftar tanpa kata kunci tidak mengirim ?q=', () async {
      final (client, requests) = recordingClient(
        jsonResponse({'histories': []}, 200),
      );

      final items = await HttpHistoryService(client).list(query: '   ');

      expect(items, isEmpty);
      expect(requests.single.url.hasQuery, isFalse);
    });

    test(
      'detail milik orang lain / sudah dihapus → 404 (isNotFound)',
      () async {
        final (client, requests) = recordingClient(
          jsonResponse({'detail': 'Riwayat tidak ditemukan.'}, 404),
        );

        await expectLater(
          HttpHistoryService(client).detail(99),
          throwsA(
            isA<ApiException>().having(
              (e) => e.isNotFound,
              'isNotFound',
              isTrue,
            ),
          ),
        );
        expect(requests.single.url.path, '/api/history/99/');
      },
    );

    test('ubah nama: PATCH, nama dari server yang dipakai', () async {
      final (client, requests) = recordingClient(
        jsonResponse({'id': 3, 'land_name': 'Kebun Baru'}, 200),
      );

      final name = await HttpHistoryService(client).rename(3, 'kebun baru');

      expect(requests.single.method, 'PATCH');
      expect(requests.single.url.path, '/api/history/3/');
      expect(jsonDecode(requests.single.body), {'land_name': 'kebun baru'});
      expect(name, 'Kebun Baru');
    });

    test('hapus: DELETE, respons 204 tanpa isi tetap berhasil', () async {
      final (client, requests) = recordingClient(http.Response('', 204));

      await HttpHistoryService(client).delete(7);

      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.path, '/api/history/7/');
    });

    test(
      'simpan dengan result_token kedaluwarsa → 400 errors.result_token',
      () async {
        final (client, _) = recordingClient(
          jsonResponse({
            'errors': {
              'result_token': ['Hasil rekomendasi sudah kedaluwarsa.'],
            },
          }, 400),
        );

        await expectLater(
          HttpHistoryService(client).save('lama'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.fieldError('result_token'),
              'result_token',
              'Hasil rekomendasi sudah kedaluwarsa.',
            ),
          ),
        );
      },
    );

    test('simpan hasil yang sama lagi → created false (200)', () async {
      final (client, _) = recordingClient(
        jsonResponse({'id': 12, 'created': false}, 200),
      );

      final saved = await HttpHistoryService(client).save('tok-hasil');

      expect(saved.id, 12);
      expect(saved.created, isFalse);
    });
  });

  // Tiap panggilan mock menunggu ±0,4 detik (meniru jaringan).
  group('MockHistoryService', () {
    final history = MockHistoryService();

    setUp(() => MockSession.user = budi);

    test('guest → 401', () async {
      MockSession.user = null;
      await expectLater(history.list(), throwsA(apiError(401)));
    });

    test('simpan dua kali hasil yang sama → tidak dobel', () async {
      final token = MockSession.issueResultToken(
        sampleResult('Kebun Uji Dobel'),
      );

      final first = await history.save(token);
      final second = await history.save(token);

      expect(first.created, isTrue);
      expect(second.created, isFalse);
      expect(second.id, first.id);
      final items = await history.list(query: 'Kebun Uji Dobel');
      expect(items, hasLength(1));
    });

    test('result_token tidak dikenal → 400 errors.result_token', () async {
      await expectLater(
        history.save('token-palsu'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldError('result_token'),
            'result_token',
            isNotNull,
          ),
        ),
      );
    });

    test('detail → ubah nama → hapus', () async {
      final saved = await history.save(
        MockSession.issueResultToken(sampleResult('Kebun Lama')),
      );

      final detail = await history.detail(saved.id);
      expect(detail.landName, 'Kebun Lama');
      expect(detail.plantingMediumLabel, 'Tanah');
      expect(detail.periodStart, isNotNull);

      expect(await history.rename(saved.id, '  Kebun Baru  '), 'Kebun Baru');
      expect((await history.detail(saved.id)).landName, 'Kebun Baru');

      await expectLater(
        history.rename(saved.id, '   '),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldError('land_name'),
            'land_name',
            'Nama lahan wajib diisi.',
          ),
        ),
      );

      await history.delete(saved.id);
      await expectLater(history.detail(saved.id), throwsA(apiError(404)));
    });

    test('riwayat milik orang lain → 404', () async {
      final saved = await history.save(
        MockSession.issueResultToken(sampleResult('Kebun Budi')),
      );

      MockSession.user = sari;
      await expectLater(history.detail(saved.id), throwsA(apiError(404)));
      await expectLater(history.delete(saved.id), throwsA(apiError(404)));
    });

    test('pencarian tidak membedakan huruf besar/kecil', () async {
      await history.save(
        MockSession.issueResultToken(sampleResult('Pot Balkon Atas')),
      );
      await history.save(
        MockSession.issueResultToken(sampleResult('Kebun Depan')),
      );

      final items = await history.list(query: 'BALKON');

      expect(items, isNotEmpty);
      expect(
        items.every((item) => item.landName.toLowerCase().contains('balkon')),
        isTrue,
      );
    });

    test('akun jihan punya riwayat format lama yang tetap terbaca', () async {
      MockSession.user = jihan;

      final items = await history.list(query: 'data lama');
      final detail = await history.detail(items.single.id);

      expect(detail.plants, isNotEmpty);
      expect(detail.plants.first.hasCriteria, isFalse);
      expect(
        detail.plants.first.reasons.first.matched,
        isNull,
      ); // tampil sebagai centang
    });
  });
}
