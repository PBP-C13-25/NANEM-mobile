import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../models/profile.dart';

/// Profil Pengguna Lain — PIC: Hafidz.
/// Route: Routes.profileUser, arguments: String username (user).
class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key, required this.username});

  final String username;

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late Future<PublicProfileSummary> _profileFuture;
  bool _avatarLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = AppServices.profile.getPublicProfile(widget.username);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NanemAppBar(),
      body: FutureBuilder<PublicProfileSummary>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: AppSpinner());
          }

          if (snapshot.hasError) {
            final msg = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Gagal memuat profil pengguna.';
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                EmptyState(
                  icon: AppIcons.search,
                  title: '@${widget.username}',
                  text: msg,
                ),
              ],
            );
          }

          final userProfile = snapshot.data!;
          final handle = userProfile.username.isNotEmpty
              ? userProfile.username
              : widget.username;
          final photoUrl = userProfile.photo.trim();
          final hasPhoto = photoUrl.isNotEmpty && !_avatarLoadFailed;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DisplayTitle(title: '@$handle'),
              AppCard(
                title: userProfile.displayName,
                text: '@$handle',
                actions: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundImage: hasPhoto
                            ? NetworkImage(photoUrl)
                            : null,
                        onBackgroundImageError: hasPhoto
                            ? (_, _) {
                                if (mounted) {
                                  setState(() => _avatarLoadFailed = true);
                                }
                              }
                            : null,
                        child: !hasPhoto
                            ? Text(
                                userProfile.avatarInitial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          userProfile.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Koleksi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (userProfile.collections.isEmpty)
                const EmptyState(
                  icon: AppIcons.search,
                  title: 'Belum ada koleksi',
                  text: 'Pengguna ini belum memiliki koleksi publik.',
                )
              else
                for (final item in userProfile.collections) ...[
                  AppCard(
                    title: item.title.isNotEmpty
                        ? item.title
                        : 'Koleksi #${item.id}',
                    text: item.createdAt.isNotEmpty
                        ? '@$handle • ${item.createdAt}'
                        : '@$handle',
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}
