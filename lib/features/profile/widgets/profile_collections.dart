import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../../collection/models/plant_collection.dart';
import '../../collection/widgets/collection_card.dart';

/// Daftar koleksi di halaman profil, pakai CollectionCard yang sama dengan
/// feed (foto, suka, Edit/Hapus untuk pemilik) — seperti di web.
///
/// API profil hanya mengirim id/judul/foto, jadi data lengkap diambil dari
/// API koleksi lalu disaring sesuai [collectionIds].
class ProfileCollections extends StatefulWidget {
  const ProfileCollections({
    super.key,
    required this.collectionIds,
    this.isOwner = false,
    this.onChanged,
  });

  final List<int> collectionIds;

  /// true di Profil Saya: tombol Edit/Hapus tampil di kartu.
  final bool isOwner;

  /// Dipanggil setelah koleksi dihapus/diedit (mis. untuk muat ulang profil).
  final VoidCallback? onChanged;

  @override
  State<ProfileCollections> createState() => _ProfileCollectionsState();
}

class _ProfileCollectionsState extends State<ProfileCollections> {
  List<PlantCollection> _items = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProfileCollections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collectionIds.join(',') != widget.collectionIds.join(',')) {
      _load();
    }
  }

  Future<void> _load() async {
    final ids = widget.collectionIds;
    if (ids.isEmpty) {
      setState(() {
        _items = const [];
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final service = AppServices.collection;
      final all = await service.getCollections();
      final byId = {for (final item in all) item.id: item};
      final result = <PlantCollection>[];
      for (final id in ids) {
        final found = byId[id] ?? await _tryDetail(id);
        if (found != null) result.add(found);
      }
      if (!mounted) return;
      setState(() => _items = result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<PlantCollection?> _tryDetail(int id) async {
    try {
      return await AppServices.collection.getCollectionDetail(id);
    } on ApiException {
      return null;
    }
  }

  Future<void> _toggleLike(PlantCollection post) async {
    final prevLiked = post.isLiked;
    final prevLikes = post.totalLikes;
    setState(() {
      post.isLiked = !prevLiked;
      post.totalLikes += prevLiked ? -1 : 1;
    });
    try {
      final res = await AppServices.collection.toggleLike(post.id);
      if (!mounted) return;
      setState(() {
        post.isLiked = res['is_liked'];
        post.totalLikes = res['like_count'];
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        post.isLiked = prevLiked;
        post.totalLikes = prevLikes;
      });
      showApiError(context, error);
    }
  }

  Future<void> _delete(int id) async {
    try {
      await AppServices.collection.deleteCollection(id);
      if (!mounted) return;
      setState(() => _items = [..._items]..removeWhere((c) => c.id == id));
      showToast(context, 'Postingan berhasil dihapus.');
      widget.onChanged?.call();
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  Future<void> _edited() async {
    await _load();
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: AppSpinner()),
      );
    }

    if (_error != null && _items.isEmpty) {
      return AppAlert(message: _error!, type: MessageType.error);
    }

    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Text(
          'Yahhh, masih belum ada postingan apapun nih.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.muted),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final post in _items) ...[
          CollectionCard(
            post: post,
            isOwner: widget.isOwner,
            onToggleLike: () => _toggleLike(post),
            onDeleteConfirmed: () => _delete(post.id),
            onEditSuccess: _edited,
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
