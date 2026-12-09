/// Pengaturan koneksi ke server. Satu-satunya tempat alamat server ditulis.
class Config {
  Config._();

  /// Alamat server Django, tanpa garis miring di akhir.
  ///
  /// Ganti tanpa mengubah kode:
  ///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000   (server lokal + emulator)
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8000 (server lokal + HP, satu Wi-Fi)
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://jihan-nabiilah-nanem.pws.cs.ui.ac.id',
  );

  /// true = pakai data tiruan (mock), tidak menghubungi server sama sekali.
  ///
  /// Untuk memakai server sungguhan:
  ///   flutter run --dart-define=USE_MOCK=false
  /// Setelah API siap dipakai semua orang, ubah defaultValue menjadi false.
  static const bool useMock = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );

  /// Rekomendasi butuh beberapa detik (server memanggil Open-Meteo).
  static const Duration timeout = Duration(seconds: 20);
}
