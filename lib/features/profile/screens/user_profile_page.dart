import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../../collection/widgets/collection_card.dart';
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

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DisplayTitle(title: '@$handle', ghost: 'Nanem Mobile'),
              AppCard(
                title: userProfile.fullName,
                text: userProfile.bio.isNotEmpty
                    ? userProfile.bio
                    : 'Pengguna NANEM.',
              ),
              const SizedBox(height: 20),
              const Text(
                'Postingan Koleksi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              CollectionCard(postId: 1, ownerUsername: handle),
              const SizedBox(height: 12),
              CollectionCard(postId: 2, ownerUsername: handle),
            ],
          );
        },
      ),
    );
  }
}
