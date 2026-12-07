import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Dipakai MaterialApp agar AppState bisa menampilkan pesan error dari mana saja.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class ApiException implements Exception {
  ApiException(this.message, this.status);
  final String message;
  final int status;
  @override
  String toString() => message;
}

/// Klien HTTP sederhana ke API Fudtry.
/// Alamat API bisa diganti saat run:
///   flutter run -d chrome --dart-define=API_URL=http://192.168.1.10:3000/api
class Api {
  static const base =
      String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3000/api');

  String? token;

  Map<String, String> get _h => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _u(String p) => Uri.parse('$base$p');

  Future<dynamic> _send(Future<http.Response> Function() f) async {
    final r = await f().timeout(const Duration(seconds: 15));
    final body = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 200 && r.statusCode < 300) return body;
    throw ApiException(
      body is Map && body['error'] != null ? '${body['error']}' : 'Server error (${r.statusCode})',
      r.statusCode,
    );
  }

  Future<dynamic> get(String p) => _send(() => http.get(_u(p), headers: _h));
  Future<dynamic> post(String p, [Object? b]) =>
      _send(() => http.post(_u(p), headers: _h, body: jsonEncode(b ?? {})));
  Future<dynamic> put(String p, [Object? b]) =>
      _send(() => http.put(_u(p), headers: _h, body: jsonEncode(b ?? {})));
  Future<dynamic> patch(String p, [Object? b]) =>
      _send(() => http.patch(_u(p), headers: _h, body: jsonEncode(b ?? {})));
  Future<dynamic> delete(String p) => _send(() => http.delete(_u(p), headers: _h));
}
