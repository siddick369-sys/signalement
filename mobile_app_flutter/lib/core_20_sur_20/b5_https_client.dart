// =============================================================
//  B5 — Client HTTPS/JSON avec gestion robuste des erreurs réseau (40x / 50x)
// =============================================================
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../services/secure_http/secure_http.dart';

class B5ApiResponse<T> {
  final bool isSuccess;
  final int statusCode;
  final T? data;
  final String? errorMessage;

  const B5ApiResponse({
    required this.isSuccess,
    required this.statusCode,
    this.data,
    this.errorMessage,
  });
}

class B5HttpsClient {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<B5ApiResponse<Map<String, dynamic>>> safePost({
    required String path,
    required Map<String, dynamic> body,
    String? bearerToken,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (bearerToken != null && bearerToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $bearerToken';
    }

    try {
      final response = await SecureHttp.client.post(
        Uri.parse('$baseUrl$path'),
        headers: headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));

      return _parseResponse(response);
    } on SocketException {
      return const B5ApiResponse(
        isSuccess: false,
        statusCode: 0,
        errorMessage: 'Impossible de joindre le serveur (SocketException). Vérifiez la connexion.',
      );
    } on HttpException catch (e) {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: 0,
        errorMessage: 'Erreur protocolaire HTTP: $e',
      );
    } catch (e) {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: 0,
        errorMessage: 'Erreur réseau inattendue : $e',
      );
    }
  }

  static B5ApiResponse<Map<String, dynamic>> _parseResponse(http.Response response) {
    final code = response.statusCode;
    Map<String, dynamic> jsonMap = {};
    try {
      if (response.body.isNotEmpty) {
        jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      jsonMap = {'raw': response.body};
    }

    if (code >= 200 && code < 300) {
      return B5ApiResponse(isSuccess: true, statusCode: code, data: jsonMap);
    } else if (code == 401) {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: code,
        errorMessage: jsonMap['error'] ?? 'Accès non autorisé (401 Unauthorized)',
        data: jsonMap,
      );
    } else if (code == 403) {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: code,
        errorMessage: jsonMap['error'] ?? 'Action interdite (403 Forbidden)',
        data: jsonMap,
      );
    } else if (code == 404) {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: code,
        errorMessage: 'Ressource introuvable sur le serveur (404 Not Found)',
        data: jsonMap,
      );
    } else if (code >= 500) {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: code,
        errorMessage: 'Erreur interne du serveur backend ($code)',
        data: jsonMap,
      );
    } else {
      return B5ApiResponse(
        isSuccess: false,
        statusCode: code,
        errorMessage: jsonMap['error'] ?? 'Erreur inattendue ($code)',
        data: jsonMap,
      );
    }
  }
}
