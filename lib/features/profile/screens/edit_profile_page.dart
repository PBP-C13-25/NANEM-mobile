import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';

/// Edit Profil — PIC: Hafidz. Route: Routes.profileEdit (user).
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _photoPathController = TextEditingController();

  bool _loadingInitial = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _photoPathController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final profile = await AppServices.profile.getMyProfile();
      if (!mounted) return;
      _firstNameController.text = profile.firstName;
      _lastNameController.text = profile.lastName;
      _usernameController.text = profile.username;
      _bioController.text = profile.bio;
      _photoPathController.text = profile.avatarUrl;
    } on ApiException catch (e) {
      if (!mounted) return;
      _usernameController.text = AuthState.instance.user?.username ?? '';
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _loadingInitial = false);
      }
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await AppServices.profile.updateProfile(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        username: _usernameController.text,
        bio: _bioController.text,
        photoPath: _photoPathController.text,
      );
      if (!mounted) return;
      showToast(
        context,
        'Profil berhasil diperbarui.',
        type: MessageType.success,
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      showToast(context, e.message, type: MessageType.error);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus akun?',
      message: 'Akun dan data profil akan dihapus permanen. Tindakan ini tidak bisa dibatalkan:',
      item: _usernameController.text.trim().isEmpty
          ? AuthState.instance.user?.username
          : '@${_usernameController.text.trim()}',
      confirmLabel: 'Ya, hapus akun',
      danger: true,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await AppServices.profile.deleteAccount();
      await AuthState.instance.logout();
      if (!mounted) return;
      showToast(context, 'Akun berhasil dihapus.', type: MessageType.info);
      Navigator.of(context)
          .pushNamedAndRemoveUntil(Routes.home, (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      showToast(context, e.message, type: MessageType.error);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NanemAppBar(),
      body: _loadingInitial
          ? const Center(child: AppSpinner())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const DisplayTitle(
                    title: 'Edit Profil',
                    ghost: 'Nanem Mobile',
                  ),
                  if (_errorMessage != null) ...[
                    AppAlert(message: _errorMessage!, type: MessageType.error),
                    const SizedBox(height: 14),
                  ],
                  AppTextField(
                    label: 'Nama depan',
                    controller: _firstNameController,
                    hint: 'Masukkan nama depan',
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Nama belakang',
                    controller: _lastNameController,
                    hint: 'Masukkan nama belakang',
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Username',
                    controller: _usernameController,
                    hint: 'Masukkan username',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Username wajib diisi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Bio',
                    controller: _bioController,
                    hint: 'Ceritakan singkat tentang dirimu',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Path / URL Foto Profil',
                    controller: _photoPathController,
                    hint: 'Opsional (path file lokal atau URL foto)',
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: _submitting ? 'Menyimpan...' : 'Simpan Perubahan',
                    loading: _submitting,
                    block: true,
                    onPressed: _submitting ? null : _save,
                  ),
                  const SizedBox(height: 28),
                  AppButton(
                    label: 'Hapus Akun',
                    variant: AppButtonVariant.danger,
                    block: true,
                    onPressed: _submitting ? null : _deleteAccount,
                  ),
                ],
              ),
            ),
    );
  }
}
