import 'package:material_ui/material_ui.dart';

/// Warna khusus halaman hasil & detail riwayat, dari history-detail.css web.
class RecStyle {
  RecStyle._();

  // Kotak cuaca (.stat--temp / --humidity / --rain)
  static const Color tempColor = Color(0xFFC2571A);
  static const Color tempBg = Color(0xFFFDF1E8);
  static const Color humidityColor = Color(0xFF2B6CB0);
  static const Color humidityBg = Color(0xFFEBF3FB);
  static const Color rainColor = Color(0xFF3B7D8C);
  static const Color rainBg = Color(0xFFE9F4F5);

  // Tingkat kecocokan (.plant--high / --mid / --low)
  static const Color highColor = Color(0xFF2F7A35);
  static const Color highSoft = Color(0xFFE3F1DF);
  static const Color midColor = Color(0xFFA8730F);
  static const Color midSoft = Color(0xFFFBF0D9);
  static const Color lowColor = Color(0xFF7A7B80);
  static const Color lowSoft = Color(0xFFEFEFEF);

  /// (warna utama, warna lembut) sesuai persen: ≥75 tinggi, 50–74 sedang, <50 rendah.
  static (Color, Color) tier(double percentage) {
    if (percentage >= 75) return (highColor, highSoft);
    if (percentage >= 50) return (midColor, midSoft);
    return (lowColor, lowSoft);
  }

  // Tanaman peringkat 1 (.plant--top)
  static const Color topBorder = Color(0xFFCFE3C4);
  static const Color topBg = Color(0xFFF6FAF3);

  // Badge (.plant__tag--*)
  static const Color tagBg = Color(0xFFF3F5EE);
  static const Color criteriaBg = Color(0xFFECEEF1);
  static const Color criteriaText = Color(0xFF6B6C72);
  static const Color careMediumText = Color(0xFF8A5D0A);
  static const Color careHighText = Color(0xFFB0392B);
  static const Color dangerSoft = Color(0xFFFDE8E5);

  // Sorotan "Paling cocok" (.detail__highlight) & label "Tersimpan"
  static const Color highlightBg = Color(0xFFF3F8EF);
  static const Color chipBorder = Color(0xFFD8DDD0);
}
