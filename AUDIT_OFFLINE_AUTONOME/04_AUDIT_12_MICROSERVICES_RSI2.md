# 04 — AUDIT DES 12 MICROSERVICES PÉDAGOGIQUES RSI 2

## 1. Contradiction architecturale à signaler honnêtement
Dans une application 100 % locale sans serveur, il n'existe plus de **microservices réseau distribués** s'exécutant sur un serveur Python distinct. En revanche, l'architecture pédagogique en **12 étapes modulaires** peut être conservée sous forme de **pipeline de services locaux** (chaque module `01..12` conservant son contrat d'entrée/sortie et son rôle pédagogique).

---

## 2. Matrice des 12 composants RSI 2

| Étape | Composant (Python / Dart) | Responsabilité actuelle | Dépendance serveur | Adaptation locale | Risque |
|---|---|---|---|---|---|
| **01** | `01_Maryam/access_control.py` / `visitor_guard.dart` | Contrôle d'accès visiteur (blocage écriture) | Aucune côté Flutter | Conservé tel quel (`AuthSessionProvider.isAuthenticated`) | FAIBLE |
| **02** | `02_Siddick/login_form_receiver.py` / `login_screen.dart`, `register_screen.dart` | Interfaces Login & Inscription | Aucune sur UI ; appel étape 04 au submit | Conserver les écrans ; brancher vers `LocalAuthService` | FAIBLE |
| **03** | `03_Edena/client_validator.py` / `client_validator.dart` | Validation locale formats (username >=3, mdp >=6) | Aucune | Conservé tel quel | FAIBLE |
| **04** | `04_Ayouba/auth_verifier.py` / `auth_http_client.dart` | Envoi `/auth/login` & `/auth/register`, vérif hash | **Totale (Flask)** | Remplacer l'adaptateur HTTP par `LocalAuthService` (SQLite `local_users`) | MODÉRÉ |
| **05** | `05_Faiza/token_issuer.py` / `token_inspector.dart` | Émission jeton `HS256` + `jti` | **Totale (Flask)** | Émission d'un jeton de session local signé ou structuré côté Dart | MODÉRÉ |
| **06** | `06_Julien/token_ttl.py` / `token_countdown.dart` | Calcul TTL (`3600s`) et expiration | Aucune (calcul local) | Conservé tel quel | FAIBLE |
| **07** | `07_Nguetche/token_session.py` / `auth_session_provider.dart` | Sauvegarde `flutter_secure_storage` + `/auth/me` | `/auth/me` au redémarrage | Remplacer l'appel `/auth/me` par vérification locale dans `local_users` + `revoked_tokens` | MODÉRÉ |
| **08** | `08_Kratos/auth_header_builder.py` / `auth_interceptor.dart` | Injection `Authorization: Bearer <token>` | Requêtes HTTP protégées | Conservé comme adaptateur de contexte session pour le pipeline local | FAIBLE |
| **09** | `09_Moubeke/protected_request_sender.py` / `protected_signalement_sender.dart` | Envoi requête protégée création B1 | **Totale (Flask)** | Redirigé vers `LocalSignalementService.create()` | MODÉRÉ |
| **10** | `10_Sakinatou/auth_middleware.py` / `response_handler.dart` | Garde `@require_auth` (`201/401`) | **Totale (Flask)** | Garde locale vérifiant session active + non-révocation avant écriture SQLite | MODÉRÉ |
| **11** | `11_Ita/logout_service.py` / `logout_button.dart` | Révocation `jti` + purge stockage | `/auth/logout` optionnel | Révocation locale dans SQLite + purge `SecureSessionStorage` | FAIBLE |
| **12** | `12_Tres_Simple/post_logout_blocker.py` / `post_logout_test.dart` | Preuve blocage post-déconnexion (`401`) | **Totale (Flask)** | Vérifié localement via le garde de session local (refus si jeton révoqué) | FAIBLE |
