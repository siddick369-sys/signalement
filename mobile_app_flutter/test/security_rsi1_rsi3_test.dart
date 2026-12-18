import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:signalement_urbain/microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'package:signalement_urbain/services/secure_http/secure_http.dart';
import 'package:signalement_urbain/services/secure_session_storage.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> data = {};
  bool failOnWrite = false;
  bool failOnRead = false;
  bool failOnDelete = false;

  @override
  Future<void> write(String key, String value) async {
    if (failOnWrite) throw Exception('Keystore write error');
    data[key] = value;
  }

  @override
  Future<String?> read(String key) async {
    if (failOnRead) throw Exception('Keystore read error');
    return data[key];
  }

  @override
  Future<void> delete(String key) async {
    if (failOnDelete) throw Exception('Keystore delete error');
    data.remove(key);
  }
}

void main() {
  group('RSI 3 — SecureSessionStorage', () {
    test('saveToken, readToken, readSession et deleteToken', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      final exp = DateTime.now().add(const Duration(hours: 1));

      await storage.saveToken(
        token: 'jwt.header.sig',
        username: 'alice',
        jti: 'jti-123',
        expiresAt: exp,
        userId: 'user-1',
      );

      expect(await storage.readToken(), 'jwt.header.sig');
      final session = await storage.readSession();
      expect(session, isNotNull);
      expect(session!.token, 'jwt.header.sig');
      expect(session.username, 'alice');
      expect(session.jti, 'jti-123');
      expect(session.userId, 'user-1');

      await storage.deleteToken();
      expect(await storage.readToken(), isNull);
      expect(await storage.readSession(), isNull);
    });

    test('propage les erreurs de stockage', () async {
      final store = _InMemorySecureStore()..failOnWrite = true;
      final storage = SecureSessionStorage(store: store);
      expect(
        () => storage.saveToken(
          token: 't',
          username: 'u',
          jti: 'j',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
        throwsException,
      );
    });
  });

  group('RSI 3 — AuthSessionProvider', () {
    test('storeToken sauvegarde avant activation et ne fuite pas le JWT', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      final provider = AuthSessionProvider(storage: storage);

      final ok = await provider.storeToken(
        token: 'eyJhbGciOiJIUzI1NiJ9.secretpayload.sig',
        username: 'siddick',
        jti: 'jti-1',
        expiresIn: 3600,
        userId: 'u-42',
      );

      expect(ok, isTrue);
      expect(provider.isAuthenticated, isTrue);
      expect(await storage.readToken(), 'eyJhbGciOiJIUzI1NiJ9.secretpayload.sig');
      expect(provider.tokenPreview.contains('secretpayload'), isFalse);
    });

    test('storeToken échoue proprement si le stockage sécurisé échoue', () async {
      final store = _InMemorySecureStore()..failOnWrite = true;
      final storage = SecureSessionStorage(store: store);
      final provider = AuthSessionProvider(storage: storage);

      final ok = await provider.storeToken(
        token: 'jwt-val',
        username: 'siddick',
        jti: 'jti-1',
        expiresIn: 3600,
      );

      expect(ok, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.storageError, isNotNull);
    });

    test('restoreSession restaure la session sur /auth/me 200', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      await storage.saveToken(
        token: 'persisted-jwt',
        username: 'maryam',
        jti: 'jti-2',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        userId: 'u-7',
      );

      final restartedProvider = AuthSessionProvider(
        storage: storage,
        clientFactory: () => MockClient((req) async {
          expect(req.url.path, '/auth/me');
          expect(req.headers['Authorization'], 'Bearer persisted-jwt');
          return http.Response(
            jsonEncode({'user_id': 'u-7', 'username': 'maryam'}),
            200,
          );
        }),
      );

      await restartedProvider.restoreSession();

      expect(restartedProvider.isAuthenticated, isTrue);
      expect(restartedProvider.username, 'maryam');
      expect(restartedProvider.userId, 'u-7');
      expect(restartedProvider.serverUnreachable, isFalse);
    });

    test('restoreSession supprime le JWT sur 401 (expiré ou révoqué)', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      await storage.saveToken(
        token: 'revoked-jwt',
        username: 'faiza',
        jti: 'jti-3',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );

      final provider = AuthSessionProvider(
        storage: storage,
        clientFactory: () => MockClient((_) async => http.Response('{"error":"revoked"}', 401)),
      );

      await provider.restoreSession();

      expect(provider.isAuthenticated, isFalse);
      expect(provider.serverUnreachable, isFalse);
      expect(await storage.readToken(), isNull);
    });

    test('restoreSession conserve le JWT si le serveur est inaccessible', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      await storage.saveToken(
        token: 'valid-offline-jwt',
        username: 'ita',
        jti: 'jti-4',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );

      final provider = AuthSessionProvider(
        storage: storage,
        clientFactory: () => MockClient((_) async {
          throw const SocketException('Network unreachable');
        }),
      );

      await provider.restoreSession();

      expect(provider.isAuthenticated, isFalse);
      expect(provider.serverUnreachable, isTrue);
      expect(await storage.readToken(), 'valid-offline-jwt');
    });

    test('restoreSession sans jeton reste en mode visiteur sans appel réseau', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      var called = false;

      final provider = AuthSessionProvider(
        storage: storage,
        clientFactory: () => MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );

      await provider.restoreSession();

      expect(called, isFalse);
      expect(provider.isAuthenticated, isFalse);
    });

    test('logout révoque côté serveur et supprime le stockage sécurisé', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);
      var logoutCalled = false;

      final provider = AuthSessionProvider(
        storage: storage,
        clientFactory: () => MockClient((req) async {
          if (req.url.path == '/auth/logout') logoutCalled = true;
          return http.Response('{"message":"ok"}', 200);
        }),
      );

      await provider.storeToken(
        token: 'jwt-to-revoke',
        username: 'kratos',
        jti: 'jti-5',
        expiresIn: 3600,
      );
      await provider.logout(null);

      expect(logoutCalled, isTrue);
      expect(provider.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });

    test('logout supprime le JWT local même si le serveur est hors ligne', () async {
      final store = _InMemorySecureStore();
      final storage = SecureSessionStorage(store: store);

      final provider = AuthSessionProvider(
        storage: storage,
        clientFactory: () => MockClient((_) async {
          throw const SocketException('Offline');
        }),
      );

      await provider.storeToken(
        token: 'jwt-offline-logout',
        username: 'nguetche',
        jti: 'jti-6',
        expiresIn: 3600,
      );
      await provider.logout(null);

      expect(provider.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });
  });

  group('RSI 1 — SecureHttp TLS strict', () {
    test('accepte le certificat serveur signé par local_ca.pem', () async {
      final tlsDir =
          '${Platform.environment['USERPROFILE'] ?? ''}\\.signalement_tls';
      final caFile = File('$tlsDir\\local_ca.pem');
      final certFile = File('$tlsDir\\server.pem');
      final keyFile = File('$tlsDir\\server.key');

      if (!caFile.existsSync() || !certFile.existsSync() || !keyFile.existsSync()) {
        return; // Environnement CI sans certificats locaux générés
      }

      final srvCtx = SecurityContext()
        ..useCertificateChain(certFile.path)
        ..usePrivateKey(keyFile.path);
      final server =
          await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, srvCtx);
      server.listen((req) {
        req.response
          ..statusCode = 200
          ..write('{"ok":true}')
          ..close();
      });

      try {
        SecureHttp.initFromPemBytes(await caFile.readAsBytes());
        final res = await SecureHttp.client.get(
          Uri.parse('https://127.0.0.1:${server.port}/ping'),
        );
        expect(res.statusCode, 200);
        expect(res.body, '{"ok":true}');

        // Rejet strict d'un certificat non reconnu (sans local_ca.pem dans le contexte)
        final strictClient = HttpClient(context: SecurityContext(withTrustedRoots: true));
        try {
          await expectLater(
            strictClient
                .getUrl(Uri.parse('https://127.0.0.1:${server.port}/ping'))
                .then((req) => req.close()),
            throwsA(isA<HandshakeException>()),
          );
        } finally {
          strictClient.close(force: true);
        }
      } finally {
        await server.close(force: true);
      }
    });
  });
}
