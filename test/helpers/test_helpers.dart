// Fungsi bantu bersama untuk semua file test.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nanem_mobile/core/api/api_exception.dart';

/// Respons JSON palsu untuk MockClient.
http.Response jsonResponse(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Cocok dengan ApiException berkode status tertentu.
TypeMatcher<ApiException> apiError(int status) => isA<ApiException>().having(
  (error) => error.statusCode,
  'statusCode',
  status,
);

/// Hasil rekomendasi minimal, bentuknya sama dengan `result` dari server.
Map<String, dynamic> sampleResult(String landName, {String medium = 'soil'}) =>
    <String, dynamic>{
      'land_name': landName,
      'latitude': -6.36,
      'longitude': 106.83,
      'land_area': 10.0,
      'planting_medium': medium,
      'environment': <String, dynamic>{
        'raw': <String, dynamic>{
          'temperature': 27.4,
          'humidity': 82.0,
          'rainfall': 5.2,
          'period_days': 91,
          'source': 'open-meteo',
          'fetched_at': '2026-11-09T12:30:00Z',
        },
        'summary': <String, dynamic>{
          'temperature_label': 'Sedang',
          'humidity_label': 'Lembap',
          'rainfall_label': 'Sedang',
        },
      },
      'plants': <dynamic>[
        <String, dynamic>{
          'plant_id': 1,
          'plant_name': 'Kangkung',
          'match_percentage': 95,
          'criteria_count': 3,
          'matched_count': 3,
          'reasons': <dynamic>[
            <String, dynamic>{'text': 'Suhu: 100% cocok', 'matched': true},
          ],
        },
      ],
    };

const Map<String, dynamic> userJson = {
  'id': 3,
  'username': 'jihan',
  'first_name': 'Jihan',
  'is_staff': false,
};
