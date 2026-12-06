import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/plant_recommendation.dart';
import 'rec_style.dart';

/// Satu info kecil di bawah judul, mis. tanggal atau lokasi.
class DetailMeta {
  const DetailMeta(this.icon, this.text);

  final IconData icon;
  final String text;
}

/// Kepala halaman Hasil & Detail Riwayat (.detail__header di web):
/// link kembali, judul, info kecil, sorotan "Paling cocok", lalu tombol aksi.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.title,
    this.backLabel,
    this.onBack,
    this.meta = const [],
    this.topPlant,
    this.actions,
    this.note,
  });

  final String title;

  /// Link kecil di atas judul (.detail__back), mis. "Semua riwayat".
  final String? backLabel;
  final VoidCallback? onBack;

  final List<DetailMeta> meta;

  /// Tanaman peringkat 1, ditampilkan sebagai sorotan.
  final PlantRecommendation? topPlant;

  /// Tombol aksi di bawah judul (di HP selebar layar, seperti web).
  final Widget? actions;

  /// Catatan kecil di bawah tombol, mis. untuk guest (.result__note).
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final plant = topPlant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (backLabel != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        AppIcons.arrowLeft,
                        size: 16,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        backLabel!,
                        style: const TextStyle(
                          fontSize: 14.4,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Text(
          title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: AppColors.text,
          ),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              for (final item in meta)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 16, color: AppColors.muted),
                    const SizedBox(width: 6),
                    Text(
                      item.text,
                      style: const TextStyle(
                        fontSize: 14.4,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (plant != null) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: RecStyle.highlightBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  const Icon(
                    AppIcons.sprout,
                    size: 18,
                    color: RecStyle.highColor,
                  ),
                  const Text(
                    'Paling cocok:',
                    style: TextStyle(fontSize: 14.4, color: AppColors.muted),
                  ),
                  Text(
                    plant.plantName,
                    style: const TextStyle(
                      fontSize: 14.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    '${formatNumber(plant.matchPercentage, decimals: 0)}%',
                    style: const TextStyle(
                      fontSize: 14.4,
                      fontWeight: FontWeight.w800,
                      color: RecStyle.highColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (actions != null) ...[const SizedBox(height: 16), actions!],
        if (note != null) ...[
          const SizedBox(height: 12),
          DefaultTextStyle.merge(
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.muted,
            ),
            child: note!,
          ),
        ],
      ],
    );
  }
}
