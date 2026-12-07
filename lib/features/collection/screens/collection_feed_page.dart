import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/nanem_app_bar.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/plant_collection.dart';
import '../service/collection_api_service.dart';
import '../widgets/collection_card.dart';

/// Feed Koleksi (tab Koleksi) — PIC: Zhafira. User.
class CollectionFeedPage extends StatefulWidget {
  const CollectionFeedPage({super.key});

  @override
  State<CollectionFeedPage> createState() => _CollectionFeedPageState();
}

class _CollectionFeedPageState extends State<CollectionFeedPage>
    with WidgetsBindingObserver {
  CollectionApiService get _apiService => AppServices.collection;

  List<PlantCollection> _collections = [];
  bool _isLoading = true;
  String? _errorMessage;

  Timer? _pollingTimer;
  bool _isTabVisible = false;
  bool _isAppResumed = true;

  int? get _currentUserId => AuthState.instance.user?.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadCollections();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPollingState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
    _syncPollingState();
  }

  /// Menyalakan polling 10 detik HANYA jika tab Koleksi sedang terlihat
  /// di IndexedStack, berada di route paling atas, dan aplikasi aktif.
  void _syncPollingState() {
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final shouldPoll = tickerEnabled && isCurrentRoute && _isAppResumed;

    if (shouldPoll && !_isTabVisible) {
      _isTabVisible = true;
      _startPolling();
    } else if (!shouldPoll && _isTabVisible) {
      _isTabVisible = false;
      _stopPolling();
    }
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _silentRefresh(),
    );
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  /// Refresh diam-diam di background setiap 10 detik tanpa menampilkan spinner
  /// agar posisi scroll user tidak lompat saat like dari PWS bertambah.
  Future<void> _silentRefresh() async {
    if (_isLoading || !mounted) return;
    try {
      final data = await _apiService.getCollections();
      if (mounted) {
        setState(() {
          _collections = data;
          _errorMessage = null;
        });
      }
    } catch (_) {
      // Abaikan error sementara saat polling background agar tidak spam toast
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
        showToast(context, 'Postingan berhasil dihapus.');
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  @override
  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NanemAppBar(),
      body: RefreshIndicator(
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
                    AppButton(
                      label: 'Buat Postingan',
                      size: AppButtonSize.sm,
                      onPressed: () async {
                        _stopPolling();
                        final created = await Navigator.of(context)
                            .pushNamed(Routes.collectionForm);
                        _syncPollingState();
                        if (created == true) {
                          _loadCollections();
                        }
                      },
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
                  onTap: () async {
                    _stopPolling();
                    await Navigator.of(context).pushNamed(Routes.profileSearch);
                    _syncPollingState();
                  },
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
                        Icon(AppIcons.search, color: AppColors.muted, size: 20),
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
              const SliverFillRemaining(child: Center(child: AppSpinner()))
            else if (_errorMessage != null)
              SliverFillRemaining(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: AppAlert(
                      message: _errorMessage!,
                      type: MessageType.error,
                    ),
                  ),
                ),
              )
            else if (_collections.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyState(
                    icon: AppIcons.leaf,
                    title: 'Belum ada postingan',
                    text: 'Yahhh, masih belum ada postingan apapun nih.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: 415,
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
    );
  }
}
