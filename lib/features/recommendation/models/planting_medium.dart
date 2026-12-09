/// Pilihan media tanam. Kirim [code] ke server, tampilkan [label].
/// Kode sesuai Dokumentasi API NANEM: `soil` atau `hydroponic`.
class PlantingMedium {
  const PlantingMedium(this.code, this.label);

  final String code;
  final String label;

  static const List<PlantingMedium> options = [
    PlantingMedium('soil', 'Tanah'),
    PlantingMedium('hydroponic', 'Hidroponik'),
  ];

  static String labelOf(String code) {
    for (final option in options) {
      if (option.code == code) return option.label;
    }
    return code;
  }
}
