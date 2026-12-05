import 'package:material_ui/material_ui.dart';

import 'dart:async';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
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
  CollectionApiService get _apiService => AppServices.collection;

  List<PlantCollection> _collections = [];
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _syncTimer;

  int? get _currentUserId => AuthState.instance.user?.id;

  @override
  void initState() {
    super.initState();
    _loadCollections();
    _syncTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _syncCollectionsSilently(),
    );
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  /// Mengambil data terbaru dari PWS di background tanpa memunculkan spinner loading
  Future<void> _syncCollectionsSilently() async {
    if (_isLoading) return;
    try {
      final data = await _apiService.getCollections();
      if (mounted) {
        setState(() => _collections = data);
      }
    } catch (_) {
      // Abaikan error sementara saat polling background
    }
  }

  Future<void> _loadCollections() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await _apiService.getCollections();
      if (mounted) {
        setState(() => _collections = data);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
        showApiError(context, error);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorMessage = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleToggleLike(PlantCollection post) async {
    final prevLiked = post.isLiked;
    final prevLikes = post.totalLikes;

    setState(() {
      post.isLiked = !prevLiked;
      post.totalLikes += prevLiked ? -1 : 1;
    });

    try {
      final res = await _apiService.toggleLike(post.id);
      if (mounted) {
        setState(() {
          post.isLiked = res['is_liked'];
          post.totalLikes = res['like_count'];
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          post.isLiked = prevLiked;
          post.totalLikes = prevLikes;
        });
        showApiError(context, error);
      }
    }
  }

  Future<void> _handleDelete(int postId) async {
    try {
      await _apiService.deleteCollection(postId);
      if (mounted) {
        setState(() {
          _collections.removeWhere((item) => item.id == postId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.toastSuccess,
            content: Text('Postingan berhasil dihapus.'),
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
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
              // Feed Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Koleksi Tanaman',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final created = await Navigator.of(context)
                              .pushNamed(Routes.collectionForm);
                          if (created == true) {
                            _loadCollections();
                          }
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

              // Search Field Pengguna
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
                          Expanded(
                            child: Text(
                              'Cari pengguna lain berdasarkan username...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13.5,
                              ),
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
                          mainAxisExtent: 368,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final post = _collections[index];
                      return CollectionCard(
                        post: post,
                        isOwner: post.ownerId == _currentUserId,
                        onToggleLike: () => _handleToggleLike(post),
                        onDeleteConfirmed: () => _handleDelete(post.id),
                        onEditSuccess: _loadCollections,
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
