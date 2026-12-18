# 06 — RÉSULTATS DES TESTS AUTOMATISÉS (DOUBLE MODE)

**Date :** 18 décembre 2026

---

## 1. Backend en HTTP local (`APP_NETWORK_MODE=local_http`)
- **Script :** `test_dual_mode_backend.py`
- **Résultat :** **8 / 8 PASS** (code de sortie `0`)
  - `GET /api/signalements` -> `200`
  - `POST /auth/register` -> `201` (`expires_in=3600`)
  - `POST /auth/login` -> `200`
  - `GET /auth/me` -> `200`
  - `POST /api/upload` -> `200` (URL `http://127.0.0.1:5503/uploads/...`)
  - `POST /api/signalements` (A4 urgence + A5 routage) -> `201` (+ cleanup `DELETE` `200`)
  - `POST /api/signalements/<id>/reactions` (A2) -> `200`
  - `POST /auth/logout` + `GET /auth/me` sur jeton révoqué -> `401`

---

## 2. Backend en HTTPS sécurisé (`APP_NETWORK_MODE=secure_https`)
- **Script :** `test_rsi1_https.py`
- **Résultat :** **10 / 10 PASS** (code de sortie `0`)
  - Toutes les routes REST JSON + upload multipart HTTPS (`https://...`) + révocation `401`
  - Rejet du trafic HTTP en clair sur le port TLS
  - Rejet de certificat auto-signé non approuvé, expiré et mauvais SAN IP (`SSLError`)

---

## 3. Analyse statique Flutter
- **Commande :** `flutter analyze`
- **Résultat :** **0 erreur**, **0 warning**, **22 remarques `info` préexistantes**.

---

## 4. Tests Flutter en mode `local_http`
- **Commande :** `flutter test --dart-define=APP_NETWORK_MODE=local_http`
- **Résultat :** **18 / 18 PASS** (code de sortie `0`) :
  - `2/2` `dual_network_mode_test.dart` (inclut requête réelle sur `HttpServer.bind` en HTTP local)
  - `11/11` `security_rsi1_rsi3_test.dart` (RSI 3 stockage/restauration/déconnexion + RSI 1 `SecureHttp` TLS strict)
  - `5/5` `widget_test.dart` (navigation Liste/Carte, `AuthSessionProvider`, `SignalementsProvider`, `B8OfflineQueue`/`B2SqliteDb`, `A2ReactionBar`/`A4UrgenceBadge`/`A5ServiceBadge`)

---

## 5. Tests Flutter en mode `secure_https`
- **Commande :** `flutter test --dart-define=APP_NETWORK_MODE=secure_https`
- **Résultat :** **18 / 18 PASS** (code de sortie `0`) — exactement les mêmes 18 tests.

*Note : Les tests unitaires `AuthSessionProvider` utilisent un stockage en mémoire et `MockClient` sur la VM Dart ; les tests HTTP/TLS réseau utilisent de vrais serveurs `HttpServer.bind` / `HttpServer.bindSecure` ; aucun test matériel sur Redmi 13C n'a été exécuté.*
