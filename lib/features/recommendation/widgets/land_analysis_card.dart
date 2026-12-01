import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/environment_data.dart';
import 'rec_style.dart';

/// Kartu "Analisis lahan": 3 kotak cuaca berwarna + info lahan.
/// Dipakai di Hasil Rekomendasi dan Detail Riwayat (sama dengan web, tampilan HP).
class LandAnalysisCard extends StatelessWidget {
  const LandAnalysisCard({
    super.key,
    required this.environment,
    required this.latitude,
    required this.longitude,
    required this.landArea,
    required this.mediumLabel,
    this.periodStart,
    this.periodEnd,
  });

  final EnvironmentData environment;
  final double latitude;
  final double longitude;
  final double landArea;
  final String mediumLabel;

  /// Rentang tanggal cuaca (khusus detail riwayat). Kosong = tidak ditampilkan.
  final DateTime? periodStart;
  final DateTime? periodEnd;

  @override
  Widget build(BuildContext context) {
    // "Rata-rata cuaca 91 hari terakhir (13 Agu – 12 Nov 2026) · sumber Open-Meteo"
    final days = environment.periodDays ?? 90;
    final start = periodStart;
    final end = periodEnd;
    final range = start == null || end == null
        ? ''
        : ' (${formatDayMonth(start)} – ${formatDate(end)})';
    final caption =
        'Rata-rata cuaca $days hari terakhir$range · sumber Open-Meteo';

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Analisis lahan',
            style: TextStyle(
              fontSize: 18.4,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(fontSize: 13.8, color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          // Skala penuh meter mengikuti web: 40 °C, 100 %, 20 mm/hari
          _StatTile(
            icon: AppIcons.thermometer,
            label: 'Suhu',
            value: formatNumber(environment.temperature),
            unit: '°C',
            tag: environment.temperatureLabel,
            fraction: environment.temperature / 40,
            color: RecStyle.tempColor,
            background: RecStyle.tempBg,
          ),
          const SizedBox(height: 10),
          _StatTile(
            icon: AppIcons.droplets,
            label: 'Kelembapan',
            value: formatNumber(environment.humidity),
            unit: '%',
            tag: environment.humidityLabel,
            fraction: environment.humidity / 100,
            color: RecStyle.humidityColor,
            background: RecStyle.humidityBg,
          ),
          const SizedBox(height: 10),
          _StatTile(
            icon: AppIcons.cloudRain,
            label: 'Curah hujan',
            value: formatNumber(environment.rainfall),
            unit: 'mm/hari',
            tag: environment.rainfallLabel,
            fraction: environment.rainfall / 20,
            color: RecStyle.rainColor,
            background: RecStyle.rainBg,
          ),
          const SizedBox(height: 18),
          // .facts: daftar info lahan dengan garis pemisah
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          _FactRow(
            icon: AppIcons.mapPin,
            label: 'Lokasi',
            value:
                '${formatNumber(latitude, decimals: 4)} / ${formatNumber(longitude, decimals: 4)}',
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          _FactRow(
            icon: AppIcons.maximize,
            label: 'Luas lahan',
            value: '${formatNumber(landArea, decimals: 2)} m²',
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          _FactRow(
            icon: AppIcons.layers,
            label: 'Media tanam',
            value: mediumLabel,
          ),
        ],
      ),
    );
  }
}

/// Satu kotak cuaca (.stat), versi HP: ikon | label, nilai, meter | label kondisi.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.fraction,
    required this.color,
    required this.background,
    this.tag,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String? tag;
  final double fraction;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.muted,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    text: value,
                    children: [
                      TextSpan(
                        text: ' $unit',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 21.6,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 4,
                    child: Stack(
                      children: [
                        Container(color: Colors.white.withAlpha(230)),
                        FractionallySizedBox(
                          widthFactor: fraction.clamp(0.0, 1.0),
                          heightFactor: 1,
                          child: Container(color: color.withAlpha(191)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (tag != null) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                tag!,
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 14.7, color: AppColors.muted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14.7,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
