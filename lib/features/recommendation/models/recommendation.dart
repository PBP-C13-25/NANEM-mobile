import 'package:json_annotation/json_annotation.dart';

import 'environment_data.dart';
import 'plant_recommendation.dart';
import 'planting_medium.dart';

export 'environment_data.dart';
export 'plant_recommendation.dart';
export 'planting_medium.dart';

part 'recommendation.g.dart';

/// Isi form rekomendasi (body POST recommendations/). Hanya dikirim, tidak dibaca.
@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class RecommendationInput {
  const RecommendationInput({
    required this.landName,
    required this.latitude,
    required this.longitude,
    required this.landArea,
    required this.plantingMedium,
  });

  final String landName;
  final double latitude;
  final double longitude;

  /// m²
  final double landArea;

  /// Kode: `soil` atau `hydroponic`.
  final String plantingMedium;

  Map<String, dynamic> toJson() => _$RecommendationInputToJson(this);
}

/// Hasil rekomendasi (`result` di respons).
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class RecommendationResult {
  const RecommendationResult({
    required this.landName,
    required this.latitude,
    required this.longitude,
    required this.landArea,
    required this.plantingMedium,
    required this.environment,
    required this.plants,
  });

  factory RecommendationResult.fromJson(Map<String, dynamic> json) =>
      _$RecommendationResultFromJson(json);

  @JsonKey(defaultValue: '')
  final String landName;

  final double latitude;
  final double longitude;
  final double landArea;

  @JsonKey(defaultValue: '')
  final String plantingMedium;

  final EnvironmentData environment;

  /// Sudah terurut dari server (paling cocok dulu, maksimal 10).
  @JsonKey(defaultValue: <PlantRecommendation>[])
  final List<PlantRecommendation> plants;

  String get plantingMediumLabel => PlantingMedium.labelOf(plantingMedium);
}

/// Respons lengkap POST recommendations/.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class RecommendationResponse {
  const RecommendationResponse({
    required this.result,
    required this.canSave,
    required this.resultToken,
  });

  factory RecommendationResponse.fromJson(Map<String, dynamic> json) =>
      _$RecommendationResponseFromJson(json);

  final RecommendationResult result;

  /// true kalau sudah login.
  @JsonKey(defaultValue: false)
  final bool canSave;

  /// Hasil yang ditandatangani server, berlaku 1 hari. Guest juga dapat.
  /// Dipakai untuk menyimpan riwayat: POST history/ {"result_token": ...}.
  @JsonKey(defaultValue: '')
  final String resultToken;
}
