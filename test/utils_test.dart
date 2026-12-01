// Fungsi bantu format & pembaca JSON yang dipakai modul Rekomendasi & Riwayat.
// Jalankan: flutter test test/utils_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:nanem_mobile/core/api/json_converters.dart';
import 'package:nanem_mobile/core/api/json_utils.dart';
import 'package:nanem_mobile/core/utils/formatters.dart';

void main() {
  group('formatters (sama dengan format di web)', () {
    test('angka pakai koma desimal tanpa nol berlebih', () {
      expect(formatNumber(27.4), '27,4');
      expect(formatNumber(20), '20');
      expect(formatNumber(100), '100');
      expect(formatNumber(0.05, decimals: 2), '0,05');
    });

    test('input angka dari keyboard HP boleh pakai koma', () {
      expect(parseDecimal('20,5'), 20.5);
      expect(parseDecimal(' 12.25 '), 12.25);
      expect(parseDecimal('abc'), isNull);
      expect(parseDecimal(null), isNull);
    });

    test('tanggal', () {
      expect(formatDate(DateTime(2026, 11, 12)), '12 Nov 2026');
      expect(
        formatDateTime(DateTime(2026, 11, 12, 19, 5)),
        '12 Nov 2026 · 19:05',
      );
      expect(formatDayMonth(DateTime(2026, 8, 13)), '13 Agu');
    });
  });

  group('json_utils (angka bisa int, double, atau string)', () {
    test('asDouble & asInt', () {
      expect(asDouble(20), 20.0);
      expect(asDouble('3.5'), 3.5);
      expect(asDouble(null, fallback: 1), 1.0);
      expect(asInt('7'), 7);
      expect(asInt(7.9), 7);
      expect(asIntOrNull('x'), isNull);
    });

    test('asStringOrNull, asMap, asList', () {
      expect(asStringOrNull(''), isNull);
      expect(asStringOrNull(5), '5');
      expect(asMap({1: 'a'}), {'1': 'a'});
      expect(asMap('bukan map'), isEmpty);
      expect(asList('bukan list'), isEmpty);
    });

    test('tanggal ISO dari server jadi waktu lokal', () {
      expect(asDateOrNull('2026-11-09T12:30:00Z')?.isUtc, isFalse);
      expect(asDateOrNull(123), isNull);
      expect(parseLocalDate('2026-11-09T12:30:00Z').isUtc, isFalse);
      expect(parseLocalDateOrNull(''), isNull);
      expect(parseLocalDateOrNull(null), isNull);
    });
  });
}
