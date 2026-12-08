import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/home_shell.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';
import '../models/profile.dart';

/// Profil Saya (tab Profil) — PIC: Hafidz. User; guest melihat Login.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const Color _oliveGreen = Color(0xFF4F5D3A);
  static const Color _softBorder = Color(0xFFE5E7EB);
  static const Color _mutedText = Color(0xFF6B7280);
  static const Color _badgeBg = Color(0xFFF3F4F6);

  UserProfile? _profile;
  bool _loading = false;
  String? _errorMessage;
  bool _avatarLoadFailed = false;
  String _lastPhotoUrl = '';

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
        _avatarLoadFailed = false;
        _lastPhotoUrl = '';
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
      final nextPhoto = fetched.photo.trim();
      setState(() {
        _profile = fetched;
        if (nextPhoto != _lastPhotoUrl) {
          _lastPhotoUrl = nextPhoto;
          _avatarLoadFailed = false;
        }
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
    await Navigator.of(context).pushNamed(Routes.profileEdit);
    if (!mounted) return;
    await _loadProfile();
  }

  Future<void> _handleLogout() async {
    await AuthState.instance.logout();
  }

  Widget _buildHeaderSection() {
    return const Column(
      children: [
        SizedBox(height: 6),
        Text(
          'Profil Saya',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: _oliveGreen,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Informasi akun dan data diri kamu.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: _mutedText),
        ),
        SizedBox(height: 18),
      ],
    );
  }

  Widget _buildProfileSummaryCard({
    required String displayName,
    required String displayUsername,
    required String photoUrl,
    required int collectionCount,
    required NavigatorState navigator,
  }) {
    final cleanPhoto = photoUrl.trim();
    final hasPhoto = cleanPhoto.isNotEmpty && !_avatarLoadFailed;
    final initialSource = displayName.trim().isNotEmpty
        ? displayName.trim()
        : (displayUsername.trim().isNotEmpty ? displayUsername.trim() : '?');
    final initial = initialSource[0].toUpperCase();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _softBorder),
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
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _softBorder, width: 2),
            ),
            child: CircleAvatar(
              radius: 38,
              backgroundColor: _oliveGreen,
              foregroundColor: Colors.white,
              backgroundImage: hasPhoto ? NetworkImage(cleanPhoto) : null,
              onBackgroundImageError: hasPhoto
                  ? (_, _) {
                      if (mounted) {
                        setState(() => _avatarLoadFailed = true);
                      }
                    }
                  : null,
              child: !hasPhoto
                  ? Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '@$displayUsername',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _mutedText,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: _softBorder),
          const SizedBox(height: 14),
          Text(
            '$collectionCount',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Koleksi Tanaman',
            style: TextStyle(fontSize: 12, color: _mutedText),
          ),
          const SizedBox(height: 18),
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
                label: 'Ganti Password',
                variant: AppButtonVariant.outline,
                onPressed: () => navigator.pushNamed(Routes.password),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthState.instance;
    final navigator = Navigator.of(context);
    final fallbackUsername = auth.user?.username ?? '-';

    final displayUsername = (_profile?.username.isNotEmpty ?? false)
        ? _profile!.username
        : fallbackUsername;
    final displayName = (_profile?.displayName.isNotEmpty ?? false)
        ? _profile!.displayName
        : displayUsername;
    final photoUrl = _profile?.photo ?? '';
    final collections =
        _profile?.collections ?? const <UserProfileCollection>[];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const NanemAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeaderSection(),
            if (_loading && _profile == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: AppSpinner()),
              ),
            if (_errorMessage != null && _profile == null) ...[
              AppAlert(message: _errorMessage!, type: MessageType.error),
              const SizedBox(height: 12),
            ],
            _buildProfileSummaryCard(
              displayName: displayName,
              displayUsername: displayUsername,
              photoUrl: photoUrl,
              collectionCount: collections.length,
              navigator: navigator,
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
            if (kDebugMode) ...[
              const SizedBox(height: 12),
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
              'Koleksi Tanaman',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 12),
            if (collections.isEmpty)
              EmptyState(
                icon: AppIcons.search,
                title: 'Belum ada koleksi',
                text: 'Koleksi milik @$displayUsername akan muncul di sini.',
              )
            else
              for (final item in collections) ...[
                AppCard(
                  title: item.title.isNotEmpty
                      ? item.title
                      : 'Koleksi #${item.id}',
                  text: item.createdAt.isNotEmpty
                      ? '@$displayUsername • ${item.createdAt}'
                      : '@$displayUsername',
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}
