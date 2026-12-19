# P1 — Rapport de Validation et Limites

**Date :** 18 décembre 2026  

---

## 1. Matrice d'état honnête

| Niveau | Statut | Détail |
|---|---|---|
| **Implémenté localement** | OUI | Backend (`lifecycle.py`, `main_server.py`, `db.py`, migration SQL) + Flutter (`signalement_lifecycle.dart`, `signalement_timeline.dart`, écran détail, liste, B2/B8). |
| **Testé localement (SQLite isolé)** | OUI | `backend_api/tests/test_p1_lifecycle.py` : **9/9 PASS** (`9.448s`). |
| **Testé sur instance PostgreSQL réelle** | **NON** | Aucun serveur PostgreSQL local actif ; seule la traduction des placeholders `? -> %s` et la syntaxe SQL ont été vérifiées localement. |
| **Testé Flutter (analyse + tests)** | OUI | `flutter analyze` sur les 9 fichiers P1 : **`No issues found! (ran in 2.2s)`**. `flutter test` : **`33/33 PASS`**. |
| **Testé sur appareil physique** | **NON** | Aucun build APK ni test device effectué dans cette mission (interdit sans autorisation). |
| **Déployé sur Render / Supabase** | **NON** | Aucun commit, aucun push GitHub, aucun déploiement Render, aucune migration distante exécutée. |

## 2. Résultats exacts des tests

### Backend (`python tests/test_p1_lifecycle.py`)
- `test_01_create_sets_received_and_initial_history` — **OK**
- `test_02_valid_full_lifecycle_and_chronological_history` — **OK**
- `test_03_invalid_transitions_rejected_with_409` — **OK**
- `test_04_reject_requires_reason_and_terminal_status_locked` — **OK**
- `test_05_authorization_and_unauthenticated_and_not_found` — **OK**
- `test_06_idempotent_b8_sync_and_immutable_history_routes` — **OK**
- `test_07_legacy_open_signalement_without_history` — **OK**
- `test_08_concurrent_update_conflict_guard` — **OK**
- `test_09_sql_placeholder_translation_postgres_compat` — **OK**

### Flutter (`flutter analyze` & `flutter test`)
- **`flutter analyze` (9 fichiers P1) :** `No issues found! (ran in 2.2s)`
- **`flutter test` :** `00:03 +33: All tests passed!`
  - `test/dual_network_mode_test.dart` (2/2)
  - `test/p1_lifecycle_test.dart` (8/8)
  - `test/production_connectivity_test.dart` (17/17)
  - `test/widget_test.dart` (6/6)

## 3. Incidents détectés et corrigés pendant la validation

1. **`test/p1_lifecycle_test.dart` :** import initial `package:mobile_app_flutter/...` corrigé en `package:signalement_urbain/...` (nom réel défini dans `pubspec.yaml`).
2. **Invocation `unittest` :** exécuté via `python tests/test_p1_lifecycle.py` (pas de `__init__.py` dans `tests/`).

## 4. Limites et risques restants

- **Absence de test PostgreSQL live :** avant déploiement en production, exécuter `003_p1_lifecycle.sql` sur une base PostgreSQL Supabase (ou de test) après autorisation explicite et valider les requêtes sur PostgreSQL réel.
- **Absence d'interface d'administration dans Flutter :** `PATCH /api/signalements/<id>/status` est prêt et sécurisé côté backend (pour les rôles `admin` / `moderator` en base), mais aucune UI d'administration citoyenne/agent n'est incluse dans P1 (hors périmètre).
- **Attribution du rôle administrateur :** volontairement manuelle (SQL côté Supabase) afin de ne créer aucun compte privilégié par défaut.
- **Contrôle visuel mobile :** recommandé en modes clair et sombre avant la prochaine génération d'APK.
