// =============================================================
//  VÉRIFICATION INTELLIGENTE DE LA CONNECTIVITÉ & RÉVEIL BACKEND
//  Distingue :
//   1. connected         -> Internet et serveur backend joignables (/health = 200)
//   2. noInternet        -> Aucun accès réseau / DNS inaccessible
//   3. serverWakingUp    -> Internet OK, serveur Render en cours de réveil (timeout / 502 / 503)
//   4. serverUnavailable -> Internet OK, backend temporairement injoignable ou erreur serveur
// =============================================================
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'secure_http/secure_http.dart';

enum BackendConnectivityStatus {
  connected,
  noInternet,
  serverWakingUp,
  serverUnavailable,
}

class ConnectivityCheckResult {
  const ConnectivityCheckResult({
    required this.status,
    required this.message,
  });

  final BackendConnectivityStatus status;
  final String message;

  bool get isConnected => status == BackendConnectivityStatus.connected;
}

class ConnectivityService {
  ConnectivityService({
    http.Client Function()? clientFactory,
    Future<bool> Function()? internetProbe,
  })  : _clientFactory = clientFactory ?? (() => SecureHttp.client),
        _internetProbe = internetProbe ?? _defaultInternetProbe;

  final http.Client Function() _clientFactory;
  final Future<bool> Function() _internetProbe;

  static Future<bool> _defaultInternetProbe() async {
    if (kIsWeb) return true;
    try {
      final result = await InternetAddress.lookup('1.1.1.1')
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Vérifie la disponibilité réelle du backend via GET /health sans boucler inutilement
  Future<ConnectivityCheckResult> checkBackendHealth({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/health');
    try {
      final response = await _clientFactory().get(
        uri,
        headers: const {'Accept': 'application/json'},
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return const ConnectivityCheckResult(
          status: BackendConnectivityStatus.connected,
          message: 'Serveur connecté et opérationnel.',
        );
      }

      if (response.statusCode == 502 ||
          response.statusCode == 503 ||
          response.statusCode == 504) {
        return const ConnectivityCheckResult(
          status: BackendConnectivityStatus.serverWakingUp,
          message:
              'Le serveur distant est en cours de démarrage (réveil cloud). Veuillez patienter quelques secondes puis appuyer sur Réessayer.',
        );
      }

      return ConnectivityCheckResult(
        status: BackendConnectivityStatus.serverUnavailable,
        message:
            'Le serveur a répondu avec le code HTTP ${response.statusCode}.',
      );
    } on TimeoutException {
      final hasNet = await _internetProbe();
      if (!hasNet) {
        return const ConnectivityCheckResult(
          status: BackendConnectivityStatus.noInternet,
          message:
              'Aucune connexion Internet active détectée sur votre appareil.',
        );
      }
      return const ConnectivityCheckResult(
        status: BackendConnectivityStatus.serverWakingUp,
        message:
            'Le serveur cloud met quelques instants à se réveiller (démarrage à froid). Appuyez sur Réessayer dans un moment.',
      );
    } on SocketException {
      final hasNet = await _internetProbe();
      if (!hasNet) {
        return const ConnectivityCheckResult(
          status: BackendConnectivityStatus.noInternet,
          message:
              'Aucune connexion Internet détectée (Wi-Fi et données mobiles coupés ou hors ligne).',
        );
      }
      return const ConnectivityCheckResult(
        status: BackendConnectivityStatus.serverUnavailable,
        message:
            'Connexion Internet détectée, mais le serveur est actuellement injoignable.',
      );
    } catch (_) {
      final hasNet = await _internetProbe();
      if (!hasNet) {
        return const ConnectivityCheckResult(
          status: BackendConnectivityStatus.noInternet,
          message: 'Connexion Internet indisponible.',
        );
      }
      return const ConnectivityCheckResult(
        status: BackendConnectivityStatus.serverUnavailable,
        message:
            'Le serveur est temporairement indisponible. Vous pouvez réessayer ou continuer en mode hors ligne.',
      );
    }
  }
}
