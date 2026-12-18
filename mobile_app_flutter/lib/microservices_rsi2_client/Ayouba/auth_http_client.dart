// =============================================================
//  04_AYOUBA — Appel HTTP d'authentification vers le serveur (POST /auth/login)
//  Étape 4 du flux RSI 2
// =============================================================
import 'dart:convert';
import '../../config/api_config.dart';
import '../../services/secure_http/secure_http.dart';

class LoginResult {
  final bool success;
  final String? token;
  final String? username;
  final String? userId;
  final String? jti;
  final int? expiresIn;
  final String? error;

  const LoginResult({
    required this.success,
    this.token,
    this.username,
    this.userId,
    this.jti,
    this.expiresIn,
    this.error,
  });
}

class AuthHttpClient {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<LoginResult> login(String username, String password) async {
    try {
      final response = await SecureHttp.client.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(const Duration(seconds: 18));

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        return LoginResult(
          success: true,
          token: data['access_token'],
          username: data['username'],
          userId: data['user_id'] ?? 'demo-user-id-001',
          jti: data['jti'],
          expiresIn: (data['expires_in'] as num?)?.toInt() ?? 3600,
        );
      } else {
        return LoginResult(
          success: false,
          error: data['error'] ?? 'Échec de connexion (${response.statusCode})',
        );
      }
    } catch (e) {
      return LoginResult(success: false, error: 'Erreur HTTPS/réseau : $e');
    }
  }

  /// Inscription d'un nouvel utilisateur (POST /auth/register)
  static Future<LoginResult> register(String username, String password) async {
    try {
      final response = await SecureHttp.client.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(const Duration(seconds: 18));

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 201) {
        return LoginResult(
          success: true,
          token: data['access_token'],
          username: data['username'],
          userId: data['user_id'],
          jti: data['jti'],
          expiresIn: (data['expires_in'] as num?)?.toInt() ?? 3600,
        );
      } else {
        return LoginResult(
          success: false,
          error: data['error'] ?? 'Échec d\'inscription (${response.statusCode})',
        );
      }
    } catch (e) {
      return LoginResult(success: false, error: 'Serveur injoignable : $e');
    }
  }

  static Future<bool> logout(String token) async {
    try {
      final response = await SecureHttp.client.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return true; // Déconnexion locale toujours assurée
    }
  }
}
