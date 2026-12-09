import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';

/// Kartu ringkasan profil: avatar, nama, @username, jumlah koleksi.
/// Dipakai Profil Saya (dengan tombol di [actions]) dan profil pengguna lain.
class ProfileSummaryCard extends StatelessWidget {
  const ProfileSummaryCard({
    super.key,
    required this.displayName,
    required this.username,
    required this.photoUrl,
    required this.collectionCount,
    this.actions = const [],
  });

  final String displayName;
  final String username;
  final String photoUrl;
  final int collectionCount;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final source = displayName.trim().isNotEmpty
        ? displayName.trim()
        : (username.trim().isNotEmpty ? username.trim() : '?');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          ProfileAvatar(photoUrl: photoUrl, initial: source[0].toUpperCase()),
          const SizedBox(height: 14),
          Text(
            displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.hover,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '@$username',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Text(
            '$collectionCount',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Koleksi Tanaman',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (actions.isNotEmpty) ...[const SizedBox(height: 18), ...actions],
        ],
      ),
    );
  }
}

/// Foto profil bulat; jatuh ke huruf awal kalau foto kosong/gagal dimuat.
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.photoUrl,
    required this.initial,
    this.radius = 38,
  });

  final String photoUrl;
  final String initial;
  final double radius;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  bool _failed = false;

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoUrl != widget.photoUrl) _failed = false;
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.photoUrl.trim();
    final hasPhoto = url.isNotEmpty && !_failed;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: CircleAvatar(
        radius: widget.radius,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        backgroundImage: hasPhoto ? NetworkImage(url) : null,
        onBackgroundImageError: hasPhoto
            ? (_, _) {
                if (mounted) setState(() => _failed = true);
              }
            : null,
        child: hasPhoto
            ? null
            : Text(
                widget.initial,
                style: TextStyle(
                  fontSize: widget.radius * 0.63,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

/// Judul halaman profil (h1 + subjudul), sama untuk profil sendiri & orang lain.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 18),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    );
  }
}
