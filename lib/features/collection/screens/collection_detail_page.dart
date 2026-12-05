import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../models/plant_collection.dart';
import '../service/collection_api_service.dart';
import '../widgets/collection_card.dart';

/// Detail Postingan — PIC: Zhafira.
/// Route: Routes.collectionDetail, arguments: int postId (user).
class CollectionDetailPage extends StatefulWidget {
  const CollectionDetailPage({super.key, required this.postId});

  final int postId;

  @override
  State<CollectionDetailPage> createState() => _CollectionDetailPageState();
}

class _CollectionDetailPageState extends State<CollectionDetailPage> {
  final CollectionApiService _apiService = CollectionApiService();
  PlantCollection? _post;
  bool _isLoading = true;

  // TODO: Hubungkan dengan state Auth
  final String _token = '';
  final int _currentUserId = 0;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getCollectionDetail(
        token: _token,
        id: widget.postId,
      );
      if (mounted) setState(() => _post = data);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeft, color: AppColors.primary),
          onPressed: () => navigator.pop(),
        ),
        title: const Text('Detail Koleksi'),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _post == null
          ? const Center(
              child: Text(
                'Postingan tidak ditemukan.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CollectionCard(
                post: _post!,
                isOwner: _post!.ownerId == _currentUserId,
                isDetailView: true,
                onToggleLike: () async {
                  final res = await _apiService.toggleLike(
                    token: _token,
                    id: _post!.id,
                  );
                  setState(() {
                    _post!.isLiked = res['is_liked'];
                    _post!.totalLikes = res['like_count'];
                  });
                },
                onDeleteConfirmed: () async {
                  await _apiService.deleteCollection(
                    token: _token,
                    id: _post!.id,
                  );
                  if (mounted) navigator.pop(true);
                },
              ),
            ),
    );
  }
}
