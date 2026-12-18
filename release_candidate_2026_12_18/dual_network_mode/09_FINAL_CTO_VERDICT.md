# 09 — VERDICT CTO FINAL : DOUBLE MODE `LOCAL_HTTP` / `SECURE_HTTPS`

**Date :** 18 décembre 2026  
**Projet :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`

---

## 1. Artefacts APK générés

- **`localHttp` :** `mobile_app_flutter\build\app\outputs\flutter-apk\app-localhttp-debug.apk`
  - Taille : `157 638 823` octets (`12/18/2026 10:00:21`)
  - SHA-256 : `A67E3B6E64C39DA72961FEB3BF515C55D3239B1957B53B922BD876898A379BBE`
- **`secureHttps` :** `mobile_app_flutter\build\app\outputs\flutter-apk\app-securehttps-debug.apk`
  - Taille : `157 638 627` octets (`12/18/2026 10:02:25`)
  - SHA-256 : `E0FBB551FD63FB866020F4525A32431F4F341FFBEDE5AC3CB85C512382A10AD3`

---

## 2. Matrice de certification

| Composant | CODE | AUTOMATED | DEVICE (Redmi 13C) | DEMO |
|---|---|---|---|---|
| **Mode `LOCAL_HTTP`** | **VALIDÉ** (`APP_NETWORK_MODE=local_http`, `ApiConfig`, `SecureHttp`, flavor `localHttp` restreint aux hôtes locaux) | **VALIDÉ** (`8/8` backend HTTP + `18/18` Flutter `--dart-define=APP_NETWORK_MODE=local_http` + APK `localHttp` compilé) | **NOT TESTED** (aucun appareil Android détecté en USB via `flutter devices`) | **AVEC LIMITATIONS** (prêt pour démonstration LAN Wi-Fi dès installation de l'APK `localHttp` sur le Redmi 13C) |
| **Mode `SECURE_HTTPS`** | **VALIDÉ** (`APP_NETWORK_MODE=secure_https`, TLS strict `local_ca.pem`, `cleartextTrafficPermitted="false"`) | **VALIDÉ** (`10/10` backend HTTPS + `18/18` Flutter `--dart-define=APP_NETWORK_MODE=secure_https` + APK `secureHttps` compilé) | **NOT TESTED** (aucun appareil Android détecté en USB) | **AVEC LIMITATIONS** (pour déploiements sécurisés / tests HTTPS) |
| **RSI 3 (Persistance JWT)** | **VALIDÉ** (`flutter_secure_storage`, `/auth/me`, logout) | **VALIDÉ** (`security_rsi1_rsi3_test.dart` inclus dans les `18/18` tests des deux modes) | **NOT TESTED** sur appareil réel | **AVEC LIMITATIONS** |
| **B1–B8, A2/A4/A5, 12 microservices RSI 2** | **VALIDÉ** (préservés sans refonte) | **VALIDÉ** (`flutter analyze` 0 erreur / 0 warning ; `widget_test.dart` + tests backend HTTP/HTTPS) | **NOT TESTED** sur ces nouveaux APK | **AVEC LIMITATIONS** |

---

## 3. Verdict global

> **VERDICT : `CERTIFIED_WITH_LIMITATIONS`**

- **Ce qui est garanti :**
  - L'application bascule proprement entre `local_http` et `secure_https` via une seule configuration centralisée (`APP_NETWORK_MODE`) côté backend et Flutter, avec deux *product flavors* Android isolés (`localHttp` vs `secureHttps`).
  - Aucun mécanisme de sécurité (`badCertificateCallback`, `HttpOverrides.global`, suppression de certificats ou stockage JWT en clair) n'a été contourné.
  - Les deux suites automatisées backend (`8/8` HTTP et `10/10` HTTPS) et Flutter (`18/18` dans chacun des deux modes) ainsi que les deux compilations APK ont toutes réussi (`exit code 0`).
- **Ce qui reste à exécuter manuellement sur le Redmi 13C :**
  - Les 10 étapes de `07_REDMI_DEMO_PROCEDURE.md` sur le téléphone physique (installation de `app-localhttp-debug.apk` et démarrage de `python main_server.py` avec `$env:APP_NETWORK_MODE="local_http"`).
