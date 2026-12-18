import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:signalement_urbain/config/api_config.dart';
import 'package:signalement_urbain/services/connectivity_service.dart';
import 'package:signalement_urbain/widgets/connectivity_info_dialog.dart';

void main() {
  tearDown(() {
    ApiConfig.setApiBaseUrlForTest(null);
    ApiConfig.setNetworkModeForTest(null);
  });

  group('Phase 6 — ApiConfig Production API_BASE_URL', () {
    test('utilise API_BASE_URL public sans port ni IP LAN lorsqu il est défini', () {
      ApiConfig.setApiBaseUrlForTest('https://signalement-urbain.onrender.com/');
      expect(ApiConfig.isProductionOnline, isTrue);
      expect(ApiConfig.isSecureHttps, isTrue);
      expect(ApiConfig.isLocalHttp, isFalse);
      expect(ApiConfig.baseUrl, 'https://signalement-urbain.onrender.com');
    });

    test('conserve le mode local_http de développement si API_BASE_URL est vide', () {
      ApiConfig.setApiBaseUrlForTest('');
      ApiConfig.setNetworkModeForTest(AppNetworkMode.localHttp);
      expect(ApiConfig.isProductionOnline, isFalse);
      expect(ApiConfig.baseUrl.startsWith('http://'), isTrue);
    });
  });

  group('Phase 7 — ConnectivityService & Fenêtre Internet', () {
    test('retourne connected quand /health répond 200', () async {
      final svc = ConnectivityService(
        clientFactory: () => MockClient((req) async {
          expect(req.url.path, '/health');
          return http.Response('{"status":"ok"}', 200);
        }),
        internetProbe: () async => true,
      );
      final res = await svc.checkBackendHealth();
      expect(res.isConnected, isTrue);
      expect(res.status, BackendConnectivityStatus.connected);
    });

    test('distingue absence d Internet (noInternet)', () async {
      final svc = ConnectivityService(
        clientFactory: () => MockClient((_) async {
          throw const SocketException('Failed host lookup');
        }),
        internetProbe: () async => false,
      );
      final res = await svc.checkBackendHealth();
      expect(res.isConnected, isFalse);
      expect(res.status, BackendConnectivityStatus.noInternet);
    });

    test('distingue serveur en réveil Render (serverWakingUp sur Timeout ou 503)', () async {
      final svc503 = ConnectivityService(
        clientFactory: () => MockClient((_) async => http.Response('Booting', 503)),
        internetProbe: () async => true,
      );
      final res503 = await svc503.checkBackendHealth();
      expect(res503.status, BackendConnectivityStatus.serverWakingUp);

      final svcTimeout = ConnectivityService(
        clientFactory: () => MockClient((_) async {
          throw TimeoutException('Cold start');
        }),
        internetProbe: () async => true,
      );
      final resTimeout = await svcTimeout.checkBackendHealth();
      expect(resTimeout.status, BackendConnectivityStatus.serverWakingUp);
    });

    test('distingue Internet actif mais serveur indisponible (serverUnavailable)', () async {
      final svc = ConnectivityService(
        clientFactory: () => MockClient((_) async {
          throw const SocketException('Connection refused');
        }),
        internetProbe: () async => true,
      );
      final res = await svc.checkBackendHealth();
      expect(res.status, BackendConnectivityStatus.serverUnavailable);
    });

    testWidgets('affiche la fenêtre Connexion Internet requise avec Réessayer et Continuer hors ligne',
        (WidgetTester tester) async {
      var attempt = 0;
      final svc = ConnectivityService(
        clientFactory: () => MockClient((_) async {
          attempt++;
          if (attempt == 1) return http.Response('{"status":"ok"}', 200);
          return http.Response('error', 500);
        }),
        internetProbe: () async => true,
      );

      bool? dialogOutcome;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  dialogOutcome = await showConnectivityInfoDialog(
                    context,
                    service: svc,
                    initialResult: const ConnectivityCheckResult(
                      status: BackendConnectivityStatus.noInternet,
                      message: 'Wi-Fi et données mobiles coupés.',
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Connexion Internet requise'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Continuer en mode hors ligne'), findsOneWidget);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(dialogOutcome, isTrue);
    });
  });
}
