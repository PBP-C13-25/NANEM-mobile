const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Contoh: 12 Nov 2026
String formatDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// Contoh: 12 Nov 2026 · 19:30 (sama dengan format "d M Y · H:i" di web)
String formatDateTime(DateTime date) =>
    '${formatDate(date)} · ${_two(date.hour)}:${_two(date.minute)}';

/// Contoh: 13 Agu
String formatDayMonth(DateTime date) =>
    '${date.day} ${_months[date.month - 1]}';

/// Angka dengan koma desimal, tanpa nol berlebih. Contoh: 27,4 · 20 · 0,05
String formatNumber(double value, {int decimals = 1}) {
  var text = value.toStringAsFixed(decimals);
  if (text.contains('.')) text = text.replaceAll(RegExp(r'\.?0+$'), '');
  return text.replaceAll('.', ',');
}

/// Teks angka dari keyboard HP (bisa pakai koma, mis. "20,5") → double.
double? parseDecimal(String? raw) {
  if (raw == null) return null;
  return double.tryParse(raw.trim().replaceAll(',', '.'));
}

String _two(int number) => number.toString().padLeft(2, '0');
