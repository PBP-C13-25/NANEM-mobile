import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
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
  static const int _maxBytes = 2 * 1024 * 1024;
  static const Color _oliveGreen = Color(0xFF4F5D3A);
  static const Color _softBorder = Color(0xFFE5E7EB);
  static const Color _mutedText = Color(0xFF6B7280);
  static const Color _photoBoxBg = Color(0xFFF3F4F6);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _initialFirstName = '';
  String _initialUsername = '';
  String _existingPhotoUrl = '';
  Uint8List? _pickedPhotoBytes;
  String? _pickedPhotoFilename;
  bool _clearPhoto = false;

  bool _loadingInitial = true;
  bool _submitting = false;
  String? _errorMessage;
  String? _usernameErrorText;

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _setInitialIdentity({
    required String firstName,
    required String username,
  }) {
    _initialFirstName = firstName.trim();
    _initialUsername = username.trim();
    _nameController.text = firstName;
    _usernameController.text = username;
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final profile = await AppServices.profile.getMyProfile();
      if (!mounted) return;
      _setInitialIdentity(
        firstName: profile.firstName,
        username: profile.username,
      );
      _existingPhotoUrl = profile.photo.trim();
    } on ApiException catch (e) {
      if (!mounted) return;
      final authUser = AuthState.instance.user;
      _setInitialIdentity(
        firstName: authUser?.firstName ?? '',
        username: authUser?.username ?? '',
      );
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _loadingInitial = false);
      }
    }
  }

  Future<void> _pickPhoto() async {
    setState(() => _errorMessage = null);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.lengthInBytes > _maxBytes) {
        setState(() {
          _errorMessage = 'Ukuran foto maksimal 2 MB.';
        });
        return;
      }

      setState(() {
        _pickedPhotoBytes = bytes;
        _pickedPhotoFilename = picked.name.isNotEmpty
            ? picked.name
            : 'avatar.jpg';
        _clearPhoto = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memilih foto dari galeri.';
      });
    }
  }

  void _removePhoto() {
    setState(() {
      _pickedPhotoBytes = null;
      _pickedPhotoFilename = null;
      _existingPhotoUrl = '';
      _clearPhoto = true;
    });
  }

  Future<void> _save() async {
    if (_submitting) return;

    setState(() {
      _usernameErrorText = null;
      _errorMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
    });

    final auth = AuthState.instance;
    final userId = auth.user?.id;
    final firstName = _nameController.text.trim();
    final username = _usernameController.text.trim();

    try {
      final updated = await AppServices.profile.updateProfile(
        firstName: firstName == _initialFirstName ? null : firstName,
        username: username == _initialUsername ? null : username,
        photoBytes: _pickedPhotoBytes,
        photoFilename: _pickedPhotoFilename,
        clearPhoto: _clearPhoto,
      );
      if (userId != null) {
        auth.updateProfileIdentity(
          userId: userId,
          username: updated.username,
          firstName: updated.firstName,
        );
      }
      if (!mounted) return;
      showToast(
        context,
        'Profil berhasil diperbarui.',
        type: MessageType.success,
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      final fieldErr = e.fieldError('username');
      if (fieldErr != null) {
        setState(() => _usernameErrorText = fieldErr);
      } else {
        setState(() => _errorMessage = e.message);
        showToast(context, e.message, type: MessageType.error);
      }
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

  Widget _buildHeaderSection() {
    return const Column(
      children: [
        SizedBox(height: 6),
        Text(
          'Edit Profil',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: _oliveGreen,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Perbarui informasi akun dan data diri kamu di sini.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: _mutedText),
        ),
        SizedBox(height: 18),
      ],
    );
  }

  Widget _buildPhotoSection() {
    final labelSource = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (_usernameController.text.trim().isNotEmpty
              ? _usernameController.text.trim()
              : '?');
    final initial = labelSource[0].toUpperCase();

    ImageProvider? avatarImage;
    if (_pickedPhotoBytes != null) {
      avatarImage = MemoryImage(_pickedPhotoBytes!);
    } else if (!_clearPhoto && _existingPhotoUrl.isNotEmpty) {
      avatarImage = NetworkImage(_existingPhotoUrl);
    }

    final statusTitle = _pickedPhotoBytes != null
        ? 'Foto baru dipilih'
        : (avatarImage != null ? 'Foto profil aktif' : 'Belum ada foto');
    final statusSubtitle = _pickedPhotoBytes != null
        ? (_pickedPhotoFilename ?? 'Siap disimpan')
        : (avatarImage != null
              ? 'Tersimpan di profil'
              : 'Belum ada file dipilih');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Profil',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _photoBoxBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _softBorder),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: _oliveGreen,
                foregroundColor: Colors.white,
                backgroundImage: avatarImage,
                onBackgroundImageError: avatarImage != null
                    ? (_, _) {
                        if (mounted && _pickedPhotoBytes == null) {
                          setState(() => _existingPhotoUrl = '');
                        }
                      }
                    : null,
                child: avatarImage == null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusSubtitle,
                      style: const TextStyle(fontSize: 12, color: _mutedText),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AppButton(
                          label: 'Pilih Foto Baru',
                          variant: AppButtonVariant.outline,
                          onPressed: _submitting ? null : _pickPhoto,
                        ),
                        if (avatarImage != null)
                          AppButton(
                            label: 'Hapus Foto',
                            variant: AppButtonVariant.ghost,
                            onPressed: _submitting ? null : _removePhoto,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const NanemAppBar(),
      body: _loadingInitial
          ? const Center(child: AppSpinner())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildHeaderSection(),
                  if (_errorMessage != null) ...[
                    AppAlert(message: _errorMessage!, type: MessageType.error),
                    const SizedBox(height: 14),
                  ],
                  Container(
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
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Nama Lengkap',
                          controller: _nameController,
                          hint: 'Masukkan nama lengkap',
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Nama Pengguna (username)',
                          controller: _usernameController,
                          hint: 'Masukkan username',
                          errorText: _usernameErrorText,
                          onChanged: (_) {
                            if (_usernameErrorText != null) {
                              setState(() => _usernameErrorText = null);
                            }
                          },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Username wajib diisi.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        _buildPhotoSection(),
                        const SizedBox(height: 22),
                        AppButton(
                          label: _submitting
                              ? 'Menyimpan...'
                              : 'Simpan Perubahan',
                          loading: _submitting,
                          block: true,
                          onPressed: _submitting ? null : _save,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: const Text(
                            'Batal',
                            style: TextStyle(color: Color(0xFF111827)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hapus Akun',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tindakan ini permanen dan tidak bisa dibatalkan.',
                          style: TextStyle(fontSize: 12, color: _mutedText),
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Hapus Akun Permanen',
                          variant: AppButtonVariant.danger,
                          onPressed: _submitting ? null : _deleteAccount,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
