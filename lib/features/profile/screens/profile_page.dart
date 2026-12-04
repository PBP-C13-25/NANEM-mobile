import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';
import '../../collection/widgets/collection_card.dart';
import '../models/profile.dart';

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
      setState(() {
        _profile = fetched;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).pushNamed(Routes.profileEdit);
    if (!mounted) return;
    if (updated == true) {
      await _loadProfile();
    }
  }

  Future<void> _handleLogout() async {
    await AuthState.instance.logout();
    if (!mounted) return;
    showToast(context, 'Berhasil keluar.', type: MessageType.info);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthState.instance;
    final navigator = Navigator.of(context);
    final fallbackUsername = auth.user?.username ?? '-';

    final displayUsername = (_profile?.username.isNotEmpty ?? false)
        ? _profile!.username
        : fallbackUsername;
    final displayName = (_profile?.fullName.isNotEmpty ?? false)
        ? _profile!.fullName
        : displayUsername;
    final displayBio = (_profile?.bio.isNotEmpty ?? false)
        ? _profile!.bio
        : 'Belum ada bio.';

    return Scaffold(
      appBar: const NanemAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const DisplayTitle(title: 'Profil Saya', ghost: 'Nanem Mobile'),
            if (_loading && _profile == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: AppSpinner()),
              ),
            if (_errorMessage != null && _profile == null) ...[
              AppAlert(message: _errorMessage!, type: MessageType.error),
              const SizedBox(height: 12),
            ],
            AppCard(
              title: displayName,
              text: '@$displayUsername • $displayBio',
              actions: [
                AppButton(
                  label: 'Edit Profil',
                  icon: AppIcons.pencil,
                  onPressed: _openEdit,
                ),
                AppButton(
                  label: 'Cari Pengguna',
                  variant: AppButtonVariant.outline,
                  icon: AppIcons.search,
                  onPressed: () => navigator.pushNamed(Routes.profileSearch),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Ganti Password',
              variant: AppButtonVariant.outline,
              block: true,
              onPressed: () => navigator.pushNamed(Routes.password),
            ),
            if (auth.isStaff) ...[
              const SizedBox(height: 10),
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
            if (kDebugMode) ...[
              const SizedBox(height: 10),
              AppButton(
                label: 'Lihat komponen (dev)',
                variant: AppButtonVariant.ghost,
                block: true,
                onPressed: () => navigator.pushNamed(Routes.devComponents),
              ),
            ],
            const SizedBox(height: 10),
            AppButton(
              label: 'Logout',
              variant: AppButtonVariant.danger,
              block: true,
              onPressed: _handleLogout,
            ),
            const SizedBox(height: 24),
            const Text(
              'Postingan Koleksi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            CollectionCard(postId: 1, ownerUsername: displayUsername),
          ],
        ),
      ),
    );
  }
}
