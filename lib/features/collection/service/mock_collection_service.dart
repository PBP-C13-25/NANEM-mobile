import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../models/plant_collection.dart';
import 'collection_api_service.dart';

class MockCollectionService extends CollectionApiService {
  MockCollectionService() : super(ApiClient());

  final List<PlantCollection> _items = [
    PlantCollection(
      id: 1,
      ownerId: 1,
      ownerUsername: 'zhafira',
      title: 'Monstera Deliciosa Kesayangan',
      description: 'Daun baru mulai membelah cantik di teras rumah.',
      photoUrl: '',
      totalLikes: 12,
      isLiked: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
    PlantCollection(
      id: 2,
      ownerId: 2,
      ownerUsername: 'jihan',
      title: 'Calathea Orbifolia',
      description: 'Suka tempat teduh dan kelembapan tinggi setiap pagi.',
      photoUrl: '',
      totalLikes: 7,
      isLiked: true,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  int _nextId = 3;

  @override
  Future<List<PlantCollection>> getCollections({int? ownerId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (ownerId != null) {
      return _items.where((e) => e.ownerId == ownerId).toList();
    }
    return List<PlantCollection>.from(_items);
  }

  @override
  Future<PlantCollection> getCollectionDetail(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) {
      throw ApiException('Postingan tidak ditemukan.', statusCode: 404);
    }
    return _items[idx];
  }

  @override
  Future<PlantCollection> createCollection({
    required String title,
    required String description,
    required XFile photo,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final user = AuthState.instance.user;
    final now = DateTime.now();
    final created = PlantCollection(
      id: _nextId++,
      ownerId: user?.id ?? 1,
      ownerUsername: user?.username ?? 'mock_user',
      title: title,
      description: description,
      photoUrl: '',
      totalLikes: 0,
      isLiked: false,
      createdAt: now,
      updatedAt: now,
    );
    _items.insert(0, created);
    return created;
  }

  @override
  Future<PlantCollection> updateCollection({
    required int id,
    String? title,
    String? description,
    XFile? photo,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) {
      throw ApiException('Postingan tidak ditemukan.', statusCode: 404);
    }
    final old = _items[idx];
    final updated = PlantCollection(
      id: old.id,
      ownerId: old.ownerId,
      ownerUsername: old.ownerUsername,
      title: title ?? old.title,
      description: description ?? old.description,
      photoUrl: old.photoUrl,
      totalLikes: old.totalLikes,
      isLiked: old.isLiked,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _items[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteCollection(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _items.removeWhere((e) => e.id == id);
  }

  @override
  Future<Map<String, dynamic>> toggleLike(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) {
      throw ApiException('Postingan tidak ditemukan.', statusCode: 404);
    }
    final item = _items[idx];
    item.isLiked = !item.isLiked;
    item.totalLikes += item.isLiked ? 1 : -1;
    return {'is_liked': item.isLiked, 'like_count': item.totalLikes};
  }
}
