import 'package:material_ui/material_ui.dart';

import '../../../app/home_shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/widgets.dart';

/// Beranda NANEM, terbuka untuk semua pengguna.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NanemAppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_HomeHero(), SizedBox(height: 28), _HowItWorks()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) {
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
              child: Text.rich(
                TextSpan(
                  text: 'Bingung mau nanam apa? ',
                  children: [
                    TextSpan(
                      text: 'Mulai dari tempatmu.',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ],
                ),
                style: titleStyle,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Temukan tanaman yang cocok dengan lingkunganmu, lalu rawat dengan panduan budidaya.',
              style: textTheme.bodyLarge?.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Temukan tanamanmu',
              icon: AppIcons.sprout,
              size: AppButtonSize.lg,
              onPressed: () => HomeShell.goTo(context, AppTab.recommendation),
            ),
            const SizedBox(height: 22),
            const Divider(height: 1),
            const SizedBox(height: 18),
            const _PlaceToPlant(),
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
          child: _HeroMilestone(icon: AppIcons.mapPin, label: 'Tempatmu'),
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
          description: 'Lihat tanaman yang sesuai dengan kondisi tempatmu.',
        ),
        const Divider(height: 16),
        const _HomeStep(
          icon: AppIcons.bookOpen,
          title: 'Kenali dan rawat',
          description: 'Buka katalog dan ikuti panduan budidaya.',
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
