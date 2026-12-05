import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/plant_collection.dart';

class CollectionApiService {
  // Sesuaikan prefix URL API
  static String get baseUrl => kIsWeb
      ? 'http://127.0.0.1:8000/api/collection_api'
      : 'http://10.0.2.2:8000/api/collection_api';

  // Catatan: Ganti 'Bearer' menjadi 'Token'
  Map<String, String> _authHeaders(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  // 1. GET List Koleksi (Bisa filter berdasarkan ownerId jika diisi)
  Future<List<PlantCollection>> getCollections({
    required String token,
    int? ownerId,
  }) async {
    final uri = Uri.parse('$baseUrl/collections/').replace(
      queryParameters: ownerId != null ? {'owner': ownerId.toString()} : null,
    );

    final response = await http.get(uri, headers: _authHeaders(token));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => PlantCollection.fromJson(item)).toList();
    } else {
      throw Exception('Gagal memuat data (${response.statusCode})');
    }
  }

  // 2. POST Create Koleksi Baru (Multipart - mendukung Web & Mobile)
  Future<PlantCollection> createCollection({
    required String token,
    required String title,
    required String description,
    required XFile photo,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/collections/'),
    );

    request.headers.addAll(_authHeaders(token));
    request.fields['title'] = title;
    request.fields['description'] = description;

    final bytes = await photo.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes(
        'photo',
        bytes,
        filename: photo.name.isNotEmpty ? photo.name : 'upload.jpg',
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 201) {
      return PlantCollection.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 400) {
      throw Exception(_parseValidationErrors(response.body));
    } else {
      throw Exception('Gagal membuat koleksi (${response.statusCode})');
    }
  }

  // 3. PATCH Update Koleksi (Hanya milik owner - mendukung Web & Mobile)
  Future<PlantCollection> updateCollection({
    required String token,
    required int id,
    String? title,
    String? description,
    XFile? photo,
  }) async {
    final request = http.MultipartRequest(
      'PATCH',
      Uri.parse('$baseUrl/collections/$id/'),
    );

    request.headers.addAll(_authHeaders(token));
    if (title != null) request.fields['title'] = title;
    if (description != null) request.fields['description'] = description;
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'photo',
          bytes,
          filename: photo.name.isNotEmpty ? photo.name : 'upload.jpg',
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return PlantCollection.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 400) {
      throw Exception(_parseValidationErrors(response.body));
    } else if (response.statusCode == 404) {
      throw Exception('Data tidak ditemukan atau bukan milik Anda.');
    } else {
      throw Exception('Gagal memperbarui koleksi (${response.statusCode})');
    }
  }

  // 4. DELETE Hapus Koleksi (Hanya milik owner)
  Future<bool> deleteCollection({
    required String token,
    required int id,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/collections/$id/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode == 204) {
      return true;
    } else if (response.statusCode == 404) {
      throw Exception('Data tidak ditemukan atau bukan milik Anda.');
    } else {
      throw Exception('Gagal menghapus koleksi (${response.statusCode})');
    }
  }

  // 5. GET Detail Koleksi (GET /api/collections/<id>/)
  Future<PlantCollection> getCollectionDetail({
    required String token,
    required int id,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/collections/$id/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode == 200) {
      return PlantCollection.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 404) {
      throw Exception('Postingan tidak ditemukan.');
    } else {
      throw Exception('Gagal memuat detail (${response.statusCode})');
    }
  }

  // 6. POST Toggle Like
  Future<Map<String, dynamic>> toggleLike({
    required String token,
    required int id,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/collections/$id/like/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Gagal memproses like (${response.statusCode})');
    }
  }

  // Helper untuk membaca format {"errors": {"field": ["pesan"]}}
  String _parseValidationErrors(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map && decoded.containsKey('errors')) {
        final errors = decoded['errors'] as Map<String, dynamic>;
        final messages = <String>[];
        errors.forEach((key, value) {
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          }
        });
        if (messages.isNotEmpty) return messages.join('\n');
      }
    } catch (_) {}
    return 'Data yang dimasukkan tidak valid.';
  }
}
