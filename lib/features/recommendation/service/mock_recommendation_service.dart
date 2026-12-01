import 'dart:math' as math;

import '../../../core/api/api_exception.dart';
import '../../../core/mock/mock_session.dart';
import '../models/recommendation.dart';
import 'recommendation_service.dart';

/// Rekomendasi tiruan. Membuat JSON persis seperti respons server, lalu
/// diparse dengan model yang sama, jadi halaman diuji dengan jalur yang sama.
///
/// Untuk mencoba tampilan error:
/// - nama lahan "uji gagal"  → 503 (cuaca gagal diambil)
/// - kirim > 10 kali/menit   → 429
class MockRecommendationService implements RecommendationService {
  static final List<DateTime> _recentRequests = [];

  @override
  Future<RecommendationResponse> generate(RecommendationInput input) async {
    await MockSession.delay(
      1200,
    ); // server memanggil Open-Meteo, butuh beberapa detik

    _checkRateLimit();
    _validate(input);
    if (input.landName.trim().toLowerCase() == 'uji gagal') {
      throw const ApiException(
        'Data cuaca belum bisa diambil. Coba lagi beberapa saat lagi.',
        statusCode: 503,
      );
    }

    final environment = _environment(input.latitude, input.longitude);
    final raw = environment['raw'] as Map<String, dynamic>;
    final plants =
        _catalog
            .where(
              (plant) =>
                  input.plantingMedium != 'hydroponic' || plant.hydroponic,
            )
            .map(
              (plant) => plant.score(
                raw['temperature'] as double,
                raw['humidity'] as double,
                raw['rainfall'] as double,
              ),
            )
            .toList()
          ..sort(
            (a, b) => (b['match_percentage'] as int).compareTo(
              a['match_percentage'] as int,
            ),
          );

    final result = <String, dynamic>{
      'land_name': input.landName.trim(),
      'latitude': input.latitude,
      'longitude': input.longitude,
      'land_area': input.landArea,
      'planting_medium': input.plantingMedium,
      'environment': environment,
      'plants': plants.take(10).toList(),
    };
    return RecommendationResponse.fromJson({
      'result': result,
      'can_save': MockSession.user != null,
      'result_token': MockSession.issueResultToken(result),
    });
  }

  void _checkRateLimit() {
    final now = DateTime.now();
    _recentRequests.removeWhere((time) => now.difference(time).inSeconds >= 60);
    if (_recentRequests.length >= 10) {
      throw const ApiException(
        'Terlalu banyak permintaan rekomendasi. Coba lagi dalam satu menit.',
        statusCode: 429,
      );
    }
    _recentRequests.add(now);
  }

  void _validate(RecommendationInput input) {
    final errors = <String, List<String>>{};
    final name = input.landName.trim();
    if (name.isEmpty) errors['land_name'] = ['Nama lahan wajib diisi.'];
    if (name.length > 100) {
      errors['land_name'] = ['Nama lahan maksimal 100 karakter.'];
    }
    if (input.latitude < -90 || input.latitude > 90) {
      errors['latitude'] = ['Latitude harus di antara -90 dan 90.'];
    }
    if (input.longitude < -180 || input.longitude > 180) {
      errors['longitude'] = ['Longitude harus di antara -180 dan 180.'];
    }
    if (input.landArea <= 0) {
      errors['land_area'] = ['Luas lahan harus lebih dari 0.'];
    }
    if (!PlantingMedium.options.any(
      (option) => option.code == input.plantingMedium,
    )) {
      errors['planting_medium'] = ['Pilih media tanam yang tersedia.'];
    }
    if (errors.isNotEmpty) {
      throw ApiException(
        errors.values.first.first,
        statusCode: 400,
        fieldErrors: errors,
      );
    }
  }

  static Map<String, dynamic> _environment(double latitude, double longitude) {
    final temperature = _round(
      29 - latitude.abs() * 0.35 + math.sin(longitude) * 1.5,
    );
    final humidity = _round(
      (84 - latitude.abs() * 0.6).clamp(30, 98).toDouble(),
    );
    final rainfall = _round(
      (7.5 - latitude.abs() * 0.12 + math.cos(longitude))
          .clamp(0, 20)
          .toDouble(),
    );
    final now = DateTime.now().toUtc();

    return {
      'raw': {
        'temperature': temperature,
        'humidity': humidity,
        'rainfall': rainfall,
        'period_days': 91,
        'source': 'open-meteo',
        'fetched_at': now.toIso8601String(),
      },
      'summary': {
        'temperature_label': temperature < 20
            ? 'Sejuk'
            : (temperature <= 28 ? 'Sedang' : 'Panas'),
        'humidity_label': humidity < 60
            ? 'Kering'
            : (humidity <= 80 ? 'Sedang' : 'Lembap'),
        'rainfall_label': rainfall < 3
            ? 'Rendah'
            : (rainfall <= 8 ? 'Sedang' : 'Tinggi'),
      },
    };
  }

  static double _round(double value) => double.parse(value.toStringAsFixed(1));

  static const List<_MockPlant> _catalog = [
    _MockPlant(
      1,
      'Kangkung',
      'Ipomoea aquatica',
      'sayur',
      25,
      35,
      70,
      95,
      4,
      15,
      'Low',
      true,
      true,
    ),
    _MockPlant(
      2,
      'Bayam',
      'Amaranthus tricolor',
      'sayur',
      20,
      32,
      60,
      90,
      3,
      12,
      'Low',
      true,
      true,
    ),
    _MockPlant(
      3,
      'Selada',
      'Lactuca sativa',
      'sayur',
      15,
      25,
      60,
      80,
      2,
      8,
      'Low',
      true,
      true,
    ),
    _MockPlant(
      4,
      'Pakcoy',
      'Brassica rapa subsp. chinensis',
      'sayur',
      15,
      30,
      60,
      90,
      3,
      10,
      'Low',
      true,
      true,
    ),
    _MockPlant(
      5,
      'Sawi Hijau',
      'Brassica juncea',
      'sayur',
      18,
      30,
      60,
      90,
      3,
      10,
      'Low',
      true,
      true,
    ),
    _MockPlant(
      6,
      'Tomat',
      'Solanum lycopersicum',
      'buah',
      20,
      30,
      60,
      80,
      2,
      8,
      'Medium',
      false,
      true,
    ),
    _MockPlant(
      7,
      'Cabai Rawit',
      'Capsicum frutescens',
      'buah',
      24,
      32,
      60,
      85,
      2,
      9,
      'Medium',
      false,
      true,
    ),
    _MockPlant(
      8,
      'Stroberi',
      'Fragaria × ananassa',
      'buah',
      17,
      25,
      60,
      80,
      2,
      7,
      'High',
      true,
      true,
    ),
    _MockPlant(
      9,
      'Terong',
      'Solanum melongena',
      'buah',
      22,
      32,
      60,
      85,
      3,
      10,
      'Medium',
      false,
      false,
    ),
    _MockPlant(
      10,
      'Mentimun',
      'Cucumis sativus',
      'buah',
      20,
      32,
      60,
      90,
      3,
      12,
      'Medium',
      false,
      false,
    ),
    _MockPlant(
      11,
      'Kemangi',
      'Ocimum basilicum',
      'herbal',
      22,
      34,
      50,
      85,
      2,
      10,
      'Low',
      true,
      true,
    ),
    _MockPlant(
      12,
      'Seledri',
      'Apium graveolens',
      'herbal',
      15,
      24,
      60,
      90,
      3,
      10,
      'Medium',
      true,
      true,
    ),
    _MockPlant(
      13,
      'Jahe',
      'Zingiber officinale',
      'herbal',
      25,
      32,
      70,
      90,
      5,
      15,
      'Low',
      false,
      false,
    ),
    _MockPlant(
      14,
      'Serai',
      'Cymbopogon citratus',
      'herbal',
      24,
      35,
      60,
      90,
      4,
      15,
      'Low',
      false,
      false,
    ),
  ];
}

class _MockPlant {
  const _MockPlant(
    this.id,
    this.name,
    this.scientificName,
    this.category,
    this.minTemp,
    this.maxTemp,
    this.minHumidity,
    this.maxHumidity,
    this.minRain,
    this.maxRain,
    this.careLevel,
    this.indoor,
    this.hydroponic,
  );

  final int id;
  final String name;
  final String scientificName;
  final String category;
  final double minTemp;
  final double maxTemp;
  final double minHumidity;
  final double maxHumidity;
  final double minRain;
  final double maxRain;
  final String careLevel;
  final bool indoor;
  final bool hydroponic;

  static const Map<String, String> _careLabels = {
    'Low': 'Mudah',
    'Medium': 'Sedang',
    'High': 'Sulit',
  };
  static const Map<String, String> _categoryLabels = {
    'sayur': 'Sayur',
    'buah': 'Buah',
    'herbal': 'Herbal',
  };

  Map<String, dynamic> score(
    double temperature,
    double humidity,
    double rainfall,
  ) {
    final criteria = [
      _criterion('Suhu', temperature, minTemp, maxTemp, '°C', 12),
      _criterion('Kelembapan', humidity, minHumidity, maxHumidity, '%', 3),
      _criterion('Curah hujan', rainfall, minRain, maxRain, 'mm/hari', 10),
    ];
    final scores = criteria.map((item) => item.$1).toList();
    final average = scores.reduce((a, b) => a + b) / scores.length;

    return {
      'plant_id': id,
      'plant_name': name,
      'scientific_name': scientificName,
      'match_percentage': average.round(),
      'criteria_count': criteria.length,
      'matched_count': scores.where((value) => value == 100).length,
      'reasons': criteria
          .map((item) => {'text': item.$2, 'matched': item.$1 == 100})
          .toList(),
      'care_level': careLevel,
      'care_level_label': _careLabels[careLevel],
      'indoor': indoor,
      'category': category,
      'category_label': _categoryLabels[category],
    };
  }

  /// Skor 0–100 dan teks alasan, mis.
  /// "Suhu: 100% cocok (27,4 °C, target 20-32 °C)"
  (int, String) _criterion(
    String label,
    double value,
    double min,
    double max,
    String unit,
    double penaltyPerUnit,
  ) {
    final gap = value < min ? min - value : (value > max ? value - max : 0.0);
    final score = (100 - gap * penaltyPerUnit).clamp(0, 100).round();
    final text =
        '$label: $score% cocok (${_fmt(value)} $unit, '
        'target ${_fmt(min)}-${_fmt(max)} $unit)';
    return (score, text);
  }

  static String _fmt(double value) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return text.replaceAll('.', ',');
  }
}
