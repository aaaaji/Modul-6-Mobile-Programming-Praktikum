import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/recipe.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Backend disertakan di folder backend; alamat dapat diubah saat flutter run.
class ApiService {
  ApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? const String.fromEnvironment('API_BASE_URL',
          defaultValue: kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000');

  final http.Client _client;
  final String baseUrl;
  String? _token;
  String? username;

  Future<Map<String, dynamic>> _request(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
    http.Response response;
    try {
      response = await (body == null
          ? _client.get(uri, headers: headers)
          : _client.post(uri, headers: headers, body: jsonEncode(body)))
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.');
    }
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respons server tidak valid.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(data['error'] as String? ?? 'Permintaan gagal.');
    }
    return data;
  }

  Future<void> login(String username, String password) async {
    final data = await _request('/api/login', body: {'username': username, 'password': password});
    _token = data['token'] as String;
    this.username = (data['user'] as Map<String, dynamic>)['username'] as String;
  }

  Future<List<Recipe>> recipes() async {
    final data = await _request('/api/recipes');
    return (data['recipes'] as List<dynamic>)
        .map((item) => Recipe.fromJson(item as Map<String, dynamic>)).toList(growable: false);
  }

  Future<void> logout() async {
    try {
      await _request('/api/logout', body: {});
    } finally {
      _token = null;
      username = null;
    }
  }

  void close() => _client.close();
}
