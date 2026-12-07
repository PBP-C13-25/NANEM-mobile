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

  factory PlantCollection.fromJson(Map<String, dynamic> json) {
    final rawPhoto = (json['photo'] ?? '').toString().trim();
    String resolvedPhotoUrl;

    if (rawPhoto.isEmpty) {
      resolvedPhotoUrl = '';
    } else if (rawPhoto.startsWith('http://') ||
        rawPhoto.startsWith('https://')) {
      resolvedPhotoUrl =
          rawPhoto.startsWith('http://jihan-nabiilah-nanem.pws.cs.ui.ac.id')
          ? rawPhoto.replaceFirst('http://', 'https://')
          : rawPhoto;
    } else {
      resolvedPhotoUrl =
          '${Config.baseUrl}${rawPhoto.startsWith('/') ? '' : '/'}$rawPhoto';
    }

    return PlantCollection(
      id: json['id'],
      ownerId: json['owner'],
      ownerUsername: json['owner_username'] ?? 'User',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      photoUrl: resolvedPhotoUrl,
      totalLikes: json['total_likes'] ?? 0,
      isLiked: json['is_liked'] ?? false,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
