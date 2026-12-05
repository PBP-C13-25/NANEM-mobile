import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../models/plant_collection.dart';

class CollectionApiService {
  CollectionApiService(this._client);

  final ApiClient _client;

  // Catatan: Pastikan apakah Config.baseUrl sudah mengandung '/api' atau belum.
  // - Jika Config.baseUrl = 'http://.../api', gunakan '/collection_api/collections'.
  // - Jika Config.baseUrl = 'http://...', gunakan '/api/collection_api/collections'.
  static const String _basePath = '/api/collections';

  // 1. GET List Koleksi
  Future<List<PlantCollection>> getCollections({int? ownerId}) async {
    final query = ownerId != null ? {'owner': '$ownerId'} : null;
    final data = await _client.get('$_basePath/', query: query);

    final List<dynamic> list = data is List
        ? data
        : (data is Map && data['results'] is List ? data['results'] : []);

    return list.map((json) => PlantCollection.fromJson(json)).toList();
  }

  // 2. GET Detail Koleksi
  Future<PlantCollection> getCollectionDetail(int id) async {
    final data = await _client.get('$_basePath/$id/');
    return PlantCollection.fromJson(data as Map<String, dynamic>);
  }

  // 3. POST Create Koleksi Baru
  Future<PlantCollection> createCollection({
    required String title,
    required String description,
    required XFile photo,
  }) async {
    final bytes = await photo.readAsBytes();
    final data = await _client.multipartBytes(
      '$_basePath/',
      method: 'POST',
      fields: {'title': title, 'description': description},
      photoBytes: bytes,
      filename: photo.name.isNotEmpty ? photo.name : 'upload.jpg',
    );
    return PlantCollection.fromJson(data as Map<String, dynamic>);
  }

  // 4. PATCH Update Koleksi
  Future<PlantCollection> updateCollection({
    required int id,
    String? title,
    String? description,
    XFile? photo,
  }) async {
    final fields = <String, String>{
      'title': ?title,
      'description': ?description,
    };

    final bytes = photo != null ? await photo.readAsBytes() : null;
    final data = await _client.multipartBytes(
      '$_basePath/$id/',
      method: 'PATCH',
      fields: fields,
      photoBytes: bytes,
      filename: (photo != null && photo.name.isNotEmpty)
          ? photo.name
          : 'upload.jpg',
    );
    return PlantCollection.fromJson(data as Map<String, dynamic>);
  }

  // 5. DELETE Hapus Koleksi
  Future<void> deleteCollection(int id) async {
    await _client.delete('$_basePath/$id/');
  }

  // 6. POST Toggle Like
  Future<Map<String, dynamic>> toggleLike(int id) async {
    final data = await _client.post('$_basePath/$id/like/');
    return Map<String, dynamic>.from(data as Map);
  }
}
