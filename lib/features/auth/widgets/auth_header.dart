import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';

/// Kartu form Masuk / Daftar / Ganti Password (.auth versi HP di web):
/// kartu putih membulat, judul hijau di tengah, keterangan abu-abu.
class AuthCard extends StatelessWidget {
  const AuthCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 36),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A1E2814),
            blurRadius: 50,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.4,
              height: 1.45,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 28),
          ...children,
        ],
      ),
    );
  }
}

/// Tombol kirim berbentuk pil, huruf kapital (.auth__submit).
class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 200),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: enabled ? onPressed : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary.withAlpha(
                  loading ? 255 : 128,
                ),
                disabledForegroundColor: Colors.white,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                textStyle: const TextStyle(
                  fontSize: 13.6,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              child: loading
                  ? const AppSpinner(size: 18, color: Colors.white)
                  : Text(label.toUpperCase()),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Belum punya akun? Daftar" di bawah form (.auth__switch-mobile).
class AuthSwitch extends StatelessWidget {
  const AuthSwitch({
    super.key,
    required this.text,
    required this.action,
    required this.onTap,
  });

  final String text;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            style: const TextStyle(fontSize: 14.4, color: AppColors.muted),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(0, 36),
              textStyle: const TextStyle(
                fontSize: 14.4,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}
