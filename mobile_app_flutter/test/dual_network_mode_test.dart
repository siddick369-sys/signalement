import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalement_urbain/config/api_config.dart';
import 'package:signalement_urbain/services/secure_http/secure_http.dart';

void main() {
  tearDown(() {
    ApiConfig.setNetworkModeForTest(null);
  });

  group('Double Mode Réseau — ApiConfig & SecureHttp', () {
    test('Mode LOCAL_HTTP génère une URL http:// et communique avec un serveur HTTP local', () async {
      ApiConfig.setNetworkModeForTest(AppNetworkMode.localHttp);
      expect(ApiConfig.isLocalHttp, isTrue);
      expect(ApiConfig.isSecureHttps, isFalse);
      expect(ApiConfig.scheme, 'http');
      expect(ApiConfig.baseUrl.startsWith('http://'), isTrue);

      await SecureHttp.init(force: true);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) {
        req.response
          ..statusCode = 200
          ..write('{"mode":"local_http"}')
          ..close();
      });

      try {
        final res = await SecureHttp.client.get(
          Uri.parse('http://127.0.0.1:${server.port}/health'),
        );
        expect(res.statusCode, 200);
        expect(res.body, '{"mode":"local_http"}');
      } finally {
        await server.close(force: true);
      }
    });

    test('Mode SECURE_HTTPS génère une URL https:// par défaut', () {
      ApiConfig.setNetworkModeForTest(AppNetworkMode.secureHttps);
      expect(ApiConfig.isSecureHttps, isTrue);
      expect(ApiConfig.isLocalHttp, isFalse);
      expect(ApiConfig.scheme, 'https');
      expect(ApiConfig.baseUrl.startsWith('https://'), isTrue);
    });
  });
}
