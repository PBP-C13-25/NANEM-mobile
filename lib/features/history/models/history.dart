import 'package:json_annotation/json_annotation.dart';

import '../../../core/api/json_converters.dart';
import '../../recommendation/models/recommendation.dart';

part 'history.g.dart';

/// Satu item di daftar riwayat (`GET history/`).
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class HistorySummary {
  const HistorySummary({
    required this.id,
    required this.landName,
    required this.landArea,
    required this.plantingMedium,
    required this.plantingMediumLabel,
    required this.plantCount,
    required this.createdAt,
    this.topPlant,
    this.topMatchPercentage,
  });

  factory HistorySummary.fromJson(Map<String, dynamic> json) =>
      _$HistorySummaryFromJson(json);

  final int id;

  @JsonKey(defaultValue: '')
  final String landName;

  @JsonKey(defaultValue: 0.0)
  final double landArea;

  @JsonKey(defaultValue: '')
  final String plantingMedium;

  /// Dari server; kalau kosong (data lama) diisi dari kode media tanam.
  @JsonKey(readValue: _mediumLabel)
  final String plantingMediumLabel;

  /// Bisa null (riwayat tanpa tanaman / format lama).
  final String? topPlant;

  /// Persen kecocokan tanaman teratas, untuk label "95%" di daftar (seperti web).
  /// Belum ada di Dokumentasi API NANEM; tampil hanya kalau server mengirim
  /// `top_match_percentage`. Selama belum ada, labelnya disembunyikan.
  final double? topMatchPercentage;

  @JsonKey(defaultValue: 0)
  final int plantCount;

  @JsonKey(fromJson: parseLocalDate)
  final DateTime createdAt;

  HistorySummary copyWith({String? landName}) => HistorySummary(
    id: id,
    landName: landName ?? this.landName,
    landArea: landArea,
    plantingMedium: plantingMedium,
    plantingMediumLabel: plantingMediumLabel,
    topPlant: topPlant,
    topMatchPercentage: topMatchPercentage,
    plantCount: plantCount,
    createdAt: createdAt,
  );
}

/// Detail satu riwayat (`GET history/<id>/`).
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class HistoryDetail {
  const HistoryDetail({
    required this.id,
    required this.landName,
    required this.latitude,
    required this.longitude,
    required this.landArea,
    required this.plantingMedium,
    required this.plantingMediumLabel,
    required this.environment,
    required this.plants,
    required this.createdAt,
    this.periodDays,
    this.periodStart,
  });

  factory HistoryDetail.fromJson(Map<String, dynamic> json) =>
      _$HistoryDetailFromJson(json);

  final int id;

  @JsonKey(defaultValue: '')
  final String landName;

  @JsonKey(defaultValue: 0.0)
  final double latitude;

  @JsonKey(defaultValue: 0.0)
  final double longitude;

  @JsonKey(defaultValue: 0.0)
  final double landArea;

  @JsonKey(defaultValue: '')
  final String plantingMedium;

  @JsonKey(readValue: _mediumLabel)
  final String plantingMediumLabel;

  final EnvironmentData environment;

  @JsonKey(defaultValue: <PlantRecommendation>[])
  final List<PlantRecommendation> plants;

  /// Default dari server 90 hari.
  final int? periodDays;

  @JsonKey(fromJson: parseLocalDateOrNull)
  final DateTime? periodStart;

  @JsonKey(fromJson: parseLocalDate)
  final DateTime createdAt;

  HistoryDetail copyWith({String? landName}) => HistoryDetail(
    id: id,
    landName: landName ?? this.landName,
    latitude: latitude,
    longitude: longitude,
    landArea: landArea,
    plantingMedium: plantingMedium,
    plantingMediumLabel: plantingMediumLabel,
    environment: environment,
    plants: plants,
    periodDays: periodDays,
    periodStart: periodStart,
    createdAt: createdAt,
  );
}

/// Respons `POST history/`: `{"id": 34, "created": true}`.
/// created = false → hasil ini sudah pernah disimpan sebelumnya.
@JsonSerializable(createToJson: false)
class SaveHistoryResult {
  const SaveHistoryResult({required this.id, required this.created});

  factory SaveHistoryResult.fromJson(Map<String, dynamic> json) =>
      _$SaveHistoryResultFromJson(json);

  final int id;

  @JsonKey(defaultValue: false)
  final bool created;
}

/// `planting_medium_label` dari server, atau label dari kode kalau kosong.
Object? _mediumLabel(Map<dynamic, dynamic> json, String key) {
  final label = json[key];
  if (label is String && label.isNotEmpty) return label;
  return PlantingMedium.labelOf(json['planting_medium']?.toString() ?? '');
}
