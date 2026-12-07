import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';

/// Ganti Password — PIC: Jihan. Sama dengan change_password.html di web.
/// Route: Routes.password (user).
/// Dibuka dari menu Profil Saya (Hafidz). Sesi tetap aktif setelah berhasil.
class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});

  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _oldPassword = TextEditingController();
  final _newPassword1 = TextEditingController();
  final _newPassword2 = TextEditingController();

  bool _loading = false;
  ApiException? _error;

  static const _fields = ['old_password', 'new_password1', 'new_password2'];

  /// help_text bawaan Django untuk password baru (sama persis dengan web).
  static const _passwordRules = [
    'Sandi anda tidak dapat terlalu mirip terhadap informasi pribadi anda.',
    'Kata sandi Anda harus memuat setidaknya 8 karakter.',
    'Sandi anda tidak dapat berupa sandi umum digunakan.',
    'Sandi anda tidak bisa sepenuhnya numerik.',
  ];

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword1.dispose();
    _newPassword2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();

    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final navigator = Navigator.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final message = await AuthState.instance.changePassword(
        oldPassword: _oldPassword.text,
        newPassword1: _newPassword1.text,
        newPassword2: _newPassword2.text,
      );
      if (!mounted) return;
      showToast(context, message);
      navigator.pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.isUnauthorized) {
        showApiError(context, error);
      } else {
        setState(() => _error = error); // tampil di form, seperti web
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final generalMessage = error?.formError(_fields);

    return Scaffold(
      appBar: const NanemAppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
          children: [
            AppCard(
              title: 'Ganti Password',
              text: 'Masukkan password lama, lalu buat password baru.',
              footer: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: const Text('Kembali ke profil'),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (generalMessage != null) ...[
                    AppAlert(message: generalMessage, type: MessageType.error),
                    const SizedBox(height: 16),
                  ],
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        AppTextField(
                          label: 'Sandi lama',
                          controller: _oldPassword,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.password],
                          errorText: error?.fieldError('old_password'),
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Sandi lama wajib diisi.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Sandi baru',
                          controller: _newPassword1,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          helperItems: _passwordRules,
                          errorText: error?.fieldError('new_password1'),
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Sandi baru wajib diisi.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Konfirmasi sandi baru',
                          controller: _newPassword2,
                          isPassword: true,
                          helperText: 'Masukkan sandi yang sama seperti sebelumnya, untuk verifikasi.',
                          errorText: error?.fieldError('new_password2'),
                          validator: (value) => value != _newPassword1.text
                              ? 'Kedua sandi tidak sama.'
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Simpan Password Baru',
                    block: true,
                    loading: _loading,
                    onPressed: _submit,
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
