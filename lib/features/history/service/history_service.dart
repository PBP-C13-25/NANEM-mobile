import '../../../core/api/api_client.dart';
import '../../../core/api/json_utils.dart';
import '../models/history.dart';

/// Kontrak API riwayat (FLUTTER_MODUL_REKOMENDASI.md bagian 4.3). Khusus user login.
abstract class HistoryService {
  /// GET /api/history/?q= → terbaru dulu.
  Future<List<HistorySummary>> list({String query = ''});

  /// `GET /api/history/<id>/` → 404 kalau tidak ada / milik orang lain.
  Future<HistoryDetail> detail(int id);

  /// POST history/ {"result_token": ...}: simpan hasil rekomendasi.
  /// 201 baru, 200 kalau hasil yang sama sudah tersimpan (tidak dobel).
  /// 400 `errors.result_token` kalau token kedaluwarsa (> 1 hari) atau rusak.
  Future<SaveHistoryResult> save(String resultToken);

  /// `PATCH /api/history/<id>/` → nama lahan baru dari server.
  Future<String> rename(int id, String landName);

  /// `DELETE /api/history/<id>/` → 204.
  Future<void> delete(int id);
}

class HttpHistoryService implements HistoryService {
  HttpHistoryService(this._client);

  final ApiClient _client;

  @override
  Future<List<HistorySummary>> list({String query = ''}) async {
    final keyword = query.trim();
    final data = await _client.get(
      '/api/history/',
      query: keyword.isEmpty ? null : {'q': keyword},
    );
    return asList(asMap(data)['histories'])
        .map((item) => HistorySummary.fromJson(asMap(item)))
        .toList();
  }

  @override
  Future<HistoryDetail> detail(int id) async =>
      HistoryDetail.fromJson(asMap(await _client.get('/api/history/$id/')));

  @override
  Future<SaveHistoryResult> save(String resultToken) async =>
      SaveHistoryResult.fromJson(
        asMap(
          await _client.post(
            '/api/history/',
            body: {'result_token': resultToken},
          ),
        ),
      );

  @override
  Future<String> rename(int id, String landName) async {
    final data = await _client.patch(
      '/api/history/$id/',
      body: {'land_name': landName},
    );
    return asStringOrNull(asMap(data)['land_name']) ?? landName;
  }

  @override
  Future<void> delete(int id) async {
    await _client.delete('/api/history/$id/');
  }
}
