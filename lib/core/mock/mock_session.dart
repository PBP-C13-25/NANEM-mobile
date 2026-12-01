import '../auth/app_user.dart';

/// Server tiruan untuk mode mock, dipakai bersama oleh mock auth,
/// rekomendasi, dan riwayat:
/// - [user] = siapa yang login (pemilik token)
/// - [results] = hasil rekomendasi yang sudah "ditandatangani" server,
///   dicari lewat `result_token`. Berlaku 1 hari, seperti di server.
class MockSession {
  MockSession._();

  static AppUser? user;

  static final Map<String, ({Map<String, dynamic> result, DateTime createdAt})>
  results = {};
  static int _nextToken = 1;

  /// Simpan hasil, kembalikan `result_token`-nya.
  static String issueResultToken(Map<String, dynamic> result) {
    final token = 'mock-result-${_nextToken++}';
    results[token] = (result: result, createdAt: DateTime.now());
    return token;
  }

  /// Hasil untuk token ini, atau null kalau tidak dikenal / lewat 1 hari.
  static Map<String, dynamic>? resultFor(String token) {
    final entry = results[token];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.createdAt) > const Duration(days: 1)) {
      return null;
    }
    return entry.result;
  }

  static Future<void> delay([int milliseconds = 400]) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));
}
