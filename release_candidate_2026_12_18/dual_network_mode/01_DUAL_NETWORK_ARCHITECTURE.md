# 01 — ARCHITECTURE DOUBLE MODE RÉSEAU (`LOCAL_HTTP` / `SECURE_HTTPS`)

**Date :** 18 décembre 2026  
**Projet :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`

---

## 1. Principe architectural

Une seule variable de configuration contrôle le transport réseau de bout en bout, sans aucune condition dispersée dans les contrôleurs, fournisseurs ou microservices :

| Mode | Variable Backend (`APP_NETWORK_MODE`) | Variable Flutter (`--dart-define=APP_NETWORK_MODE=...`) | Variante Android (`--flavor`) | Transport |
|---|---|---|---|---|
| **HTTP local** (TP / LAN Wi-Fi) | `local_http` | `local_http` | `localHttp` | `http://192.168.1.235:5000` (Android) / `http://localhost:5000` (Web/Desktop) |
| **HTTPS sécurisé** (défaut / futur déploiement) | `secure_https` | `secure_https` | `secureHttps` | `https://192.168.1.235:5000` (Android) / `https://localhost:5000` (Web/Desktop) |

---

## 2. Point unique de vérité (Single Source of Truth)

- **Backend :** `backend_api/config.py` lit `APP_NETWORK_MODE` (`local_http` ou `secure_https`, avec rétrocompatibilité `DISABLE_TLS=1`) et détermine si `main_server.py` active `ssl_context=(SSL_CERT_FILE, SSL_KEY_FILE)`. Les URLs d'upload (`build_upload_url`) reflètent automatiquement le schéma de la requête (`http://` ou `https://`).
- **Frontend Flutter :**
  - `mobile_app_flutter/lib/config/api_config.dart` expose `ApiConfig.networkMode`, `ApiConfig.isLocalHttp`, `ApiConfig.isSecureHttps`, `ApiConfig.scheme` et `ApiConfig.baseUrl`.
  - `mobile_app_flutter/lib/services/secure_http/secure_http_io.dart` adapte `SecureHttp.init()` selon `ApiConfig.isLocalHttp` (`http.Client()` en HTTP local, ou `IOClient` + `SecurityContext` + `assets/certs/local_ca.pem` en HTTPS strict).
  - **Tous les modules** (`AuthHttpClient`, `AuthorizedHttpClient`, `SignalementsProvider`, `B8OfflineQueue`, `B5HttpsClient`, `AuthSessionProvider`, `PostLogoutTest`, `AppPhotoGallery`, et les 12 microservices RSI 2) consomment exclusivement `ApiConfig.baseUrl` et `SecureHttp.client`.
