// Fungsi bantu untuk @JsonKey(fromJson: ...) di model-model json_serializable.

/// Tanggal ISO dari server → waktu lokal HP.
DateTime parseLocalDate(String value) => DateTime.parse(value).toLocal();

DateTime? parseLocalDateOrNull(String? value) =>
    value == null || value.isEmpty ? null : DateTime.tryParse(value)?.toLocal();
