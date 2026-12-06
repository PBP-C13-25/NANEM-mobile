import '../../../core/api/api_exception.dart';
import '../../../core/mock/mock_session.dart';
import '../../recommendation/models/planting_medium.dart';
import '../models/history.dart';
import 'history_service.dart';

/// Riwayat tiruan, meniru aturan server:
/// - hanya untuk user login (401), riwayat orang lain = 404
/// - simpan memakai `result_token`; simpan dua kali tidak dobel;
///   token lewat 1 hari / tidak dikenal → 400 errors.result_token
/// - akun "jihan" punya satu riwayat format lama (tanpa badge/kriteria)
///   untuk menguji tampilan data lama
class MockHistoryService implements HistoryService {
  static final List<_StoredHistory> _items = [];
  static final Map<(String, String), int> _savedTokens = {};
  static int _nextId = 1;
  static bool _seeded = false;

  @override
  Future<List<HistorySummary>> list({String query = ''}) async {
    await MockSession.delay();
    final owner = _requireUser();
    final keyword = query.trim().toLowerCase();
    return _items
        .where((item) => item.owner == owner)
        .where(
          (item) =>
              keyword.isEmpty ||
              (item.json['land_name'] as String).toLowerCase().contains(
                keyword,
              ),
        )
        .map((item) => HistorySummary.fromJson(item.summaryJson()))
        .toList();
  }

  @override
  Future<HistoryDetail> detail(int id) async {
    await MockSession.delay();
    return HistoryDetail.fromJson(_find(id).json);
  }

  @override
  Future<SaveHistoryResult> save(String resultToken) async {
    await MockSession.delay();
    final owner = _requireUser();
    final result = MockSession.resultFor(resultToken);
    if (result == null) {
      throw const ApiException(
        'Hasil rekomendasi sudah kedaluwarsa. Buat rekomendasi lagi.',
        statusCode: 400,
        fieldErrors: {
          'result_token': [
            'Hasil rekomendasi sudah kedaluwarsa. Buat rekomendasi lagi.',
          ],
        },
      );
    }

    // Hasil yang sama sudah tersimpan → kembalikan yang lama (tidak dobel)
    final existing = _savedTokens[(owner, resultToken)];
    if (existing != null && _items.any((item) => item.id == existing)) {
      return SaveHistoryResult(id: existing, created: false);
    }

    final now = DateTime.now();
    final environment = result['environment'] as Map<String, dynamic>;
    final periodDays =
        (environment['raw'] as Map<String, dynamic>)['period_days'] as int;
    final id = _nextId++;
    _items.insert(
      0,
      _StoredHistory(id, owner, {
        ...result,
        'id': id,
        'planting_medium_label': PlantingMedium.labelOf(
          result['planting_medium'] as String,
        ),
        'period_days': periodDays,
        'period_start': now
            .subtract(Duration(days: periodDays))
            .toIso8601String(),
        'created_at': now.toIso8601String(),
      }),
    );
    _savedTokens[(owner, resultToken)] = id;
    return SaveHistoryResult(id: id, created: true);
  }

  @override
  Future<String> rename(int id, String landName) async {
    await MockSession.delay();
    final item = _find(id);
    final name = landName.trim();
    if (name.isEmpty || name.length > 100) {
      throw ApiException(
        name.isEmpty
            ? 'Nama lahan wajib diisi.'
            : 'Nama lahan maksimal 100 karakter.',
        statusCode: 400,
        fieldErrors: {
          'land_name': [
            name.isEmpty
                ? 'Nama lahan wajib diisi.'
                : 'Nama lahan maksimal 100 karakter.',
          ],
        },
      );
    }
    item.json['land_name'] = name;
    return name;
  }

  @override
  Future<void> delete(int id) async {
    await MockSession.delay();
    _items.remove(_find(id));
  }

  // ---------------------------------------------------------------------------

  String _requireUser() {
    final user = MockSession.user;
    if (user == null) {
      throw const ApiException(
        'Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }
    _seedFor(user.username);
    return user.username;
  }

  _StoredHistory _find(int id) {
    final owner = _requireUser();
    for (final item in _items) {
      if (item.id == id && item.owner == owner) return item;
    }
    throw const ApiException('Riwayat tidak ditemukan.', statusCode: 404);
  }

  /// Riwayat format lama untuk akun contoh "jihan".
  static void _seedFor(String username) {
    if (_seeded || username != 'jihan') return;
    _seeded = true;
    final created = DateTime.now().subtract(const Duration(days: 30));
    _items.add(
      _StoredHistory(_nextId++, 'jihan', {
        'id': _nextId - 1,
        'land_name': 'Pot Balkon (data lama)',
        'latitude': -6.2,
        'longitude': 106.8,
        'land_area': 2,
        'planting_medium': 'soil',
        'planting_medium_label': 'Tanah',
        'environment': {
          'raw': {'temperature': 28.1, 'humidity': 79, 'rainfall': 6.4},
          'summary': {},
        },
        'plants': [
          {
            'plant_id': 2,
            'plant_name': 'Bayam',
            'match_percentage': 88,
            'reasons': ['Suhu sesuai', 'Kelembapan sesuai'],
          },
          {
            'plant_id': 11,
            'plant_name': 'Kemangi',
            'match_percentage': 81,
            'reasons': ['Suhu sesuai'],
          },
        ],
        'created_at': created.toIso8601String(),
      }),
    );
  }
}

class _StoredHistory {
  _StoredHistory(this.id, this.owner, this.json);

  final int id;
  final String owner;
  final Map<String, dynamic> json;

  Map<String, dynamic> summaryJson() {
    final plants = (json['plants'] as List?) ?? const [];
    return {
      'id': id,
      'land_name': json['land_name'],
      'land_area': json['land_area'],
      'planting_medium': json['planting_medium'],
      'planting_medium_label': json['planting_medium_label'],
      'top_plant': plants.isEmpty ? null : (plants.first as Map)['plant_name'],
      'plant_count': plants.length,
      'created_at': json['created_at'],
    };
  }
}
