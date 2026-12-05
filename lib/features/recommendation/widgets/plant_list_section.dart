import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../models/plant_recommendation.dart';
import 'plant_recommendation_card.dart';
import 'rec_style.dart';

/// Kartu "Rekomendasi tanaman" (sama dengan plants-rec-card.js di web).
/// Dipakai di Hasil Rekomendasi dan Detail Riwayat:
/// - chip filter kategori, hanya kalau ada > 1 kategori
/// - tampil 5 dulu; "Lihat N lainnya" ↔ "Tampilkan lebih sedikit"
/// - ganti kategori → kembali ke 5 teratas
/// - kosong → "Belum ada yang cocok"
class PlantListSection extends StatefulWidget {
  const PlantListSection({
    super.key,
    required this.plants,
    this.onPlantTap,
    this.onEmptyAction,
    this.emptyActionLabel = 'Coba data lain',
  });

  /// Sudah terurut dari server.
  final List<PlantRecommendation> plants;

  final ValueChanged<PlantRecommendation>? onPlantTap;

  /// Tombol di tampilan kosong, mis. kembali ke form.
  final VoidCallback? onEmptyAction;
  final String emptyActionLabel;

  @override
  State<PlantListSection> createState() => _PlantListSectionState();
}

class _PlantListSectionState extends State<PlantListSection> {
  static const int _initialCount = 5;

  String? _category; // null = Semua
  bool _expanded = false;

  /// kode kategori → label, urut sesuai kemunculan
  Map<String, String> get _categories {
    final result = <String, String>{};
    for (final plant in widget.plants) {
      final code = plant.category;
      if (code != null) {
        result.putIfAbsent(code, () => plant.categoryLabel ?? code);
      }
    }
    return result;
  }

  void _selectCategory(String? code) => setState(() {
    _category = code;
    _expanded = false;
  });

  @override
  Widget build(BuildContext context) {
    final plants = widget.plants;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Rekomendasi tanaman',
                  style: TextStyle(
                    fontSize: 18.4,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              if (plants.isNotEmpty)
                Pill(
                  text: '${plants.length} tanaman',
                  background: AppColors.primarySoft,
                  foreground: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Diurutkan dari yang paling cocok.',
            style: TextStyle(fontSize: 13.8, color: AppColors.muted),
          ),
          if (plants.isEmpty) ...[
            const SizedBox(height: 18),
            EmptyState(
              icon: AppIcons.sprout,
              title: 'Belum ada yang cocok',
              text: 'Tidak ada tanaman yang cocok dengan lahan dan media tanam ini.',
              actionLabel: widget.onEmptyAction == null
                  ? null
                  : widget.emptyActionLabel,
              onAction: widget.onEmptyAction,
            ),
          ] else
            ..._buildList(plants),
        ],
      ),
    );
  }

  List<Widget> _buildList(List<PlantRecommendation> plants) {
    final categories = _categories;
    final filtered = _category == null
        ? plants
        : plants.where((plant) => plant.category == _category).toList();
    final visible = _expanded
        ? filtered
        : filtered.take(_initialCount).toList();
    final extra = filtered.length - _initialCount;

    return [
      if (categories.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChip(
                label: 'Semua',
                active: _category == null,
                onTap: () => _selectCategory(null),
              ),
              for (final entry in categories.entries)
                _FilterChip(
                  label: entry.value,
                  active: _category == entry.key,
                  onTap: () => _selectCategory(entry.key),
                ),
            ],
          ),
        )
      else
        const SizedBox(height: 18),
      for (var i = 0; i < visible.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        PlantRecommendationCard(
          plant: visible[i],
          rank: plants.indexOf(visible[i]) + 1,
          onTap: widget.onPlantTap == null
              ? null
              : () => widget.onPlantTap!(visible[i]),
        ),
      ],
      if (extra > 0) ...[
        const SizedBox(height: 12),
        AppButton(
          label: _expanded ? 'Tampilkan lebih sedikit' : 'Lihat $extra lainnya',
          icon: _expanded ? AppIcons.chevronUp : AppIcons.chevronDown,
          variant: AppButtonVariant.outline,
          block: true,
          onPressed: () => setState(() => _expanded = !_expanded),
        ),
      ],
    ];
  }
}

/// Chip filter kategori (.plants-filter__chip).
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? AppColors.primary : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: active ? AppColors.primary : RecStyle.chipBorder,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.6,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? Colors.white : AppColors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
