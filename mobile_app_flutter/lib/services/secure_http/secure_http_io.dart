// =============================================================
//  CLIENT HTTPS/TLS STRICT (IO : Android / Desktop / Tests)
//  Vérifie la chaîne de certification contre la CA locale (assets/certs/local_ca.pem)
//  et les racines système. AUCUN contournement badCertificateCallback ni HttpOverrides.
// =============================================================
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../../config/api_config.dart';

class SecureHttp {
  static http.Client? _client;
  static SecurityContext? _securityContext;

  /// Initialise le client réseau selon ApiConfig.networkMode :
  /// - local_http   : client HTTP standard (aucun certificat CA requis)
  /// - secure_https : client TLS strict vérifiant assets/certs/local_ca.pem
  static Future<void> init({bool force = false}) async {
    if (_client != null && !force) return;
    if (ApiConfig.isLocalHttp) {
      _securityContext = null;
      _client = http.Client();
      return;
    }
    try {
      final ByteData data = await rootBundle.load('assets/certs/local_ca.pem');
      initFromPemBytes(data.buffer.asUint8List());
    } catch (e) {
      debugPrint('[SecureHttp] Avertissement chargement CA locale : $e');
      _client = http.Client();
    }
  }

  /// Initialise avec des octets PEM explicites (utile pour les tests d'intégration)
  static void initFromPemBytes(Uint8List caPemBytes) {
    final ctx = SecurityContext(withTrustedRoots: true);
    ctx.setTrustedCertificatesBytes(caPemBytes);
    _securityContext = ctx;
    _client = IOClient(HttpClient(context: ctx));
  }

  /// Réinitialise avec un client personnalisé (pour tests uniquement)
  @visibleForTesting
  static void setClientForTest(http.Client? testClient) {
    _client = testClient;
  }

  static http.Client get client {
    if (_client != null) return _client!;
    if (_securityContext != null) {
      return IOClient(HttpClient(context: _securityContext));
    }
    return http.Client();
  }

  /// Envoie une requête MultipartRequest en utilisant strictement le client TLS vérifié
  static Future<http.StreamedResponse> sendMultipart(http.MultipartRequest request) async {
    return client.send(request);
  }
}
