// =============================================================
//  08_KRATOS — Injection de l'en-tête HTTP 'Authorization: Bearer <token>'
//  Étape 8 du flux RSI 2
// =============================================================
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../services/secure_http/secure_http.dart';

class AuthorizedHttpClient {
  final String? token;
  static String get baseUrl => ApiConfig.baseUrl;

  const AuthorizedHttpClient({required this.token});

  Map<String, String> get headers {
    final map = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token!.isNotEmpty) {
      map['Authorization'] = 'Bearer $token';
    }
    return map;
  }

  String get headerPreview {
    if (token == null || token!.isEmpty) {
      return 'Authorization: (ABSENT — Mode Visiteur)';
    }
    final preview = token!.length > 25 ? '${token!.substring(0, 25)}...' : token!;
    return 'Authorization: Bearer $preview';
  }

  Future<http.Response> post(String endpoint, Map<String, dynamic> body) async {
    return SecureHttp.client.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 20));
  }

  Future<http.Response> patch(String endpoint, Map<String, dynamic> body) async {
    return SecureHttp.client.patch(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 20));
  }

  Future<http.Response> delete(String endpoint) async {
    return SecureHttp.client.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
    ).timeout(const Duration(seconds: 20));
  }

  Future<http.Response> get(String endpoint) async {
    return SecureHttp.client.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
    ).timeout(const Duration(seconds: 20));
  }

  /// Envoi multipart authentifié (ex: téléversement d'images /api/upload)
  Future<http.StreamedResponse> uploadMultipart(
    String endpoint,
    List<http.MultipartFile> files,
  ) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'));
    if (token != null && token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $token';
    }
    req.files.addAll(files);
    return SecureHttp.sendMultipart(req).timeout(const Duration(seconds: 45));
  }
}
