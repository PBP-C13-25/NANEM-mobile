import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/auth/app_user.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/features/guide/models/guide.dart';
import 'package:nanem_mobile/features/guide/service/guide_service.dart';
import 'package:nanem_mobile/features/guide/service/mock_guide_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_helpers.dart';

const admin = AppUser(
  id: 1,
  username: 'admin',
  firstName: 'Admin',
  isStaff: true,
);
const biasa = AppUser(id: 2, username: 'jihan', firstName: 'Jihan');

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

Map<String, dynamic> guideJson({int plantId = 1}) => {
  'id': 5,
  'plant_id': plantId,
  'planting_steps': ['Rendam benih', 'Tebar benih'],
  'watering_frequency': 'daily',
  'watering_frequency_label': 'Setiap hari',
  'watering_note': 'Pagi hari',
  'fertilizing_frequency': 'monthly',
  'fertilizing_frequency_label': 'Sebulan sekali',
  'fertilizing_note': '',
  'is_harvestable': true,
  'harvest_days_min': 25,
  'harvest_days_max': 30,
  'harvest_label': '25-30 hari setelah tanam',
  'harvest_note': '',
  'updated_at': '2026-12-01T10:00:00Z',
};

const draft = GuideDraft(
  steps: ['Rendam benih', 'Tebar benih'],
  wateringFrequency: 'daily',
  fertilizingFrequency: 'monthly',
  isHarvestable: true,
  harvestDaysMin: 25,
  harvestDaysMax: 30,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('HttpGuideService', () {
    test('fetch: membaca tanaman dan panduan', () async {
      final (client, requests) = recordingClient(
        jsonResponse({
          'plant': {'id': 1, 'name': 'Kangkung'},
          'guide': guideJson(),
        }, 200),
      );

      final result = await HttpGuideService(client).fetch(1);

      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/api/plants/1/guide/');
      expect(result.plantName, 'Kangkung');
      final guide = result.guide!;
      expect(guide.steps, ['Rendam benih', 'Tebar benih']);
      expect(guide.wateringLabel, 'Setiap hari');
      expect(guide.harvestLabel, '25-30 hari setelah tanam');
      expect(guide.updatedAt, isNotNull);
    });

    test('fetch: tanaman tanpa panduan → guide null', () async {
      final (client, _) = recordingClient(
        jsonResponse({
          'plant': {'id': 3, 'name': 'Selada'},
          'guide': null,
        }, 200),
      );

      final result = await HttpGuideService(client).fetch(3);

      expect(result.guide, isNull);
      expect(result.plantName, 'Selada');
    });

    test('fetch: 404 → isNotFound', () async {
      final (client, _) = recordingClient(
        jsonResponse({'detail': 'Not found.'}, 404),
      );

      await expectLater(
        HttpGuideService(client).fetch(99),
        throwsA(
          isA<ApiException>().having(
            (error) => error.isNotFound,
            'isNotFound',
            isTrue,
          ),
        ),
      );
    });

    test('list: q dan status dikirim sebagai query', () async {
      final (client, requests) = recordingClient(
        jsonResponse({
          'summary': {'total': 2, 'with_guide': 1, 'without_guide': 1},
          'plants': [
            {
              'id': 1,
              'name': 'Kangkung',
              'scientific_name': 'Ipomoea aquatica',
              'category': 'sayur',
              'category_label': 'Sayur',
              'has_guide': true,
              'guide_updated_at': '2026-12-01T10:00:00Z',
            },
            {
              'id': 3,
              'name': 'Selada',
              'scientific_name': '',
              'category': 'sayur',
              'category_label': 'Sayur',
              'has_guide': false,
              'guide_updated_at': null,
            },
          ],
        }, 200),
      );

      final result = await HttpGuideService(client)
          .list(query: '  kang ', filter: GuideFilter.missing);

      expect(requests.single.url.path, '/api/guides/');
      expect(requests.single.url.queryParameters, {
        'q': 'kang',
        'status': 'belum',
      });
      expect(result.summary.withGuide, 1);
      expect(result.plants, hasLength(2));
      expect(result.plants.first.hasGuide, isTrue);
      expect(result.plants.last.guideUpdatedAt, isNull);
    });

    test('list tanpa filter tidak mengirim query', () async {
      final (client, requests) = recordingClient(
        jsonResponse({
          'summary': {'total': 0, 'with_guide': 0, 'without_guide': 0},
          'plants': [],
        }, 200),
      );

      await HttpGuideService(client).list();

      expect(requests.single.url.hasQuery, isFalse);
    });

    test('create: POST dengan planting_steps berupa daftar', () async {
      final (client, requests) = recordingClient(
        jsonResponse({'guide': guideJson()}, 201),
      );

      final guide = await HttpGuideService(client).create(1, draft);

      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, '/api/plants/1/guide/');
      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body['planting_steps'], ['Rendam benih', 'Tebar benih']);
      expect(body['is_harvestable'], true);
      expect(body['harvest_days_min'], 25);
      expect(guide.id, 5);
    });

    test('update: PATCH', () async {
      final (client, requests) = recordingClient(
        jsonResponse({'guide': guideJson()}, 200),
      );

      await HttpGuideService(client).update(1, draft);

      expect(requests.single.method, 'PATCH');
      expect(requests.single.url.path, '/api/plants/1/guide/');
    });

    test('delete: DELETE, respons 204 tetap berhasil', () async {
      final (client, requests) = recordingClient(http.Response('', 204));

      await HttpGuideService(client).delete(1);

      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.path, '/api/plants/1/guide/');
    });

    test('400 membawa error per field', () async {
      final (client, _) = recordingClient(
        jsonResponse({
          'errors': {
            'planting_steps': ['Isi minimal satu langkah menanam.'],
          },
        }, 400),
      );

      await expectLater(
        HttpGuideService(client).create(1, draft),
        throwsA(
          isA<ApiException>().having(
            (error) => error.fieldError('planting_steps'),
            'planting_steps',
            'Isi minimal satu langkah menanam.',
          ),
        ),
      );
    });

    test('409 ketika panduan sudah ada', () async {
      final (client, _) = recordingClient(
        jsonResponse({'detail': 'Panduan untuk tanaman ini sudah ada.'}, 409),
      );

      await expectLater(
        HttpGuideService(client).create(1, draft),
        throwsA(apiError(409)),
      );
    });
  });

  group('MockGuideService', () {
    final service = MockGuideService();

    setUp(() {
      MockGuideService.reset();
      MockSession.user = admin;
    });

    test('guest → 401', () async {
      MockSession.user = null;
      await expectLater(service.fetch(1), throwsA(apiError(401)));
    });

    test('user biasa boleh membaca tapi tidak boleh mengubah', () async {
      MockSession.user = biasa;

      final result = await service.fetch(1);
      expect(result.guide, isNotNull);

      await expectLater(service.create(3, draft), throwsA(apiError(403)));
      await expectLater(service.update(1, draft), throwsA(apiError(403)));
      await expectLater(service.delete(1), throwsA(apiError(403)));
      await expectLater(service.list(), throwsA(apiError(403)));
    });

    test('tanaman tidak dikenal → 404', () async {
      await expectLater(service.fetch(999), throwsA(apiError(404)));
    });

    test('tanaman tanpa panduan → guide null', () async {
      final result = await service.fetch(3);
      expect(result.guide, isNull);
      expect(result.plantName, 'Selada');
    });

    test('buat → ubah → hapus', () async {
      final created = await service.create(3, draft);
      expect(created.steps, hasLength(2));
      expect(created.harvestLabel, '25-30 hari setelah tanam');

      await expectLater(service.create(3, draft), throwsA(apiError(409)));

      const changed = GuideDraft(
        steps: ['  Langkah baru  ', '', 'Langkah kedua'],
        wateringFrequency: 'weekly',
        fertilizingFrequency: 'none',
        isHarvestable: false,
        harvestDaysMin: 10,
      );
      final updated = await service.update(3, changed);
      expect(updated.id, created.id);
      expect(updated.steps, ['Langkah baru', 'Langkah kedua']);
      expect(updated.wateringLabel, 'Seminggu sekali');
      expect(updated.harvestDaysMin, isNull);
      expect(updated.harvestLabel, 'Tidak ada waktu panen');

      final fetched = await service.fetch(3);
      expect(fetched.guide!.steps.first, 'Langkah baru');

      await service.delete(3);
      expect((await service.fetch(3)).guide, isNull);
      await expectLater(service.delete(3), throwsA(apiError(404)));
    });

    test('ubah panduan yang belum ada → 404', () async {
      await expectLater(service.update(3, draft), throwsA(apiError(404)));
    });

    test('validasi: langkah kosong', () async {
      const empty = GuideDraft(
        steps: ['   '],
        wateringFrequency: 'daily',
        fertilizingFrequency: 'monthly',
        isHarvestable: false,
      );

      await expectLater(
        service.create(3, empty),
        throwsA(
          isA<ApiException>().having(
            (error) => error.fieldError('planting_steps'),
            'planting_steps',
            'Isi minimal satu langkah menanam.',
          ),
        ),
      );
    });

    test('validasi: hari panen', () async {
      const reversed = GuideDraft(
        steps: ['Tanam'],
        wateringFrequency: 'daily',
        fertilizingFrequency: 'monthly',
        isHarvestable: true,
        harvestDaysMin: 40,
        harvestDaysMax: 20,
      );
      const noHarvestInfo = GuideDraft(
        steps: ['Tanam'],
        wateringFrequency: 'daily',
        fertilizingFrequency: 'monthly',
        isHarvestable: true,
      );

      await expectLater(
        service.create(3, reversed),
        throwsA(
          isA<ApiException>().having(
            (error) => error.fieldError('harvest_days_max'),
            'harvest_days_max',
            isNotNull,
          ),
        ),
      );
      await expectLater(
        service.create(3, noHarvestInfo),
        throwsA(
          isA<ApiException>().having(
            (error) => error.fieldError('harvest_days_min'),
            'harvest_days_min',
            isNotNull,
          ),
        ),
      );
    });

    test('daftar: ringkasan, pencarian, dan filter status', () async {
      final all = await service.list();
      expect(
        all.summary.total,
        all.summary.withGuide + all.summary.withoutGuide,
      );
      expect(all.plants, hasLength(all.summary.total));

      final search = await service.list(query: 'KANG');
      expect(search.plants.map((item) => item.name), ['Kangkung']);

      final exists = await service.list(filter: GuideFilter.exists);
      expect(exists.plants.every((item) => item.hasGuide), isTrue);

      final missing = await service.list(filter: GuideFilter.missing);
      expect(missing.plants, isNotEmpty);
      expect(missing.plants.every((item) => !item.hasGuide), isTrue);
    });
  });
}
