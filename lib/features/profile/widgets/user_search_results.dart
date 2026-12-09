import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../models/profile.dart';
import 'profile_summary_card.dart';

/// Hasil cari pengguna (gaya IG), ditampilkan langsung di Feed Koleksi.
/// Mencari ulang setiap [query] berubah.
class UserSearchResults extends StatefulWidget {
  const UserSearchResults({super.key, required this.query});

  final String query;

  @override
  State<UserSearchResults> createState() => _UserSearchResultsState();
}

class _UserSearchResultsState extends State<UserSearchResults> {
  Future<List<PublicProfileSummary>>? _future;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void didUpdateWidget(covariant UserSearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query.trim() != widget.query.trim()) _search();
  }

  void _search() {
    final query = widget.query.trim();
    _future = query.isEmpty ? null : AppServices.profile.searchUsers(query);
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query.trim();
    if (_future == null) return const SizedBox.shrink();

    return FutureBuilder<List<PublicProfileSummary>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: AppSpinner()),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          return AppAlert(
            message: error is ApiException
                ? error.message
                : 'Gagal mencari pengguna.',
            type: MessageType.error,
          );
        }

        final items = snapshot.data ?? const <PublicProfileSummary>[];
        if (items.isEmpty) {
          return EmptyState(
            icon: AppIcons.search,
            title: 'Pengguna tidak ditemukan',
            text: 'Tidak ada pengguna dengan kata kunci "$query".',
          );
        }

        return Column(
          children: [for (final item in items) _UserTile(item: item)],
        );
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.item});

  final PublicProfileSummary item;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: ProfileAvatar(
        photoUrl: item.photo,
        initial: item.avatarInitial,
        radius: 20,
      ),
      title: Text(
        item.username,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
      subtitle: item.displayName != item.username
          ? Text(
              item.displayName,
              style: const TextStyle(color: AppColors.muted),
            )
          : null,
      onTap: () =>
          Navigator.of(context)
              .pushNamed(Routes.profileUser, arguments: item.username),
    );
  }
}
