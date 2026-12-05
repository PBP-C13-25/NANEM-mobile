import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../models/plant_collection.dart';
import 'platform_network_image.dart';

class CollectionCard extends StatelessWidget {
  final PlantCollection? post;
  final bool isOwner;
  final VoidCallback? onToggleLike;
  final VoidCallback? onDeleteConfirmed;
  final VoidCallback? onEditSuccess;
  final bool isDetailView;

  // Parameter kompatibilitas placeholder modul Profile
  final int? postId;
  final String? ownerUsername;

  const CollectionCard({
    super.key,
    this.post,
    this.isOwner = false,
    this.onToggleLike,
    this.onDeleteConfirmed,
    this.onEditSuccess,
    this.isDetailView = false,
    this.postId,
    this.ownerUsername,
  });

  String _formatRelativeTime(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inDays >= 30) {
      return '${(diff.inDays / 30).floor()} bulan yang lalu';
    }
    if (diff.inDays >= 1) {
      return '${diff.inDays} hari yang lalu';
    }
    if (diff.inHours >= 1) {
      return '${diff.inHours} jam yang lalu';
    }
    if (diff.inMinutes >= 1) {
      return '${diff.inMinutes} menit yang lalu';
    }
    return 'Baru saja';
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: AppColors.barrier,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        title: const Text(
          'Hapus Postingan?',
          style: TextStyle(
            color: AppColors.danger,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Postingan "${post?.title ?? ''}" akan dihapus permanen dan tidak bisa dikembalikan.',
          style: const TextStyle(color: AppColors.text),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
            ),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDeleteConfirmed?.call();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _openDetail(BuildContext context, int id) async {
    if (isDetailView) return;
    final changed = await Navigator.of(context)
        .pushNamed(Routes.collectionDetail, arguments: id);
    if (changed == true) {
      onEditSuccess?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (post == null) {
      final id = postId ?? 0;
      final username = ownerUsername ?? 'user';
      return GestureDetector(
        onTap: () =>
            Navigator.of(context)
                .pushNamed(Routes.collectionDetail, arguments: id),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Postingan #$id',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '@$username',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }
    final currentPost = post!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isDetailView ? null : () => _openDetail(context, currentPost.id),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto Tanaman (rasio 4:3, radius 12px)
            MouseRegion(
              cursor: isDetailView
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              child: GestureDetector(
                onTap: isDetailView
                    ? null
                    : () => _openDetail(context, currentPost.id),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.box),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: IgnorePointer(
                      child: PlatformNetworkImage(
                        imageUrl: currentPost.photoUrl,
                        fallback: Container(
                          color: AppColors.hover,
                          child: const Icon(
                            AppIcons.leaf,
                            size: 36,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Tombol Like (.btn-like)
            InkWell(
              onTap: onToggleLike,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: currentPost.isLiked
                      ? AppColors.hover
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: currentPost.isLiked
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      currentPost.isLiked
                          ? AppIcons.heartFilled
                          : AppIcons.heart,
                      size: 18,
                      color: currentPost.isLiked
                          ? AppColors.primary
                          : AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${currentPost.totalLikes}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: currentPost.isLiked
                            ? AppColors.primary
                            : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Judul Tanaman (.card-title)
            Text(
              currentPost.title,
              maxLines: isDetailView ? null : 1,
              overflow: isDetailView
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),

            // Deskripsi (.card-desc)
            Text(
              currentPost.description,
              maxLines: isDetailView ? null : 2,
              overflow: isDetailView
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),

            // Nama Pemilik -> Profil User
            GestureDetector(
              onTap: () => Navigator.of(context).pushNamed(
                Routes.profileUser,
                arguments: currentPost.ownerUsername,
              ),
              child: Text(
                currentPost.ownerUsername,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 2),

            // Waktu Relatif (.card-time)
            Text(
              _formatRelativeTime(currentPost.createdAt),
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),

            // Tombol Edit & Hapus (khusus pemilik)
            if (isOwner) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      final updated = await Navigator.of(context).pushNamed(
                        Routes.collectionForm,
                        arguments: currentPost.id,
                      );
                      if (updated == true) {
                        onEditSuccess?.call();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: const Text('Edit', style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _showDeleteDialog(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: const Text('Hapus', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
