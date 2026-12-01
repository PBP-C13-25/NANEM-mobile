import 'package:json_annotation/json_annotation.dart';

import '../../../core/api/json_converters.dart';

part 'environment_data.g.dart';

/// Data cuaca lokasi (`environment` di respons). JSON-nya bertingkat:
/// `{"raw": {temperature, humidity, rainfall, period_days, source, fetched_at},
///   "summary": {temperature_label, humidity_label, rainfall_label}}`
/// tapi di Dart dibuat datar supaya gampang dipakai: `environment.temperature`.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class EnvironmentData {
  const EnvironmentData({
    required this.temperature,
    required this.humidity,
    required this.rainfall,
    this.periodDays,
    this.source,
    this.fetchedAt,
    this.temperatureLabel,
    this.humidityLabel,
    this.rainfallLabel,
  });

  factory EnvironmentData.fromJson(Map<String, dynamic> json) =>
      _$EnvironmentDataFromJson(json);

  /// °C
  @JsonKey(readValue: _fromRaw, defaultValue: 0.0)
  final double temperature;

  /// %
  @JsonKey(readValue: _fromRaw, defaultValue: 0.0)
  final double humidity;

  /// mm/hari
  @JsonKey(readValue: _fromRaw, defaultValue: 0.0)
  final double rainfall;

  @JsonKey(readValue: _fromRaw)
  final int? periodDays;

  @JsonKey(readValue: _fromRaw)
  final String? source;

  @JsonKey(readValue: _fromRaw, fromJson: parseLocalDateOrNull)
  final DateTime? fetchedAt;

  // Label bisa tidak lengkap (mis. hanya humidity_label), jadi semuanya opsional.
  @JsonKey(readValue: _fromSummary)
  final String? temperatureLabel;

  @JsonKey(readValue: _fromSummary)
  final String? humidityLabel;

  @JsonKey(readValue: _fromSummary)
  final String? rainfallLabel;
}

Object? _fromRaw(Map<dynamic, dynamic> json, String key) =>
    (json['raw'] as Map?)?[key];

Object? _fromSummary(Map<dynamic, dynamic> json, String key) =>
    (json['summary'] as Map?)?[key];
