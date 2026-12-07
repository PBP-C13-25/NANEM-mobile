import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/features/guide/models/guide.dart';
import 'package:nanem_mobile/features/guide/service/guide_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('model', () {
    test('CultivationGuide: semua field null memakai nilai bawaan', () {
      final guide = CultivationGuide.fromJson({
        'id': null,
        'plant_id': null,
        'planting_steps': null,
        'watering_frequency': null,
        'watering_note': null,
        'fertilizing_frequency': null,
        'fertilizing_note': null,
        'is_harvestable': null,
        'harvest_days_min': null,
        'harvest_days_max': null,
        'harvest_label': null,
        'harvest_note': null,
        'updated_at': null,
      });

      expect(guide.steps, isEmpty);
      expect(guide.wateringFrequency, 'when_dry');
      expect(guide.wateringLabel, 'Saat media bagian atas kering');
      expect(guide.fertilizingFrequency, 'as_needed');
      expect(guide.fertilizingLabel, 'Sesuai fase tumbuh');
      expect(guide.isHarvestable, isTrue);
      expect(guide.harvestDaysMin, isNull);
      expect(guide.harvestLabel, '');
      expect(guide.updatedAt, isNull);
    });

    test('CultivationGuide: angka dan langkah dari JSON dibaca benar', () {
      final guide = CultivationGuide.fromJson({
        'id': 7,
        'plant_id': '3',
        'planting_steps': ['  Satu ', '', 'Dua'],
        'harvest_days_min': 20.0,
        'harvest_days_max': '30',
        'is_harvestable': false,
      });

      expect(guide.id, 7);
      expect(guide.plantId, 3);
      expect(guide.steps, ['Satu', 'Dua']);
      expect(guide.harvestDaysMin, 20);
      expect(guide.harvestDaysMax, 30);
      expect(guide.isHarvestable, isFalse);
    });

    test('GuideResult: guide null', () {
      final result = GuideResult.fromJson({
        'plant': {'id': 3, 'name': 'Selada'},
        'guide': null,
      });

      expect(result.plantId, 3);
      expect(result.plantName, 'Selada');
      expect(result.guide, isNull);
    });

    test('GuideResult: JSON kosong atau guide bukan objek tidak crash', () {
      final empty = GuideResult.fromJson({});
      final odd = GuideResult.fromJson({'plant': null, 'guide': 'aneh'});

      expect(empty.plantName, '');
      expect(empty.guide, isNull);
      expect(odd.guide, isNull);
    });

    test('GuideListItem dan GuideSummary: field hilang tidak crash', () {
      final item = GuideListItem.fromJson({'id': 1, 'name': null});
      final summary = GuideSummary.fromJson({});

      expect(item.name, '');
      expect(item.hasGuide, isFalse);
      expect(summary.total, 0);
    });
  });

  group('HttpGuideService dengan JSON tak terduga', () {
    test('respons berupa daftar tidak membuat crash', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async => jsonResponse([1, 2], 200)),
      );

      final result = await HttpGuideService(client).fetch(1);

      expect(result.guide, isNull);
    });

    test('respons kosong 200 tetap terbaca', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async => http.Response('', 200)),
      );

      final result = await HttpGuideService(client).list();

      expect(result.plants, isEmpty);
    });
  });
}
