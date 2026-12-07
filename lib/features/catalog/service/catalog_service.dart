import '../../../app/app_services.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/plant.dart';

class CatalogService {
  CatalogService([ApiClient? client]) : _client = client ?? AppServices.client;

  static final instance = CatalogService();

  final ApiClient _client;

  Future<PlantPage> fetchPlants({
    Map<String, String> filters = const {},
    int page = 1,
  }) async {
    final data = await _client.get(
      '/api/plants/',
      query: {
        for (final entry in filters.entries)
          if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
        'page': '$page',
      },
    );
    return PlantPage.fromJson(_readObject(data));
  }

  Future<Plant> fetchPlant(int id) async {
    final data = await _client.get('/api/plants/$id/');
    return Plant.fromJson(_readObject(data));
  }

  Future<Plant> savePlant(Map<String, dynamic> values, {int? id}) async {
    final data = id == null
        ? await _client.post('/api/plants/', body: values)
        : await _client.patch('/api/plants/$id/', body: values);
    return Plant.fromJson(_readObject(data));
  }

  Future<void> deletePlant(int id) async {
    await _client.delete('/api/plants/$id/');
  }

  Map<String, dynamic> _readObject(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Respons server tidak dapat dibaca.');
  }
}
