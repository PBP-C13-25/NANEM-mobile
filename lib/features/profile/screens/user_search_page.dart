import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../models/profile.dart';

/// Cari Pengguna — PIC: Hafidz. Route: Routes.profileSearch (user).
/// Dibuka dari Feed Koleksi (Zhafira).
class UserSearchPage extends StatefulWidget {
  const UserSearchPage({super.key});

  @override
  State<UserSearchPage> createState() => _UserSearchPageState();
}

class _UserSearchPageState extends State<UserSearchPage> {
  String _query = '';
  Future<List<PublicProfileSummary>>? _resultsFuture;

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    setState(() {
      _query = value;
      _resultsFuture = trimmed.isEmpty
          ? null
          : AppServices.profile.searchUsers(trimmed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final trimmedQuery = _query.trim();

    return Scaffold(
      appBar: const NanemAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const DisplayTitle(title: 'Cari Pengguna'),
          SearchField(
            hintText: 'Cari berdasarkan username...',
            debounce: const Duration(milliseconds: 350),
            onChanged: _onSearchChanged,
          ),
          const SizedBox(height: 16),
          if (trimmedQuery.isEmpty || _resultsFuture == null)
            const EmptyState(
              icon: AppIcons.search,
              title: 'Ketik username untuk mencari',
              text: 'Masukkan nama pengguna untuk mulai mencari profil.',
            )
          else
            FutureBuilder<List<PublicProfileSummary>>(
              future: _resultsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: AppSpinner()),
                  );
                }

                if (snapshot.hasError) {
                  final msg = snapshot.error is ApiException
                      ? (snapshot.error as ApiException).message
                      : 'Gagal mencari pengguna.';
                  return AppAlert(message: msg, type: MessageType.error);
                }

                final items = snapshot.data ?? const <PublicProfileSummary>[];
                if (items.isEmpty) {
                  return EmptyState(
                    icon: AppIcons.search,
                    title: 'Pengguna tidak ditemukan',
                    text:
                        'Tidak ada pengguna dengan kata kunci "$trimmedQuery".',
                  );
                }

                return Column(
                  children: [
                    for (final item in items) ...[
                      InkWell(
                        onTap: () => navigator.pushNamed(
                          Routes.profileUser,
                          arguments: item.username,
                        ),
                        child: AppCard(
                          title: item.displayName,
                          text: '@${item.username}',
                          actions: [
                            CircleAvatar(
                              radius: 20,
                              backgroundImage: item.photo.trim().isNotEmpty
                                  ? NetworkImage(item.photo.trim())
                                  : null,
                              child: item.photo.trim().isEmpty
                                  ? Text(
                                      item.avatarInitial,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
