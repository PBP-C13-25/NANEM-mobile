import '../../../core/api/json_utils.dart';

const Map<String, String> wateringChoices = {
  'daily': 'Setiap hari',
  'every_2_3_days': '2-3 hari sekali',
  'weekly': 'Seminggu sekali',
  'biweekly': 'Dua minggu sekali',
  'when_dry': 'Saat media bagian atas kering',
};

const Map<String, String> fertilizingChoices = {
  'weekly': 'Seminggu sekali',
  'biweekly': 'Dua minggu sekali',
  'monthly': 'Sebulan sekali',
  'every_3_months': 'Tiga bulan sekali',
  'as_needed': 'Sesuai fase tumbuh',
  'none': 'Tidak perlu rutin',
};

enum GuideFilter {
  all('', 'Semua'),
  exists('ada', 'Sudah ada'),
  missing('belum', 'Belum ada');

  const GuideFilter(this.param, this.label);

  final String param;
  final String label;
}

class CultivationGuide {
  const CultivationGuide({
    required this.id,
    required this.plantId,
    required this.steps,
    required this.wateringFrequency,
    required this.wateringLabel,
    required this.fertilizingFrequency,
    required this.fertilizingLabel,
    required this.isHarvestable,
    required this.harvestLabel,
    this.wateringNote = '',
    this.fertilizingNote = '',
    this.harvestDaysMin,
    this.harvestDaysMax,
    this.harvestNote = '',
    this.updatedAt,
  });

  factory CultivationGuide.fromJson(Map<String, dynamic> json) {
    final watering = asStringOrNull(json['watering_frequency']) ?? 'when_dry';
    final fertilizing =
        asStringOrNull(json['fertilizing_frequency']) ?? 'as_needed';
    return CultivationGuide(
      id: asInt(json['id']),
      plantId: asInt(json['plant_id']),
      steps: asList(json['planting_steps'])
          .map((step) => step.toString().trim())
          .where((step) => step.isNotEmpty)
          .toList(),
      wateringFrequency: watering,
      wateringLabel:
          asStringOrNull(json['watering_frequency_label']) ??
          wateringChoices[watering] ??
          watering,
      wateringNote: asStringOrNull(json['watering_note']) ?? '',
      fertilizingFrequency: fertilizing,
      fertilizingLabel:
          asStringOrNull(json['fertilizing_frequency_label']) ??
          fertilizingChoices[fertilizing] ??
          fertilizing,
      fertilizingNote: asStringOrNull(json['fertilizing_note']) ?? '',
      isHarvestable: json['is_harvestable'] != false,
      harvestDaysMin: asIntOrNull(json['harvest_days_min']),
      harvestDaysMax: asIntOrNull(json['harvest_days_max']),
      harvestLabel: asStringOrNull(json['harvest_label']) ?? '',
      harvestNote: asStringOrNull(json['harvest_note']) ?? '',
      updatedAt: asDateOrNull(json['updated_at']),
    );
  }

  final int id;
  final int plantId;
  final List<String> steps;
  final String wateringFrequency;
  final String wateringLabel;
  final String wateringNote;
  final String fertilizingFrequency;
  final String fertilizingLabel;
  final String fertilizingNote;
  final bool isHarvestable;
  final int? harvestDaysMin;
  final int? harvestDaysMax;
  final String harvestLabel;
  final String harvestNote;
  final DateTime? updatedAt;
}

class GuideDraft {
  const GuideDraft({
    required this.steps,
    required this.wateringFrequency,
    required this.fertilizingFrequency,
    required this.isHarvestable,
    this.wateringNote = '',
    this.fertilizingNote = '',
    this.harvestDaysMin,
    this.harvestDaysMax,
    this.harvestNote = '',
  });

  final List<String> steps;
  final String wateringFrequency;
  final String wateringNote;
  final String fertilizingFrequency;
  final String fertilizingNote;
  final bool isHarvestable;
  final int? harvestDaysMin;
  final int? harvestDaysMax;
  final String harvestNote;

  Map<String, dynamic> toJson() => {
    'planting_steps': steps,
    'watering_frequency': wateringFrequency,
    'watering_note': wateringNote,
    'fertilizing_frequency': fertilizingFrequency,
    'fertilizing_note': fertilizingNote,
    'is_harvestable': isHarvestable,
    'harvest_days_min': harvestDaysMin,
    'harvest_days_max': harvestDaysMax,
    'harvest_note': harvestNote,
  };
}

class GuideResult {
  const GuideResult({
    required this.plantId,
    required this.plantName,
    this.guide,
  });

  factory GuideResult.fromJson(Map<String, dynamic> json) {
    final plant = asMap(json['plant']);
    final guide = json['guide'];
    return GuideResult(
      plantId: asInt(plant['id']),
      plantName: asStringOrNull(plant['name']) ?? '',
      guide: guide is Map ? CultivationGuide.fromJson(asMap(guide)) : null,
    );
  }

  final int plantId;
  final String plantName;
  final CultivationGuide? guide;
}

class GuideListItem {
  const GuideListItem({
    required this.id,
    required this.name,
    required this.hasGuide,
    this.scientificName = '',
    this.categoryLabel = '',
    this.guideUpdatedAt,
  });

  factory GuideListItem.fromJson(Map<String, dynamic> json) => GuideListItem(
    id: asInt(json['id']),
    name: asStringOrNull(json['name']) ?? '',
    scientificName: asStringOrNull(json['scientific_name']) ?? '',
    categoryLabel: asStringOrNull(json['category_label']) ?? '',
    hasGuide: json['has_guide'] == true,
    guideUpdatedAt: asDateOrNull(json['guide_updated_at']),
  );

  final int id;
  final String name;
  final String scientificName;
  final String categoryLabel;
  final bool hasGuide;
  final DateTime? guideUpdatedAt;
}

class GuideSummary {
  const GuideSummary({
    required this.total,
    required this.withGuide,
    required this.withoutGuide,
  });

  factory GuideSummary.fromJson(Map<String, dynamic> json) => GuideSummary(
    total: asInt(json['total']),
    withGuide: asInt(json['with_guide']),
    withoutGuide: asInt(json['without_guide']),
  );

  final int total;
  final int withGuide;
  final int withoutGuide;
}

class GuideListResult {
  const GuideListResult({required this.summary, required this.plants});

  factory GuideListResult.fromJson(Map<String, dynamic> json) =>
      GuideListResult(
        summary: GuideSummary.fromJson(asMap(json['summary'])),
        plants: asList(json['plants'])
            .map((item) => GuideListItem.fromJson(asMap(item)))
            .toList(),
      );

  final GuideSummary summary;
  final List<GuideListItem> plants;
}
