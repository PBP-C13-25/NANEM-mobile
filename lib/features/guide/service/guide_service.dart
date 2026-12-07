import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/json_utils.dart';
import '../models/guide.dart';

abstract class GuideService {
  Future<GuideResult> fetch(int plantId);

  Future<GuideListResult> list({
    String query = '',
    GuideFilter filter = GuideFilter.all,
  });

  Future<CultivationGuide> create(int plantId, GuideDraft draft);

  Future<CultivationGuide> update(int plantId, GuideDraft draft);

  Future<void> delete(int plantId);
}

class HttpGuideService implements GuideService {
  HttpGuideService(this._client);

  final ApiClient _client;

  @override
  Future<GuideResult> fetch(int plantId) async {
    final data = await _client.get('/api/plants/$plantId/guide/');
    return _parse(() => GuideResult.fromJson(asMap(data)));
  }

  @override
  Future<GuideListResult> list({
    String query = '',
    GuideFilter filter = GuideFilter.all,
  }) async {
    final keyword = query.trim();
    final params = <String, String>{
      if (keyword.isNotEmpty) 'q': keyword,
      if (filter.param.isNotEmpty) 'status': filter.param,
    };
    final data = await _client.get(
      '/api/guides/',
      query: params.isEmpty ? null : params,
    );
    return _parse(() => GuideListResult.fromJson(asMap(data)));
  }

  @override
  Future<CultivationGuide> create(int plantId, GuideDraft draft) async {
    final data = await _client.post(
      '/api/plants/$plantId/guide/',
      body: draft.toJson(),
    );
    return _parse(() => CultivationGuide.fromJson(asMap(asMap(data)['guide'])));
  }

  @override
  Future<CultivationGuide> update(int plantId, GuideDraft draft) async {
    final data = await _client.patch(
      '/api/plants/$plantId/guide/',
      body: draft.toJson(),
    );
    return _parse(() => CultivationGuide.fromJson(asMap(asMap(data)['guide'])));
  }

  @override
  Future<void> delete(int plantId) async {
    await _client.delete('/api/plants/$plantId/guide/');
  }

  T _parse<T>(T Function() read) {
    try {
      return read();
    } on Object {
      throw const ApiException(
        'Data panduan dari server tidak terbaca.',
        statusCode: 500,
      );
    }
  }
}
