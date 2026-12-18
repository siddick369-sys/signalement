# 08 — AUDIT DES TESTS ET STRATÉGIE DE NON-RÉGRESSION

## 1. Dépendances des tests actuels
- `backend_api/test_rsi1_https.py` et `test_dual_mode_backend.py` (scratch) : nécessitent Flask, SQLite serveur, HTTP/HTTPS, PyJWT.
- `mobile_app_flutter/test/security_rsi1_rsi3_test.dart` : teste `SecureSessionStorage` (in-memory mock), `AuthSessionProvider` (`MockClient` HTTP), `SecureHttp` (`HttpServer.bindSecure`).
- `mobile_app_flutter/test/dual_network_mode_test.dart` : teste `ApiConfig` et `HttpServer.bind` local.
- `mobile_app_flutter/test/widget_test.dart` : 5 tests widgets/unitaires (navigation, `AuthSessionProvider`, `SignalementsProvider`, `B8OfflineQueue`, `A2/A4/A5`) avec `B2SqliteDb.useMemoryFallback = true`.

## 2. Stratégie de tests si migration vers Offline-First
1. **Tests unitaires des services locaux :** `LocalAuthService` (hachage salé, refus mauvais mot de passe), `RoutingService` (`SERVICE_MAP`), `EmergencyService`.
2. **Tests des repositories SQLite :** CRUD complet, transactions A2, migration v2->v3 sans perte de données, seed initial idempotent.
3. **Tests d'authentification & isolation :** inscription, connexion, mode visiteur, suppression interdite pour un autre compte, logout + révocation locale.
4. **Tests des médias & permissions :** copie durable photo, gestion fichier manquant, refus permission GPS/Caméra.
5. **Tests de pagination :** `pageSize = 10`, déduplication, tri, liste vide.
6. **Tests physiques sur téléphone vierge (sans PC) :** installation APK seul, création avec photo+GPS, fermeture forcée (kill), relance et vérification persistance SQLite + session + photos, mode avion complet.
