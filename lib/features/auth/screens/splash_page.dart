import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/splash_logo.dart';

/// Splash: cek sesi lalu masuk ke Beranda — PIC: Jihan.
/// restoreSession() memuat token tersimpan lalu memanggil GET /api/auth/me/.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const _logoHold = Duration(milliseconds: 920);

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1320),
  );
  late final Future<void> _session;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _session = AuthState.instance.restoreSession();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _openHome(reduceMotion: MediaQuery.disableAnimationsOf(context));
  }

  Future<void> _openHome({required bool reduceMotion}) async {
    if (reduceMotion) _entrance.value = 1;
    try {
      await Future.wait<void>([
        _session,
        if (!reduceMotion) _playIntro(),
      ], eagerError: true);
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(Routes.home);
  }

  Future<void> _playIntro() async {
    await _entrance.forward().orCancel;
    await Future<void>.delayed(_logoHold);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnimatedBuilder(
      animation: _entrance,
      builder: (context, _) {
        final progress = _entrance.value;
        final bloom = const Interval(
          0,
          0.67,
          curve: Curves.easeOutCubic,
        ).transform(progress);
        final lift = const Interval(
          0.09,
          0.82,
          curve: Curves.easeOutCubic,
        ).transform(progress);
        final wordmark = const Interval(
          0.60,
          0.91,
          curve: Curves.easeOutCubic,
        ).transform(progress);

        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.26 + 0.22 * bloom, -0.85 + 0.31 * bloom),
              radius: 0.70 + 0.62 * bloom,
              colors: [
                Color.lerp(
                  AppColors.background,
                  AppColors.primarySoft,
                  bloom * 0.90,
                )!,
                Color.lerp(AppColors.background, AppColors.sage, bloom * 0.62)!,
                Color.lerp(AppColors.background, AppColors.hover, bloom)!,
                AppColors.background,
              ],
              stops: const [0, 0.40, 0.76, 1],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RepaintBoundary(
                      child: Transform.scale(
                        scale: 0.91 + 0.09 * lift,
                        child: SplashLogo(progress: progress),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Transform.translate(
                      offset: Offset(0, 10 * (1 - wordmark)),
                      child: Opacity(
                        opacity: wordmark,
                        child: const Text(
                          'Nanem',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.25,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
