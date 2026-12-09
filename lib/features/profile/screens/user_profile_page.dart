import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../models/profile.dart';
import '../widgets/profile_collections.dart';
import '../widgets/profile_summary_card.dart';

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
            final error = snapshot.error;
            final msg = error is ApiException
                ? error.message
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

          final profile = snapshot.data!;
          final username = profile.username.isNotEmpty
              ? profile.username
              : widget.username;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ProfileHeader(
                title: 'Profil Pengguna',
                subtitle: 'Koleksi dan cerita menanam @$username.',
              ),
              ProfileSummaryCard(
                displayName: profile.displayName,
                username: username,
                photoUrl: profile.photo,
                collectionCount: profile.collections.length,
              ),
              const SizedBox(height: 24),
              const ProfileSectionTitle('Koleksi Tanaman'),
              ProfileCollections(
                collectionIds: [for (final c in profile.collections) c.id],
              ),
            ],
          );
        },
      ),
    );
  }
}
