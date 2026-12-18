# 01 — ÉTAT DE RÉFÉRENCE INITIAL (BASELINE NON DESTRUCTIVE)

**Date de l'audit :** 18 décembre 2026  
**Racine du projet :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`

---

## 1. État Git
- **Dépôt Git :** Non initialisé (`fatal: not a git repository (or any of the parent directories): .git`).
- **Branche / HEAD / Diff Git :** Indisponibles faute de dépôt `.git` local.
- **Note :** Aucune modification de code source, de configuration ni d'APK n'est effectuée durant cette mission d'audit.

---

## 2. Empreintes SHA-256 des fichiers critiques

| Fichier | SHA-256 |
|---|---|
| `backend_api\main_server.py` | `ADE3779B6870ED9E6C23A6A980B37A4D375F088305CC7DD093AAEDC91948336D` |
| `backend_api\config.py` | `BBBA90828502FC1BE497F7F5987204C1E29BCDCAEFE213C7FCDF71E1F879B887` |
| `mobile_app_flutter\pubspec.yaml` | `DE275979F653C45FC8FD2DC03BD9B74C3A70422FD2F7EC53A673DB712E9CBCF4` |
| `mobile_app_flutter\lib\main.dart` | `B0443A13F86A32FE02616D41A14B4015929C8FB38FBEB3FB0BDC8EF17F34A6B2` |
| `mobile_app_flutter\lib\config\api_config.dart` | `F2D7EB1C40F87E8E4C4E49B93647C5E4533EEE97BD67F68B264016440B60D7AF` |
| `mobile_app_flutter\lib\microservices_rsi2_client\Nguetche\auth_session_provider.dart` | `1D459244EB8D9A6764FDF89A98482D725DC544322DA9D8C69FA166831F3C4182` |
| `mobile_app_flutter\lib\services\secure_session_storage.dart` | `84E2A518652BC25EF6EB6756410AFCE0BC8680F7A7A31E8295CB76EEA748E37E` |
| `mobile_app_flutter\lib\providers\signalements_provider.dart` | `A698558103B28F19325BBC6E04D6FD6D12E836D5D4E6F661D252B393D2586146` |
| `mobile_app_flutter\lib\core_20_sur_20\b1_create_form.dart` | `88A90791EC803FCA85D303EFA248D68FBC1E2FA246ECBE18F12F62058DF55EB5` |
| `mobile_app_flutter\lib\core_20_sur_20\b2_sqlite_db.dart` | `4D6161184D3B8BF6F529D834713C67CA23C4D41373BB3B4C53FA703D3ED4DB9F` |
| `mobile_app_flutter\lib\core_20_sur_20\b3_b6_paginated_list.dart` | `3BE681B79FDBA201398C444E3B8010F8E75F8F514B85D53745DBBD4FC9136619` |
| `mobile_app_flutter\lib\core_20_sur_20\b7_osm_map.dart` | `8E13B9F655E96182D5926211140541D816F975E62AE97706221F6868594C9F09` |
| `mobile_app_flutter\lib\core_20_sur_20\b8_offline_queue.dart` | `CBBB2F6D7BB16C1D8C673B55E844CC266E4E4AFD23E69479777D012088B561A1` |

---

## 3. Versions et composants localisés

- **Langages & SDK :** Python `3.11.8`, Flutter `3.44.6` (`stable`), Dart `3.12.2`, OpenJDK `21.0.13.1` LTS, Gradle `9.1.0`.
- **Dépendances Python :** `Flask 3.1.3`, `Flask-CORS 6.0.5`, `PyJWT 2.13.0`, `Werkzeug 3.1.9`, `cryptography 50.0.0`, `sqlite3 3.43.1`.
- **Dépendances Flutter (`pubspec.lock`) :** `http 1.6.0`, `sqflite 2.4.5`, `path 1.9.1`, `flutter_map 6.2.1`, `latlong2 0.9.1`, `provider 6.1.5+1`, `geolocator 11.1.0`, `flutter_svg 2.3.2`, `flutter_secure_storage 9.2.4`, `image_picker 1.2.4`.
- **Backend Flask :** `backend_api/main_server.py` + `backend_api/config.py` + `backend_api/signalements.db` + `backend_api/microservices_rsi2/01_Maryam/` .. `12_Tres_Simple/`.
- **Services & Modèles Flutter :** `lib/models/signalement.dart`, `lib/providers/signalements_provider.dart`, `lib/services/secure_http/`, `lib/services/secure_session_storage.dart`, `lib/services/photo_picker/`, `lib/core_20_sur_20/`.
- **Tests existants :** `mobile_app_flutter/test/widget_test.dart`, `security_rsi1_rsi3_test.dart`, `dual_network_mode_test.dart`.
