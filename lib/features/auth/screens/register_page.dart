import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';
import '../widgets/auth_header.dart';

/// Daftar — PIC: Jihan. Route: Routes.register.
/// Berhasil = langsung masuk, lalu kembali dengan hasil `true`.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _username = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();

  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _username.dispose();
    _password1.dispose();
    _password2.dispose();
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
      await AuthState.instance.register(
        firstName: _firstName.text.trim(),
        username: _username.text.trim(),
        password1: _password1.text,
        password2: _password2.text,
      );
      if (!mounted) return;
      showToast(context, 'Akun berhasil dibuat. Selamat datang!');
      navigator.pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? '$label wajib diisi.' : null;

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final generalMessage = error?.formError(const [
      'first_name',
      'username',
      'password1',
      'password2',
    ]);

    return Scaffold(
      appBar: const NanemAppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            AuthCard(
              title: 'Buat Akun',
              subtitle: 'Daftar gratis untuk mulai dapat rekomendasi tanaman.',
              children: [
                if (generalMessage != null) ...[
                  AppAlert(message: generalMessage, type: MessageType.error),
                  const SizedBox(height: 16),
                ],
                Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      children: [
                        AppTextField(
                          label: 'Nama',
                          controller: _firstName,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.givenName],
                          errorText: error?.fieldError('first_name'),
                          validator: (value) => _required(value, 'Nama'),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Username',
                          controller: _username,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newUsername],
                          errorText: error?.fieldError('username'),
                          validator: (value) => _required(value, 'Username'),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Password',
                          controller: _password1,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          helperText: 'Minimal 8 karakter, tidak hanya angka, dan tidak mirip username.',
                          errorText: error?.fieldError('password1'),
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Password wajib diisi.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Ulangi password',
                          controller: _password2,
                          isPassword: true,
                          errorText: error?.fieldError('password2'),
                          validator: (value) => value != _password1.text
                              ? 'Kedua password tidak sama.'
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                  ),
                ),
                AuthSubmitButton(
                  label: 'Daftar',
                  loading: _loading,
                  onPressed: _submit,
                ),
                AuthSwitch(
                  text: 'Sudah punya akun?',
                  action: 'Masuk',
                  onTap: _loading ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
