// =============================================================
//  CLIENT HTTPS/TLS (WEB) — Utilise le moteur TLS du navigateur
// =============================================================
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SecureHttp {
  static http.Client? _client;

  static Future<void> init({bool force = false}) async {
    if (force || _client == null) {
      _client = http.Client();
    }
  }

  static void initFromPemBytes(Uint8List caPemBytes) {
    _client ??= http.Client();
  }

  @visibleForTesting
  static void setClientForTest(http.Client? testClient) {
    _client = testClient;
  }

  static http.Client get client => _client ??= http.Client();

  static Future<http.StreamedResponse> sendMultipart(http.MultipartRequest request) async {
    return client.send(request);
  }
}
