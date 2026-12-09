import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/plant_recommendation.dart';
import 'rec_style.dart';

/// Satu tanaman di daftar rekomendasi (.plant di web, tampilan HP).
/// Warna mengikuti tingkat kecocokan; peringkat 1 diberi latar hijau lembut.
/// Badge yang datanya kosong (riwayat lama) otomatis disembunyikan.
class PlantRecommendationCard extends StatelessWidget {
  const PlantRecommendationCard({
    super.key,
    required this.plant,
    required this.rank,
    this.onTap,
  });

  final PlantRecommendation plant;

  /// Peringkat dari server (1 = paling cocok).
  final int rank;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (color, soft) = RecStyle.tier(plant.matchPercentage);
    final top = rank == 1;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: top ? RecStyle.topBorder : AppColors.border),
    );
    final tags = _tags();

    return Material(
      color: top ? RecStyle.topBg : AppColors.surface,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: soft,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$rank',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plant.plantName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        if (plant.scientificName != null)
                          Text(
                            plant.scientificName!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${formatNumber(plant.matchPercentage, decimals: 0)}%',
                    style: TextStyle(
                      fontSize: 17.6,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      AppIcons.chevronRight,
                      size: 20,
                      color: AppColors.muted,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (plant.matchPercentage / 100).clamp(0.0, 1.0),
                  minHeight: 6,
                  color: color,
                  backgroundColor: soft,
                ),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: tags),
              ],
              if (plant.reasons.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final reason in plant.reasons)
                  _ReasonRow(reason: reason, matchColor: color),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _tags() {
    final care = plant.careLevel?.toLowerCase();
    final (careBg, careText) = switch (care) {
      'low' => (RecStyle.highSoft, RecStyle.highColor),
      'medium' || 'moderate' => (RecStyle.midSoft, RecStyle.careMediumText),
      'high' => (RecStyle.dangerSoft, RecStyle.careHighText),
      _ => (RecStyle.tagBg, AppColors.muted),
    };

    return [
      if (plant.hasCriteria)
        _Tag(
          icon: plant.allCriteriaMatched ? AppIcons.check : null,
          text: '${plant.matchedCount}/${plant.criteriaCount} kriteria sesuai',
          background: plant.allCriteriaMatched
              ? AppColors.primarySoft
              : RecStyle.criteriaBg,
          foreground: plant.allCriteriaMatched
              ? AppColors.primary
              : RecStyle.criteriaText,
        ),
      if (plant.careLevelLabel != null)
        _Tag(
          icon: AppIcons.leaf,
          text: 'Perawatan ${plant.careLevelLabel!.toLowerCase()}',
          background: careBg,
          foreground: careText,
        ),
      if (plant.indoor == true)
        const _Tag(
          icon: AppIcons.home,
          text: 'Bisa di dalam ruangan',
          background: RecStyle.humidityBg,
          foreground: RecStyle.humidityColor,
        ),
      if (plant.indoor == false)
        const _Tag(
          icon: AppIcons.sun,
          text: 'Luar ruangan',
          background: RecStyle.tagBg,
          foreground: AppColors.muted,
        ),
    ];
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.text,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
              height: 1.4,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.reason, required this.matchColor});

  final Reason reason;
  final Color matchColor;

  @override
  Widget build(BuildContext context) {
    // matched null = format lama → tampil sebagai centang
    final ok = reason.matched ?? true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(
              ok ? AppIcons.check : AppIcons.x,
              size: 14,
              color: ok ? matchColor : AppColors.danger,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              reason.text,
              style: const TextStyle(
                fontSize: 13.8,
                height: 1.45,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
