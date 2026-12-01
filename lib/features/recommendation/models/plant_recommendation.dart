import 'package:json_annotation/json_annotation.dart';

part 'plant_recommendation.g.dart';

/// Satu alasan kecocokan. Format lama berupa string biasa ([matched] = null).
///
/// Sengaja TIDAK memakai json_serializable: satu item bisa berupa teks
/// (riwayat lama) atau objek `{text, matched}`, jadi dibaca manual.
class Reason {
  const Reason({required this.text, this.matched});

  final String text;

  /// true = cocok, false = tidak cocok, null = format lama (tampil sebagai centang).
  final bool? matched;

  factory Reason.fromJson(dynamic json) {
    if (json is String) return Reason(text: json);
    if (json is Map) {
      final matched = json['matched'];
      return Reason(
        text: json['text']?.toString() ?? '',
        matched: matched is bool ? matched : null,
      );
    }
    return Reason(text: json?.toString() ?? '');
  }

  /// Dipakai @JsonKey(fromJson: ...) di [PlantRecommendation.reasons].
  static List<Reason> listFromJson(List<dynamic>? json) =>
      json == null ? const [] : json.map(Reason.fromJson).toList();
}

/// Satu tanaman di `plants` (hasil rekomendasi / detail riwayat).
/// Riwayat lama bisa tidak punya beberapa field, jadi field opsional nullable.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PlantRecommendation {
  const PlantRecommendation({
    required this.plantId,
    required this.plantName,
    required this.matchPercentage,
    this.reasons = const [],
    this.scientificName,
    this.criteriaCount,
    this.matchedCount,
    this.careLevel,
    this.careLevelLabel,
    this.indoor,
    this.category,
    this.categoryLabel,
  });

  factory PlantRecommendation.fromJson(Map<String, dynamic> json) =>
      _$PlantRecommendationFromJson(json);

  final int plantId;

  @JsonKey(defaultValue: '')
  final String plantName;

  @JsonKey(defaultValue: 0.0)
  final double matchPercentage;

  @JsonKey(fromJson: Reason.listFromJson)
  final List<Reason> reasons;

  final String? scientificName;
  final int? criteriaCount;
  final int? matchedCount;
  final String? careLevel;
  final String? careLevelLabel;
  final bool? indoor;
  final String? category;
  final String? categoryLabel;

  bool get hasCriteria => criteriaCount != null && matchedCount != null;

  bool get allCriteriaMatched => hasCriteria && criteriaCount == matchedCount;
}
