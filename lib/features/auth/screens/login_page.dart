import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config.dart';
import '../../../core/widgets/widgets.dart';
import '../widgets/auth_header.dart';

/// Login — PIC: Jihan. Route: Routes.login. Juga tampil di tab Profil untuk guest.
///
/// Dibuka dengan push → setelah berhasil kembali ke halaman sebelumnya
/// (mis. hasil rekomendasi yang mau disimpan). Di tab Profil, halaman ini
/// otomatis berganti jadi Profil Saya.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  bool _loading = false;
  ApiException? _error;
  Timer? _cooldown;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _cooldown?.cancel();
    super.dispose();
  }

  bool get _coolingDown => _cooldown?.isActive ?? false;

  Future<void> _submit() async {
    if (_loading || _coolingDown) return;
    FocusScope.of(context).unfocus();

    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthState.instance.login(_username.text.trim(), _password.text);
      if (!mounted) return;
      showToast(
        context,
        'Selamat datang, ${AuthState.instance.user!.displayName}!',
      );
      if (route != null && !route.isFirst) navigator.pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
      if (error.isRateLimited) {
        // Terkunci: nonaktifkan tombol sebentar
        _cooldown?.cancel();
        _cooldown = Timer(const Duration(seconds: 15), () {
          if (mounted) setState(() {});
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRegister() async {
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    final registered = await navigator.pushNamed(Routes.register);
    // Sudah daftar & langsung masuk → tutup juga halaman login
    if (registered == true && mounted && route != null && !route.isFirst) {
      navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    // Pesan umum: __all__, atau error non-field (429, koneksi, dll.)
    final generalMessage = error?.formError(const ['username', 'password']);

    return Scaffold(
      appBar: const NanemAppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            AuthCard(
              title: 'Masuk',
              subtitle: 'Masuk pakai username dan password kamu.',
              children: [
                if (Config.useMock) ...[
                  const AppAlert(
                    message:
                        'Mode mock. Akun contoh: jihan / nanem123 (user), '
                        'admin / nanem123 (admin).',
                  ),
                  const SizedBox(height: 16),
                ],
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
                          label: 'Username',
                          controller: _username,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                          errorText: error?.fieldError('username'),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? 'Username wajib diisi.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Password',
                          controller: _password,
                          isPassword: true,
                          autofillHints: const [AutofillHints.password],
                          errorText: error?.fieldError('password'),
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Password wajib diisi.'
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                  ),
                ),
                AuthSubmitButton(
                  label: 'Masuk',
                  loading: _loading,
                  onPressed: _coolingDown ? null : _submit,
                ),
                AuthSwitch(
                  text: 'Belum punya akun?',
                  action: 'Daftar',
                  onTap: _loading ? null : _openRegister,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
