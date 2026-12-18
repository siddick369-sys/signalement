# 08 — VERDICT CTO FINAL : SÉCURISATION RSI 1 (HTTPS/TLS) & RSI 3 (PERSISTANCE JWT)

**Date :** 18 décembre 2026  
**Projet :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`  
**APK généré :** `mobile_app_flutter\build\app\outputs\flutter-apk\app-debug.apk` (`189 499 890` octets, `12/18/2026 09:44:30`, SHA-256 `8F0055AE440B300C3BC3261F4B687AFFF74E5AA5AC9A2F3C3414621408662F6D`)

---

## 1. Matrice de certification par niveau

| Axe | CODE | AUTOMATED | DEVICE (Redmi Android 15) | DEMO |
|---|---|---|---|---|
| **RSI 1 — HTTPS / TLS strict** | **VALIDÉ** (`SecureHttp`, `network_security_config.xml`, `usesCleartextTraffic="false"`, CA locale `local_ca.pem`, `main_server.py` TLS) | **VALIDÉ** (`10/10` tests Python HTTPS + `SecureHttp` contre `HttpServer.bindSecure` + rejet certificat non approuvé) | **NOT TESTED** (aucun appareil Android détecté en USB via `flutter devices`) | **AVEC LIMITATIONS** (validé en code/tests/APK, à tester sur le téléphone avant 12h00) |
| **RSI 3 — Persistance sécurisée JWT** | **VALIDÉ** (`SecureSessionStorage` via `flutter_secure_storage`, `AuthSessionProvider.storeToken` / `restoreSession` / `logout`, `login_screen.dart`, `register_screen.dart`, `main.dart`) | **VALIDÉ** (`11/11` tests `security_rsi1_rsi3_test.dart` + `5/5` `widget_test.dart`) | **NOT TESTED** (aucun appareil Android détecté en USB via `flutter devices`) | **AVEC LIMITATIONS** (validé en code/tests/APK, test kill/relance sur téléphone requis avant 12h00) |
| **Non-régression (B1–B8, A2/A4/A5, 12 microservices)** | **VALIDÉ** | **VALIDÉ** (`flutter analyze` 0 erreur / 0 warning ; `flutter test` `16/16` PASS) | **NOT TESTED** sur ce nouvel APK | **AVEC LIMITATIONS** |

---

## 2. Verdict global

> **VERDICT : `CERTIFIED_WITH_LIMITATIONS`**

**Justification factuelle :**
- **Ce qui est pleinement prouvé :**
  - Le backend Flask supporte nativement HTTPS/TLS avec un certificat SAN (`192.168.1.235`, `127.0.0.1`, `localhost`) signé par une CA locale isolée hors dépôt (`C:\Users\USER\.signalement_tls\`). Toutes les routes critiques (`/api/signalements`, `/auth/register`, `/auth/login`, `/auth/me`, `/api/upload`, `/auth/logout`) passent en HTTPS et rejettent le trafic HTTP en clair, les certificats auto-signés non approuvés, les certificats expirés et les SAN incorrects (`10/10` PASS).
  - Le client Flutter impose TLS strict sans `badCertificateCallback` ni `HttpOverrides.global` et persiste le JWT via `flutter_secure_storage` (Android Keystore / `EncryptedSharedPreferences`), avec restauration via `/auth/me`, conservation sécurisée si le serveur est injoignable, et purge complète à la déconnexion (`16/16` `flutter test` PASS, `flutter analyze` 0 erreur / 0 warning).
  - L'APK debug Android intégrant ces deux modules compile avec succès (`exit code 0`, `189 499 890` octets).
- **Pourquoi `CERTIFIED_WITH_LIMITATIONS` et non `CERTIFIED` :**
  - Aucun appareil Android physique n'était connecté en USB lors de cette session (`flutter devices` ne détectait que Windows, Chrome et Edge). Les scénarios matériels sur le Redmi 13C / Android 15 (installation du nouvel APK, handshake TLS réel sur Wi-Fi local, kill & relance de l'app pour vérifier Android Keystore) n'ont donc pas pu être exécutés et sont honnêtement marqués `NOT TESTED`.

---

## 3. Actions manuelles pour finaliser la démonstration avant 12h00

1. Brancher le **Redmi 13C** en USB et installer le nouvel APK :
   `flutter install` (ou copier `mobile_app_flutter\build\app\outputs\flutter-apk\app-debug.apk`).
2. Démarrer le backend HTTPS sur le PC (sur le Wi-Fi `192.168.1.235`) :
   `python backend_api\main_server.py` (vérifier l'affichage TLS actif au démarrage).
3. Vérifier sur le téléphone :
   - Connexion utilisateur -> fermeture complète (kill) -> réouverture -> session restaurée automatiquement via `GET /auth/me`.
   - Déconnexion -> fermeture complète -> réouverture -> retour en mode visiteur.
   - Création / consultation / upload photo en HTTPS.
