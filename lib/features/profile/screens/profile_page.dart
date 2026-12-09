import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/home_shell.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';
import '../models/profile.dart';
import '../widgets/profile_collections.dart';
import '../widgets/profile_summary_card.dart';

/// Profil Saya (tab Profil) — PIC: Hafidz. User; guest melihat Login.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  UserProfile? _profile;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    AuthState.instance.addListener(_handleAuthChanged);
    HomeShell.profileTabSelectCount.addListener(_handleTabSelected);
    _loadProfile();
  }

  @override
  void dispose() {
    AuthState.instance.removeListener(_handleAuthChanged);
    HomeShell.profileTabSelectCount.removeListener(_handleTabSelected);
    super.dispose();
  }

  void _handleAuthChanged() {
    if (!mounted) return;
    _loadProfile();
  }

  void _handleTabSelected() {
    if (!mounted) return;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!AuthState.instance.isLoggedIn) {
      setState(() {
        _profile = null;
        _loading = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final fetched = await AppServices.profile.getMyProfile();
      if (!mounted) return;
      setState(() => _profile = fetched);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEdit() async {
    await Navigator.of(context).pushNamed(Routes.profileEdit);
    if (!mounted) return;
    await _loadProfile();
  }

  Future<void> _handleLogout() async {
    await AuthState.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthState.instance;
    final navigator = Navigator.of(context);
    final fallbackUsername = auth.user?.username ?? '-';

    final username = (_profile?.username.isNotEmpty ?? false)
        ? _profile!.username
        : fallbackUsername;
    final displayName = (_profile?.displayName.isNotEmpty ?? false)
        ? _profile!.displayName
        : username;
    final collections =
        _profile?.collections ?? const <UserProfileCollection>[];

    return Scaffold(
      appBar: const NanemAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const ProfileHeader(
              title: 'Profil Saya',
              subtitle: 'Informasi akun dan data diri kamu.',
            ),
            if (_loading && _profile == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: AppSpinner()),
              ),
            if (_errorMessage != null && _profile == null) ...[
              AppAlert(message: _errorMessage!, type: MessageType.error),
              const SizedBox(height: 12),
            ],
            ProfileSummaryCard(
              displayName: displayName,
              username: username,
              photoUrl: _profile?.photo ?? '',
              collectionCount: collections.length,
              actions: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AppButton(
                      label: 'Edit Profil',
                      icon: AppIcons.pencil,
                      onPressed: _openEdit,
                    ),
                    AppButton(
                      label: 'Ganti Sandi',
                      variant: AppButtonVariant.outline,
                      onPressed: () => navigator.pushNamed(Routes.password),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Logout',
                  variant: AppButtonVariant.danger,
                  block: true,
                  onPressed: _handleLogout,
                ),
              ],
            ),
            if (auth.isStaff) ...[
              const SizedBox(height: 12),
              AppButton(
                label: 'Kelola Tanaman (admin)',
                variant: AppButtonVariant.outline,
                block: true,
                onPressed: () => navigator.pushNamed(Routes.adminPlants),
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Kelola Panduan (admin)',
                variant: AppButtonVariant.outline,
                block: true,
                onPressed: () => navigator.pushNamed(Routes.adminGuides),
              ),
            ],
            const SizedBox(height: 24),
            const ProfileSectionTitle('Koleksi Tanaman'),
            if (_profile != null)
              ProfileCollections(
                collectionIds: [for (final c in collections) c.id],
                isOwner: true,
                onChanged: _loadProfile,
              ),
            const SizedBox(height: 24),
            const ProfileSectionTitle('Koleksi Tanaman'),
            if (_profile != null)
              ProfileCollections(
                collectionIds: [for (final c in collections) c.id],
                isOwner: true,
                onChanged: _loadProfile,
              ),
          ],
        ),
      ),
    );
  }
}
