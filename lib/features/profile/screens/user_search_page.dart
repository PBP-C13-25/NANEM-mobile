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
  late Future<List<PublicProfileSummary>> _resultsFuture;

  @override
  void initState() {
    super.initState();
    _resultsFuture = AppServices.profile.searchUsers('');
  }

  void _onSearchChanged(String value) {
    setState(() {
      _query = value;
      _resultsFuture = AppServices.profile.searchUsers(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);

    return Scaffold(
      appBar: const NanemAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const DisplayTitle(title: 'Cari Pengguna', ghost: 'Nanem Mobile'),
          SearchField(
            hintText: 'Cari berdasarkan username...',
            debounce: const Duration(milliseconds: 350),
            onChanged: _onSearchChanged,
          ),
          const SizedBox(height: 16),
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
                  text: _query.trim().isEmpty
                      ? 'Belum ada pengguna yang cocok.'
                      : 'Tidak ada pengguna dengan kata kunci "$_query".',
                );
              }

              return Column(
                children: [
                  for (final item in items) ...[
                    AppCard(
                      title: item.fullName,
                      text:
                          '@${item.username}${item.bio.isNotEmpty ? ' • ${item.bio}' : ''}',
                      actions: [
                        AppButton(
                          label: 'Lihat Profil',
                          variant: AppButtonVariant.outline,
                          onPressed: () => navigator.pushNamed(
                            Routes.profileUser,
                            arguments: item.username,
                          ),
                        ),
                      ],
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
