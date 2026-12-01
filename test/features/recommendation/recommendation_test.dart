// Modul Rekomendasi: request/respons sesuai Dokumentasi API, model, dan
// service mock (aturan meniru server).
// Jalankan: flutter test test/recommendation_test.dart

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/features/recommendation/models/recommendation.dart';
import 'package:nanem_mobile/features/recommendation/service/mock_recommendation_service.dart';
import 'package:nanem_mobile/features/recommendation/service/recommendation_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_helpers.dart';

const input = RecommendationInput(
  landName: 'Kebun Belakang',
  latitude: -6.36,
  longitude: 106.83,
  landArea: 12.5,
  plantingMedium: 'soil',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockSession.user = null;
  });

  group('HttpRecommendationService', () {
    test(
      'guest: POST recommendations/ dengan body snake_case, tanpa header token',
      () async {
        late http.Request sent;
        final client = ApiClient(
          httpClient: MockClient((request) async {
            sent = request;
            return jsonResponse({
              'result': sampleResult('Kebun Belakang'),
              'can_save': false,
              'result_token': 'tok-hasil',
            }, 200);
          }),
        );

        final response = await HttpRecommendationService(client)
            .generate(input);

        expect(sent.method, 'POST');
        expect(sent.url.path, '/api/recommendations/');
        expect(sent.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(sent.body), {
          'land_name': 'Kebun Belakang',
          'latitude': -6.36,
          'longitude': 106.83,
          'land_area': 12.5,
          'planting_medium': 'soil',
        });
        expect(response.resultToken, 'tok-hasil');
        expect(response.canSave, isFalse);
        expect(response.result.plants.single.plantName, 'Kangkung');
      },
    );

    test('400 → error ditempel ke kolom masing-masing', () async {
      final client = ApiClient(
        httpClient: MockClient(
          (_) async => jsonResponse({
            'errors': {
              'land_area': ['Luas lahan harus lebih dari 0.'],
              'latitude': ['Latitude harus di antara -90 dan 90.'],
            },
          }, 400),
        ),
      );

      await expectLater(
        HttpRecommendationService(client).generate(input),
        throwsA(
          isA<ApiException>()
              .having((e) => e.hasFieldErrors, 'hasFieldErrors', isTrue)
              .having(
                (e) => e.fieldError('land_area'),
                'land_area',
                'Luas lahan harus lebih dari 0.',
              )
              .having(
                (e) => e.fieldError('latitude'),
                'latitude',
                'Latitude harus di antara -90 dan 90.',
              ),
        ),
      );
    });

    test('503 (cuaca gagal diambil) → pesan detail', () async {
      final client = ApiClient(
        httpClient: MockClient(
          (_) async =>
              jsonResponse({'detail': 'Data cuaca belum bisa diambil.'}, 503),
        ),
      );

      await expectLater(
        HttpRecommendationService(client).generate(input),
        throwsA(
          apiError(503).having(
            (e) => e.message,
            'message',
            'Data cuaca belum bisa diambil.',
          ),
        ),
      );
    });
  });

  group('Model rekomendasi', () {
    test('RecommendationInput.toJson memakai nama field API', () {
      expect(input.toJson(), {
        'land_name': 'Kebun Belakang',
        'latitude': -6.36,
        'longitude': 106.83,
        'land_area': 12.5,
        'planting_medium': 'soil',
      });
    });

    test('tanaman: alasan {text, matched}, badge kriteria & label', () {
      final plant = PlantRecommendation.fromJson({
        'plant_id': 3,
        'plant_name': 'Selada',
        'scientific_name': 'Lactuca sativa',
        'match_percentage': 100,
        'criteria_count': 3,
        'matched_count': 3,
        'reasons': [
          {'text': 'Suhu: 100% cocok', 'matched': true},
          {'text': 'Kelembapan: 90% cocok', 'matched': false},
        ],
        'care_level': 'Low',
        'care_level_label': 'Mudah',
        'indoor': true,
        'category': 'sayur',
        'category_label': 'Sayur',
      });

      expect(plant.matchPercentage, 100.0);
      expect(plant.allCriteriaMatched, isTrue);
      expect(plant.reasons.map((r) => r.matched), [true, false]);
      expect(plant.careLevelLabel, 'Mudah');
      expect(plant.indoor, isTrue);
    });

    test('tanaman dengan sebagian kriteria cocok → bukan "semua cocok"', () {
      final plant = PlantRecommendation.fromJson({
        'plant_id': 4,
        'plant_name': 'Pakcoy',
        'match_percentage': 80,
        'criteria_count': 3,
        'matched_count': 2,
        'reasons': [],
      });

      expect(plant.hasCriteria, isTrue);
      expect(plant.allCriteriaMatched, isFalse);
    });

    test(
      'data cuaca: summary kosong → label null, fetched_at jadi waktu lokal',
      () {
        final environment = EnvironmentData.fromJson({
          'raw': {
            'temperature': 27,
            'humidity': 82,
            'rainfall': 5.2,
            'fetched_at': '2026-11-09T12:30:00Z',
          },
          'summary': <String, dynamic>{},
        });

        expect(environment.temperature, 27.0);
        expect(environment.temperatureLabel, isNull);
        expect(environment.fetchedAt?.isUtc, isFalse);
      },
    );

    test('label media tanam', () {
      expect(PlantingMedium.labelOf('soil'), 'Tanah');
      expect(PlantingMedium.labelOf('hydroponic'), 'Hidroponik');
      expect(PlantingMedium.labelOf('lainnya'), 'lainnya');
    });
  });

  // Tiap panggilan mock menunggu ±1,2 detik (meniru server memanggil Open-Meteo).
  group('MockRecommendationService', () {
    final service = MockRecommendationService();

    test(
      'hasil terurut dari paling cocok, maksimal 10, token bisa dipakai simpan',
      () async {
        final response = await service.generate(input);
        final plants = response.result.plants;

        expect(plants, isNotEmpty);
        expect(plants.length, lessThanOrEqualTo(10));
        for (var i = 0; i < plants.length - 1; i++) {
          expect(
            plants[i].matchPercentage,
            greaterThanOrEqualTo(plants[i + 1].matchPercentage),
          );
        }
        expect(response.canSave, isFalse); // guest
        expect(MockSession.resultFor(response.resultToken), isNotNull);
      },
    );

    test('hidroponik → hanya tanaman yang bisa ditanam hidroponik', () async {
      final response = await service.generate(
        const RecommendationInput(
          landName: 'Rak Hidroponik',
          latitude: -6.36,
          longitude: 106.83,
          landArea: 2,
          plantingMedium: 'hydroponic',
        ),
      );
      final names = response.result.plants.map((plant) => plant.plantName);

      expect(names, isNot(contains('Terong')));
      expect(names, isNot(contains('Jahe')));
      expect(response.result.plantingMediumLabel, 'Hidroponik');
    });

    test('validasi seperti server', () async {
      await expectLater(
        service.generate(
          const RecommendationInput(
            landName: '  ',
            latitude: 100,
            longitude: 106.83,
            landArea: 0,
            plantingMedium: 'soil',
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having(
                (e) => e.fieldError('land_name'),
                'land_name',
                'Nama lahan wajib diisi.',
              )
              .having((e) => e.fieldError('latitude'), 'latitude', isNotNull)
              .having(
                (e) => e.fieldError('land_area'),
                'land_area',
                'Luas lahan harus lebih dari 0.',
              ),
        ),
      );
    });

    test('nama lahan "uji gagal" → 503', () async {
      await expectLater(
        service.generate(
          const RecommendationInput(
            landName: 'Uji Gagal',
            latitude: -6.36,
            longitude: 106.83,
            landArea: 5,
            plantingMedium: 'soil',
          ),
        ),
        throwsA(apiError(503)),
      );
    });
  });
}
