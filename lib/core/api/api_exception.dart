/// Error dari server (atau koneksi) yang siap ditampilkan ke pengguna.
///
/// Bentuk error server yang ditangani:
///   400 {"errors": {"username": ["..."], "__all__": ["..."]}}
///   400/401/404/429/503 {"detail": "..."}
///   400 {"field": ["..."]}       (format bawaan DRF, untuk jaga-jaga)
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  /// Pesan utama, aman ditampilkan langsung.
  final String message;

  /// Kode status HTTP; null kalau request tidak sampai ke server.
  final int? statusCode;

  /// Error per field. Kunci `__all__` = error umum di atas form.
  final Map<String, List<String>> fieldErrors;

  bool get isNetworkError => statusCode == null;
  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isRateLimited => statusCode == 429;

  /// Kunci error yang bukan milik satu kolom (form.non_field_errors di web).
  static const List<String> generalKeys = [
    '__all__',
    'non_field_errors',
    'detail',
  ];

  /// Semua pesan error untuk satu field form (satu per baris, seperti
  /// `{% for error in field.errors %}` di web), atau null.
  String? fieldError(String field) {
    final messages = fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.join('\n');
  }

  /// Error umum (`__all__` / `non_field_errors`), atau null.
  String? get generalError {
    final messages = [for (final key in generalKeys) ...?fieldErrors[key]];
    return messages.isEmpty ? null : _asList(messages);
  }

  /// Pesan untuk kotak merah di atas form (.form-errors): error umum, ditambah
  /// error untuk kolom yang tidak ada di form ini supaya tidak hilang diam-diam.
  /// Kalau server tidak mengirim error per kolom sama sekali (429, 503,
  /// koneksi, dll.), yang tampil [message].
  String? formError(List<String> formFields) {
    if (fieldErrors.isEmpty) return message;
    final messages = <String>[
      for (final entry in fieldErrors.entries)
        if (!formFields.contains(entry.key)) ...entry.value,
    ];
    return messages.isEmpty ? null : _asList(messages);
  }

  /// Ada error yang bisa ditempel ke field form?
  bool get hasFieldErrors =>
      fieldErrors.keys.any((key) => !generalKeys.contains(key));

  static String _asList(List<String> messages) => messages.length == 1
      ? messages.single
      : messages.map((m) => '• $m').join('\n');

  static const String networkMessage =
      'Tidak bisa terhubung ke server. Periksa koneksi internetmu.';

  factory ApiException.fromResponse(int status, dynamic body) {
    final fields = <String, List<String>>{};
    String? message;

    if (body is Map) {
      final errors = body['errors'];
      if (errors is Map) {
        _collect(errors, fields);
      } else if (body['detail'] is String) {
        message = body['detail'] as String;
      } else {
        _collect(body, fields); // format bawaan DRF: {"field": ["..."]}
      }
    }

    message ??=
        fields['__all__']?.first ??
        fields['non_field_errors']?.first ??
        (fields.isNotEmpty ? fields.values.first.first : null) ??
        _defaultMessage(status);

    return ApiException(message, statusCode: status, fieldErrors: fields);
  }

  static void _collect(Map source, Map<String, List<String>> target) {
    source.forEach((key, value) {
      final list = value is List
          ? value.map((item) => item.toString()).toList()
          : [value.toString()];
      if (list.isNotEmpty) target[key.toString()] = list;
    });
  }

  static String _defaultMessage(int status) {
    if (status == 401) return 'Sesi kamu sudah habis. Silakan masuk lagi.';
    if (status == 403) return 'Kamu tidak punya akses untuk melakukan ini.';
    if (status == 409) return 'Data ini sudah ada.';
    if (status == 404) return 'Data tidak ditemukan.';
    if (status == 429) {
      return 'Terlalu banyak percobaan. Coba lagi sebentar lagi.';
    }
    if (status >= 500) return 'Terjadi kesalahan di server. Coba lagi nanti.';
    return 'Permintaan gagal (kode $status).';
  }

  @override
  String toString() => message;
}
