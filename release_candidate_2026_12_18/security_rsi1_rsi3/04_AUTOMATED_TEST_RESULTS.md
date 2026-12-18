# 04 — RÉSULTATS DES TESTS AUTOMATISÉS (RSI 1 & RSI 3)

**Date :** 18 décembre 2026

---

## 1. Analyse statique Flutter (`flutter analyze`)

- **Commande :** `flutter analyze`
- **Résultat :** **0 erreur**, **0 warning**, **22 remarques `info` préexistantes** (aucun nouvel avertissement ni erreur introduit par RSI 1 ou RSI 3).

---

## 2. Tests unitaires et d'intégration Flutter (`flutter test`)

- **Commande :** `flutter test`
- **Résultat :** **16 / 16 PASS** (code de sortie `0`).

### Détail `test/security_rsi1_rsi3_test.dart` (11/11 PASS)
1. `RSI 3 — SecureSessionStorage saveToken, readToken, readSession et deleteToken` — PASS
2. `RSI 3 — SecureSessionStorage propage les erreurs de stockage` — PASS
3. `RSI 3 — AuthSessionProvider storeToken sauvegarde avant activation et ne fuite pas le JWT` — PASS
4. `RSI 3 — AuthSessionProvider storeToken échoue proprement si le stockage sécurisé échoue` — PASS
5. `RSI 3 — AuthSessionProvider restoreSession restaure la session sur /auth/me 200` — PASS
6. `RSI 3 — AuthSessionProvider restoreSession supprime le JWT sur 401 (expiré ou révoqué)` — PASS
7. `RSI 3 — AuthSessionProvider restoreSession conserve le JWT si le serveur est inaccessible` — PASS
8. `RSI 3 — AuthSessionProvider restoreSession sans jeton reste en mode visiteur sans appel réseau` — PASS
9. `RSI 3 — AuthSessionProvider logout révoque côté serveur et supprime le stockage sécurisé` — PASS
10. `RSI 3 — AuthSessionProvider logout supprime le JWT local même si le serveur est hors ligne` — PASS
11. `RSI 1 — SecureHttp TLS strict accepte le certificat serveur signé par local_ca.pem` — PASS (incluant le rejet `HandshakeException` par un `HttpClient` sans la CA locale contre le serveur TLS réel).

*Note méthodologique :* Les tests `AuthSessionProvider` utilisent un `_InMemorySecureStore` (pour simuler `FlutterSecureStorage` et les erreurs Keystore sur la VM Dart sans appareil Android) et `MockClient` pour les réponses HTTP `/auth/me` et `/auth/logout`. Le test `SecureHttp` utilise un `HttpServer.bindSecure` réel et les certificats réels de `C:\Users\USER\.signalement_tls\`.

### Détail `test/widget_test.dart` (5/5 PASS)
- `App launches with MultiProvider and shows 2 navigation destinations (Liste, Carte)` — PASS
- `AuthSessionProvider stores token for 3600s and clears on logout` — PASS
- `SignalementsProvider deduplicates and adds created signalement in real time` — PASS
- `B8OfflineQueue enqueue and B2SqliteDb pending tracking` — PASS
- `A2ReactionBar, A4UrgenceBadge and A5ServiceBadge render without regression` — PASS

---

## 3. Tests d'intégration Backend HTTPS (`test_rsi1_https.py`)

- **Serveur :** `werkzeug.serving.make_server("127.0.0.1", 5501, main_server.app, ssl_context=...)` avec `server.pem` / `server.key` et vérification stricte via `local_ca.pem`.
- **Résultat :** **10 / 10 PASS** (code de sortie `0`) :
  1. `HTTPS GET /api/signalements -> 200` — PASS
  2. `HTTPS POST /auth/register -> 201 (expires_in=3600)` — PASS
  3. `HTTPS POST /auth/login -> 200` — PASS
  4. `HTTPS GET /auth/me -> 200` — PASS
  5. `HTTPS POST /api/upload -> 200 (URL https://...)` — PASS
  6. `HTTPS POST /api/signalements -> 201` (+ cleanup `DELETE` 200) — PASS
  7. `HTTPS POST /auth/logout + rejet du jeton révoqué sur GET /auth/me -> 401` — PASS
  8. `Rejet du trafic HTTP en clair sur le port TLS` — PASS
  9. `Rejet d'un certificat auto-signé non approuvé (SSLError)` — PASS
  10. `Rejet d'un certificat expiré et d'un certificat avec SAN IP incorrect (SSLError)` — PASS
