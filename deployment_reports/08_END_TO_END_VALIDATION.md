# 08 — VALIDATION DE BOUT EN BOUT (ÉTAPE C — TESTS LOCAUX)

**Date :** 18 décembre 2026

---

## 1. Synthèse des tests réellement exécutés

| Suite de tests | Périmètre vérifié | Résultat |
|---|---|---|
| **Flutter Analyzer** (`flutter analyze`) | Code source complet + `api_config.dart`, `connectivity_service.dart`, `connectivity_info_dialog.dart`, `main.dart`, `app_drawer.dart` | **0 erreur, 0 warning** (`22 info` préexistants) |
| **Flutter Tests** (`flutter test`) | `production_connectivity_test.dart` (Phase 6 `API_BASE_URL` + Phase 7 `ConnectivityService` & fenêtre `Connexion Internet requise`), `security_rsi1_rsi3_test.dart`, `dual_network_mode_test.dart`, `widget_test.dart` (A2/A4/A5, B8, navigation) | **25 / 25 PASS** (`exit code 0`) |
| **Backend `local_http`** (`test_dual_mode_backend.py`) | `/api/signalements`, `/auth/register`, `/auth/login`, `/auth/me`, `/api/upload`, A2/A4/A5, `DELETE`, `/auth/logout` + `401` | **8 / 8 PASS** |
| **Backend `secure_https`** (`test_rsi1_https.py`) | Toutes routes REST + multipart HTTPS + rejet HTTP/certificat non approuvé/expiré/mauvais SAN | **10 / 10 PASS** |
| **Compatibilité Production & PostgreSQL** (`test_pg_compat.py`) | Zéro seed demo/admin en prod, `/health`, `/ready`, `ALLOWED_HOSTS`, `PBKDF2`, traduction SQL `? -> %s`, `?signed=1` protégé (`401`), nettoyage média au `DELETE`, `/ita/list-revoked` | **7 / 7 PASS** |
| **Conteneur Docker Gunicorn** (`test_docker_e2e.py` sur port `5509`) | Image sans `.db`, user `appuser`, `/health` (`200`), `/ready` (`200`), register/login/me/upload/create/list/A2/delete/logout/`401` | **9 / 9 PASS** |

---

## 2. Tests non encore exécutés (en attente Étapes D, E et F)

- **Supabase PostgreSQL & Storage privé réels (Étape D) :** en attente de ton autorisation pour créer le projet `signalement-urbain-prod` (`eu-west-3`), appliquer `001_init_supabase.sql` et créer le bucket privé `signalements-photos`.
- **Tests API publics HTTPS sur Render (Phase 10 / Étape E) :** en attente de ton déploiement manuel sur Render et de la réception de l'URL publique `https://...onrender.com`.
- **Tests physiques Android avec l'APK final en ligne (Étape F) :** l'APK `Signalement_Urbain_Final_Online.apk` ne sera compilé qu'après réception et vérification de l'URL publique Render.
