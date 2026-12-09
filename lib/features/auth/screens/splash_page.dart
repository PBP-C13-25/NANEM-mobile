import 'dart:math' as math;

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
  static const _initialLogoSize = 90.0;
  static const _expandedLogoSize = 168.0;
  static const _lockupLogoSize = 64.0;
  static const _lockupGap = 14.0;
  static const _introMilliseconds = 4200;
  static const _revealEnd = 1320 / _introMilliseconds;
  static const _dockEnd = 2000 / _introMilliseconds;
  static const _wordmarkEnd = 2500 / _introMilliseconds;
  static const _wordmarkStyle = TextStyle(
    color: AppColors.text,
    fontSize: 36,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.25,
    height: 1.08,
  );

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _introMilliseconds),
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
        if (!reduceMotion) _entrance.forward().orCancel,
      ], eagerError: true);
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(Routes.home);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style =
        Theme.of(context).textTheme.bodyMedium?.merge(_wordmarkStyle) ??
        _wordmarkStyle;
    final measure = TextPainter(
      text: TextSpan(text: 'Nanem', style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final wordmarkWidth = measure.width.ceilToDouble();
    final wordmarkHeight = measure.height;
    measure.dispose();

    final lockupWidth = _lockupLogoSize + _lockupGap + wordmarkWidth;
    final stageWidth = math.max(_expandedLogoSize, lockupWidth);
    final stageHeight = math.max(_expandedLogoSize, wordmarkHeight);
    final lockupLeft = (stageWidth - lockupWidth) / 2;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: stageWidth,
                height: stageHeight,
                child: AnimatedBuilder(
                  animation: _entrance,
                  child: Text('Nanem', style: style),
                  builder: (context, wordmark) {
                    final progress = _entrance.value;
                    final reveal = const Interval(
                      0,
                      _revealEnd,
                    ).transform(progress);
                    final zoom = const Interval(
                      0,
                      _revealEnd,
                      curve: Curves.easeOutCubic,
                    ).transform(progress);
                    final dock = const Interval(
                      _revealEnd,
                      _dockEnd,
                      curve: Curves.easeInOutCubic,
                    ).transform(progress);
                    // Sisa waktu intro menahan logo dan wordmark yang sudah utuh.
                    final wordmarkOpacity = const Interval(
                      _dockEnd,
                      _wordmarkEnd,
                      curve: Curves.easeOutCubic,
                    ).transform(progress);
                    final logoSize =
                        _initialLogoSize +
                        (_expandedLogoSize - _initialLogoSize) * zoom -
                        (_expandedLogoSize - _lockupLogoSize) * dock;
                    final centerX = stageWidth / 2;
                    final lockupCenterX = lockupLeft + _lockupLogoSize / 2;
                    final logoCenterX =
                        centerX + (lockupCenterX - centerX) * dock;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: logoCenterX - logoSize / 2,
                          top: (stageHeight - logoSize) / 2,
                          width: logoSize,
                          height: logoSize,
                          child: RepaintBoundary(
                            child: SplashLogo(progress: reveal),
                          ),
                        ),
                        Positioned(
                          left: lockupLeft + _lockupLogoSize + _lockupGap,
                          top: (stageHeight - wordmarkHeight) / 2,
                          child: Transform.translate(
                            offset: Offset(5 * (1 - wordmarkOpacity), 0),
                            child: Opacity(
                              opacity: wordmarkOpacity,
                              child: wordmark,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
