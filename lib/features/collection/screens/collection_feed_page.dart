import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../models/plant_collection.dart';
import '../service/collection_api_service.dart';
import '../widgets/collection_card.dart';

/// Feed Koleksi (tab Koleksi) — PIC: Zhafira. User.
class CollectionFeedPage extends StatefulWidget {
  const CollectionFeedPage({super.key});

  @override
  State<CollectionFeedPage> createState() => _CollectionFeedPageState();
}

class _CollectionFeedPageState extends State<CollectionFeedPage> {
  final CollectionApiService _apiService = CollectionApiService();
  List<PlantCollection> _collections = [];
  bool _isLoading = true;
  String? _errorMessage;

  // TODO: Hubungkan dengan state Auth proyekmu
  final String _token = '';
  final int _currentUserId = 0;

  @override
  void initState() {
    super.initState();
    _loadCollections();
  }

  Future<void> _loadCollections() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await _apiService.getCollections(token: _token);
      if (mounted) setState(() => _collections = data);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleToggleLike(PlantCollection post) async {
    try {
      final res = await _apiService.toggleLike(token: _token, id: post.id);
      setState(() {
        post.isLiked = res['is_liked'];
        post.totalLikes = res['like_count'];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.toastError,
            content: Text('Gagal menyukai postingan: $e'),
          ),
        );
      }
    }
  }

  Future<void> _handleDelete(int postId) async {
    try {
      await _apiService.deleteCollection(token: _token, id: postId);
      setState(() {
        _collections.removeWhere((item) => item.id == postId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.toastSuccess,
            content: Text('Postingan berhasil dihapus.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.toastError,
            content: Text('Gagal menghapus: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadCollections,
          child: CustomScrollView(
            slivers: [
              // Feed Header (.feed-header)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Koleksi Tanaman',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          final created = await Navigator.of(context)
                              .pushNamed(Routes.collectionForm);
                          if (created == true) _loadCollections();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ),
                        child: const Text(
                          'Buat Postingan',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Search Field Pengguna (.search-field)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: InkWell(
                    onTap: () =>
                        Navigator.of(context).pushNamed(Routes.profileSearch),
                    borderRadius: BorderRadius.circular(AppRadius.box),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
                        borderRadius: BorderRadius.circular(AppRadius.box),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            AppIcons.search,
                            color: AppColors.muted,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Cari pengguna lain berdasarkan username...',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Konten Feed
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (_errorMessage != null)
                SliverFillRemaining(
                  child: Center(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                )
              else if (_collections.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppRadius.emptyState,
                        ),
                        border: Border.all(color: AppColors.emptyStateBorder),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(AppIcons.leaf, size: 40, color: AppColors.sage),
                          SizedBox(height: 12),
                          Text(
                            'Yahhh, masih belum ada postingan apapun nih.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: 345,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final post = _collections[index];
                      return CollectionCard(
                        post: post,
                        isOwner: post.ownerId == _currentUserId,
                        onToggleLike: () => _handleToggleLike(post),
                        onDeleteConfirmed: () => _handleDelete(post.id),
                      );
                    }, childCount: _collections.length),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
