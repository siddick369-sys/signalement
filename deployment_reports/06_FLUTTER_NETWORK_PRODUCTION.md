# 06 — CONFIGURATION RÉSEAU FLUTTER POUR LA PRODUCTION (PHASE 6)

---

## 1. URL publique centralisée (`API_BASE_URL`)

- **Fichier :** `mobile_app_flutter/lib/config/api_config.dart`
- **Mécanisme de build :**
  ```powershell
  flutter build apk --release --flavor secureHttps `
    --dart-define=APP_NETWORK_MODE=secure_https `
    --dart-define=API_BASE_URL=https://MON-SERVICE.onrender.com
  ```
- Lorsque `API_BASE_URL` est fourni :
  - `ApiConfig.isProductionOnline == true` et `ApiConfig.isSecureHttps == true`.
  - `ApiConfig.baseUrl` retourne exactement l'URL HTTPS publique (sans `:5000`, sans `localhost`, sans IP LAN).
  - L'option « IP du serveur (Hotspot) » dans `AppDrawer` est automatiquement remplacée par l'indicateur en lecture seule **« Serveur Cloud HTTPS »**.
- Lorsque `API_BASE_URL` est vide : toutes les configurations de développement (`local_http` / `secure_https` + IP Hotspot) restent intactes.

---

## 2. Robustesse client HTTP, TLS, JWT & Images

- **TLS strict :** `SecureHttp` (`lib/services/secure_http/secure_http_io.dart`) utilise `SecurityContext(withTrustedRoots: true)`, validant nativement les certificats HTTPS publics (Let's Encrypt / Render) sans `badCertificateCallback` ni `HttpOverrides.global`.
- **Timeouts tolérants au réveil Render :** `AuthHttpClient` (`18 s`), `AuthSessionProvider` (`18 s`), `SignalementsProvider` (`18 s`), `B8OfflineQueue.isBackendReachable()` (`8 s`).
- **JWT & Secrets :** aucun secret Supabase (`SUPABASE_SERVICE_ROLE_KEY`, `DATABASE_URL`) n'est embarqué dans Flutter ; seul le JWT utilisateur transite dans `Authorization: Bearer ...` et reste chiffré localement dans Android Keystore (`flutter_secure_storage`).
- **Images privées Supabase Storage :** `AppPhotoGallery` récupère les médias via `SecureHttp.client` sur `${ApiConfig.baseUrl}/api/media/<fichier>`, streamés par Flask depuis le bucket privé Supabase.
