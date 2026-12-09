import 'package:material_ui/material_ui.dart';

import '../../../app/home_shell.dart';
import '../../../app/routes.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';

/// Beranda NANEM, terbuka untuk semua pengguna.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AuthState.instance;

    return Scaffold(
      appBar: const NanemAppBar(),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sidePadding = constraints.maxWidth < 360 ? 12.0 : 20.0;

            return ListenableBuilder(
              listenable: session,
              builder: (context, _) {
                final displayName = session.user?.displayName;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    sidePadding,
                    20,
                    sidePadding,
                    28,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HomeEntrance(
                            duration: const Duration(milliseconds: 390),
                            child: _HomeHero(displayName: displayName),
                          ),
                          const SizedBox(height: 28),
                          _HomeEntrance(
                            duration: const Duration(milliseconds: 420),
                            delay: const Duration(milliseconds: 110),
                            child: displayName == null
                                ? const _HowItWorks()
                                : const _HomeShortcuts(),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _HomeEntrance extends StatelessWidget {
  const _HomeEntrance({
    required this.duration,
    this.delay = Duration.zero,
    required this.child,
  });

  final Duration duration;
  final Duration delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final total = duration + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, (1 - progress) * 8),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.displayName});

  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final name = displayName;
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 24;
    final actionLabel = name == null ? 'Temukan tanamanmu' : 'Cari Rekomendasi';
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.headlineLarge?.copyWith(
      fontWeight: FontWeight.w800,
      height: 1.12,
      letterSpacing: -0.8,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.hover,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.emptyState),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: name == null
                  ? Text.rich(
                      const TextSpan(
                        text: 'Bingung mau\nnanam apa?\n',
                        children: [
                          TextSpan(
                            text: 'Mulai dari tempatmu.',
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ],
                      ),
                      style: titleStyle,
                    )
                  : Text('Halo, $name!', style: titleStyle),
            ),
            const SizedBox(height: 12),
            Text(
              name == null
                  ? 'Cari rekomendasi sesuai kondisi tempatmu, kenali tanaman di katalog, lalu ikuti panduan budidaya.'
                  : 'Temukan tanaman yang cocok untuk rumahmu.',
              style: textTheme.bodyLarge?.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: largeText ? 'Rekomendasi' : actionLabel,
              icon: largeText ? null : AppIcons.sprout,
              size: AppButtonSize.lg,
              onPressed: () => HomeShell.goTo(context, AppTab.recommendation),
            ),
            if (name == null) ...[
              const SizedBox(height: 22),
              const Divider(height: 1),
              const SizedBox(height: 18),
              const _PlaceToPlant(),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlaceToPlant extends StatelessWidget {
  const _PlaceToPlant();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: _HeroMilestone(
            icon: AppIcons.mapPin,
            label: 'Kondisi tempatmu',
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Icon(AppIcons.chevronRight, color: AppColors.primary),
        ),
        Expanded(
          child: _HeroMilestone(
            icon: AppIcons.sprout,
            label: 'Tanaman yang cocok',
            highlight: true,
          ),
        ),
      ],
    );
  }
}

class _HeroMilestone extends StatelessWidget {
  const _HeroMilestone({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: highlight ? AppColors.primarySoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Icon(icon, size: 24, color: AppColors.primary),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Cara kerja',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        const _HomeStep(
          icon: AppIcons.mapPin,
          title: 'Ceritakan tempatmu',
          description: 'Isi lokasi, luas lahan, dan media tanam.',
        ),
        const Divider(height: 16),
        const _HomeStep(
          icon: AppIcons.sprout,
          title: 'Dapat tanaman yang cocok',
          description: 'NANEM mencocokkan suhu, kelembapan, dan curah hujan dengan kebutuhan tanaman.',
        ),
        const Divider(height: 16),
        const _HomeStep(
          icon: AppIcons.bookOpen,
          title: 'Kenali dan rawat',
          description: 'Masuk untuk membuka katalog dan mengikuti panduan budidaya jika tersedia.',
        ),
      ],
    );
  }
}

class _HomeStep extends StatelessWidget {
  const _HomeStep({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            foregroundColor: AppColors.primary,
            backgroundColor: AppColors.hover,
            child: Icon(icon, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeShortcuts extends StatelessWidget {
  const _HomeShortcuts();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Akses cepat',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        _HomeShortcut(
          icon: AppIcons.bookOpen,
          title: 'Katalog Tanaman',
          subtitle: 'Kenali tanaman dan buka panduan budidaya.',
          onTap: () => HomeShell.goTo(context, AppTab.catalog),
        ),
        const SizedBox(height: 8),
        _HomeShortcut(
          icon: AppIcons.layoutGrid,
          title: 'Koleksi Tanaman',
          subtitle: 'Lihat dan bagikan cerita menanam.',
          onTap: () => HomeShell.goTo(context, AppTab.collections),
        ),
        const SizedBox(height: 8),
        _HomeShortcut(
          icon: AppIcons.history,
          title: 'Riwayat Rekomendasi',
          subtitle: 'Buka kembali rekomendasi yang kamu simpan.',
          onTap: () => Navigator.of(context).pushNamed(Routes.history),
        ),
      ],
    );
  }
}

class _HomeShortcut extends StatelessWidget {
  const _HomeShortcut({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          radius: 19,
          foregroundColor: AppColors.primary,
          backgroundColor: AppColors.hover,
          child: Icon(icon, size: 19),
        ),
        title: Text(
          title,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
        trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
        onTap: onTap,
      ),
    );
  }
}
