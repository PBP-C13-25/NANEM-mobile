import '../../../core/api/json_utils.dart';
import '../../../core/config.dart';

class PlantCollection {
  final int id;
  final int ownerId;
  final String ownerUsername;
  final String title;
  final String description;
  final String photoUrl;
  int totalLikes;
  bool isLiked;
  final DateTime createdAt;
  final DateTime updatedAt;

  PlantCollection({
    required this.id,
    required this.ownerId,
    required this.ownerUsername,
    required this.title,
    required this.description,
    required this.photoUrl,
    required this.totalLikes,
    required this.isLiked,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PlantCollection.fromJson(Map<String, dynamic> json) =>
      PlantCollection(
        id: asInt(json['id']),
        ownerId: asInt(json['owner']),
        ownerUsername: asStringOrNull(json['owner_username']) ?? 'User',
        title: asStringOrNull(json['title']) ?? '',
        description: asStringOrNull(json['description']) ?? '',
        photoUrl: _resolvePhoto(json['photo']),
        totalLikes: asInt(json['total_likes']),
        isLiked: json['is_liked'] == true,
        createdAt: asDateOrNull(json['created_at']) ?? DateTime.now(),
        updatedAt: asDateOrNull(json['updated_at']) ?? DateTime.now(),
      );

  /// URL foto siap dipakai. Server di balik proxy PWS kadang mengirim `http://`
  /// untuk host-nya sendiri; kalau aplikasi memakai https ke host yang sama,
  /// ubah ke https (tanpa menulis alamat PWS di sini).
  static String _resolvePhoto(Object? raw) {
    final photo = (raw ?? '').toString().trim();
    if (photo.isEmpty) return '';
    final uri = Uri.tryParse(photo);
    if (uri == null || !uri.hasScheme) {
      return '${Config.baseUrl}${photo.startsWith('/') ? '' : '/'}$photo';
    }
    final base = Uri.parse(Config.baseUrl);
    if (uri.scheme == 'http' &&
        base.scheme == 'https' &&
        uri.host == base.host) {
      return uri.replace(scheme: 'https').toString();
    }
    return photo;
  }
}
