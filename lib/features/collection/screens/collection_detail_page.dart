import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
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
  CollectionApiService get _apiService => AppServices.collection;

  PlantCollection? _post;
  bool _isLoading = true;
  bool _hasChanged = false;

  int? get _currentUserId => AuthState.instance.user?.id;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getCollectionDetail(widget.postId);
      if (mounted) {
        setState(() => _post = data);
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleToggleLike() async {
    if (_post == null) return;

    // Optimistic update: langsung ubah UI seketika
    final prevLiked = _post!.isLiked;
    final prevLikes = _post!.totalLikes;
    setState(() {
      _post!.isLiked = !prevLiked;
      _post!.totalLikes += prevLiked ? -1 : 1;
      _hasChanged = true;
    });

    try {
      final res = await _apiService.toggleLike(_post!.id);
      if (mounted) {
        setState(() {
          _post!.isLiked = res['is_liked'];
          _post!.totalLikes = res['like_count'];
        });
      }
    } on ApiException catch (error) {
      // Kembalikan state jika request ke PWS gagal
      if (mounted) {
        setState(() {
          _post!.isLiked = prevLiked;
          _post!.totalLikes = prevLikes;
        });
        showApiError(context, error);
      }
    }
  }

  Future<void> _handleDelete() async {
    if (_post == null) return;
    try {
      final navigator = Navigator.of(context);
      await _apiService.deleteCollection(_post!.id);
      navigator.pop(true);
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeft, color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(_hasChanged),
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
                onToggleLike: _handleToggleLike,
                onDeleteConfirmed: _handleDelete,
                onEditSuccess: () {
                  _hasChanged = true;
                  _fetchDetail();
                },
              ),
            ),
    );
  }
}
