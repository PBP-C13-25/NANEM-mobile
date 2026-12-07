import '../../../core/api/api_client.dart';
import '../../../core/api/json_utils.dart';
import '../models/recommendation.dart';

/// Kontrak API rekomendasi (FLUTTER_MODUL_REKOMENDASI.md bagian 4.2).
abstract class RecommendationService {
  /// POST /api/recommendations/ (boleh guest).
  /// Gagal: 400 (errors per field), 429, 503.
  Future<RecommendationResponse> generate(RecommendationInput input);
}

class HttpRecommendationService implements RecommendationService {
  HttpRecommendationService(this._client);

  final ApiClient _client;

  @override
  Future<RecommendationResponse> generate(RecommendationInput input) async {
    final data = await _client.post(
      '/api/recommendations/',
      body: input.toJson(),
    );
    return RecommendationResponse.fromJson(asMap(data));
  }
}
