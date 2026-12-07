import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/nanem_app_bar.dart';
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
  int? _errorStatusCode;
  String? _errorMessage;

  int? get _currentUserId => AuthState.instance.user?.id;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final post = await _apiService.getCollectionDetail(widget.postId);
      if (mounted) {
        setState(() => _post = post);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _errorStatusCode = error.statusCode;
          _errorMessage = error.statusCode == 404
              ? 'Postingan tidak ditemukan.'
              : error.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleToggleLike() async {
    if (_post == null) return;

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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(_hasChanged);
        }
      },
      child: Scaffold(
        appBar: const NanemAppBar(),
        body: _isLoading
            ? const Center(child: AppSpinner())
            : _post == null || _errorMessage != null
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: AppAlert(
                    message: _errorStatusCode == 404
                        ? 'Postingan tidak ditemukan.'
                        : (_errorMessage ?? 'Terjadi kesalahan memuat data.'),
                    type: MessageType.error,
                  ),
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
      ),
    );
  }
}
