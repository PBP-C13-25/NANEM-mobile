import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import 'api_exception.dart';

import 'package:flutter/foundation.dart';

/// Satu-satunya tempat aplikasi menghubungi server Django.
/// Semua service modul (punya siapa pun) memakai client ini.
///
/// Login memakai token (Dokumentasi API NANEM → Autentikasi):
/// - token dari login/register/ganti password disimpan di HP, jadi tetap
///   login setelah aplikasi ditutup (token tidak kedaluwarsa otomatis);
/// - setiap request mengirim `Authorization: Token <token>`, tapi HANYA kalau
///   token ada (token rusak dijawab 401 bahkan di endpoint guest);
/// - 401 → token lokal dihapus dan [onUnauthorized] dipanggil.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  static const String _tokenKey = 'nanem_token';

  final http.Client _http;
  String? _token;

  /// Dipasang oleh AuthState: 401 → status login dihapus.
  void Function()? onUnauthorized;

  bool get hasToken => _token != null;

  // ---------------------------------------------------------------------------
  // Method HTTP. Semua mengembalikan body JSON yang sudah di-decode (atau null).
  // ---------------------------------------------------------------------------

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Upload foto (koleksi, profil): field file bernama `photo` sesuai dokumen API.
  Future<dynamic> multipart(
    String path, {
    String method = 'POST',
    Map<String, String> fields = const {},
    String? photoPath,
  }) async {
    final request = http.MultipartRequest(method, _uri(path))
      ..headers.addAll(_headers())
      ..fields.addAll(fields);
    if (photoPath != null) {
      request.files.add(await http.MultipartFile.fromPath('photo', photoPath));
    }
    return _handle(await _dispatch(request));
  }

  // ---------------------------------------------------------------------------
  // Token
  // ---------------------------------------------------------------------------

  /// Dipanggil sekali saat aplikasi dibuka (oleh AuthState.restoreSession).
  Future<void> loadToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);
    } catch (_) {
      _token = null;
    }
  }

  /// Simpan token baru dari login, register, atau ganti password.
  Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${Config.baseUrl}$path');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Map<String, String> _headers() => {
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Token $_token',
  };

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll(_headers());
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _handle(await _dispatch(request));
  }

  Future<http.Response> _dispatch(http.BaseRequest request) async {
    try {
      final streamed = await _http.send(request).timeout(Config.timeout);
      return await http.Response.fromStream(streamed).timeout(Config.timeout);
    } on TimeoutException {
      if (kDebugMode) debugPrint('ApiClient: TIMEOUT ke ${request.url}');
      throw const ApiException(
        'Server terlalu lama merespons. Coba lagi sebentar lagi.',
      );
    } on http.ClientException catch (error) {
      if (kDebugMode) debugPrint('ApiClient: GAGAL ke ${request.url} → $error');
      throw const ApiException(ApiException.networkMessage);
    }
  }

  Future<dynamic> _handle(http.Response response) async {
    final text = utf8.decode(response.bodyBytes);
    dynamic data;
    if (text.trim().isNotEmpty) {
      try {
        data = jsonDecode(text);
      } on FormatException {
        data = null;
      }
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) return data;

    if (status == 401 && _token != null) {
      await clearToken(); // token tidak berlaku lagi
      onUnauthorized?.call();
    }
    throw ApiException.fromResponse(status, data);
  }

  Future<dynamic> multipartBytes(
    String path, {
    String method = 'POST',
    Map<String, String> fields = const {},
    Uint8List? photoBytes,
    String filename = 'upload.jpg',
  }) async {
    final request = http.MultipartRequest(method, _uri(path))
      ..headers.addAll(_headers())
      ..fields.addAll(fields);
    if (photoBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes('photo', photoBytes, filename: filename),
      );
    }
    return _handle(await _dispatch(request));
  }
}
