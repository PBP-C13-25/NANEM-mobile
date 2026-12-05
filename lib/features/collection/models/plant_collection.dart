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
    return PlantCollection(
      id: json['id'],
      ownerId: json['owner'],
      ownerUsername: json['owner_username'] ?? 'User',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      photoUrl: json['photo'] ?? '',
      totalLikes: json['total_likes'] ?? 0,
      isLiked: json['is_liked'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }
}
