# P1.1 — Audit Indépendant Préproduction : Synthèse Exécutive

**Date :** 19 décembre 2026  
**Périmètre :** Backend Flask (`lifecycle.py`, `db.py`, `main_server.py`, `003_p1_lifecycle.sql`, `test_p1_lifecycle.py`, `test_p1_postgres16.py`) & Application Flutter (`signalement_lifecycle.dart`, `signalement_timeline.dart`, `signalement.dart`, `b2_sqlite_db.dart`, `b8_offline_queue.dart`, `signalements_provider.dart`, `signalement_detail_screen.dart`, `b3_b6_paginated_list.dart`).

---

## 1. Verdict Global

> **`READY_WITH_LIMITATIONS`**

P1 est techniquement cohérent, sûr et **testé sur un véritable moteur PostgreSQL 16** (en plus de SQLite et Flutter). Aucun défaut bloquant n'a été détecté dans la machine à états, les transactions, la sécurité des rôles, l'idempotence B8 ou les requêtes PostgreSQL 16.  
Les limitations restantes tiennent uniquement au fait que **la migration `003_p1_lifecycle.sql` n'a pas encore été exécutée sur Supabase distant**, que **Render n'a pas encore été redéployé avec le code P1**, et qu'**aucun test physique sur téléphone Android** n'a été réalisé pour P1.

---

## 2. Matrice d'audit et de preuves

| Domaine | Statut | Preuve |
|---|---|---|
| Migrations SQL `001` + `003` sur **PostgreSQL 16** | **VALIDÉ** | Appliquées deux fois sur `postgres:16-alpine` via `psql -v ON_ERROR_STOP=1` (0 erreur, idempotence confirmée). |
| Requêtes SQL, `TIMESTAMPTZ`, `JSONB`, `rowcount`, concurrence sur **PostgreSQL 16** | **VALIDÉ** | `backend_api/tests/test_p1_postgres16.py` : **5/5 PASS** (`55.211s`), incluant course critique multi-threads `[200, 409]`. |
| Machine à états, transitions, motif de rejet, idempotence B8 | **VALIDÉ** | `backend_api/tests/test_p1_lifecycle.py` : **9/9 PASS** (`98.267s`) + `test_p1_postgres16.py` **5/5 PASS**. |
| Supabase RLS (`003_p1_lifecycle.sql`) & séparation `citizen` / `admin` | **VALIDÉ AVEC LIMITATIONS** | RLS vérifiée activée sur 5 tables + `anon_audit` bloqué (`0` ligne). Limitation : le backend utilise `DATABASE_URL` (privilégié), donc la sécurité repose sur le contrôle `role` dans Flask. |
| Authentification, JWT, Mode Visiteur, A2, suppression créateur | **VALIDÉ** | Inspection directe `main_server.py`, `VisitorGuard`, `b3_b6_paginated_list.dart`, `signalement_detail_screen.dart` + tests backend/Flutter. |
| Stockage local SQLite v3 & file hors ligne B8 | **VALIDÉ AVEC LIMITATIONS** | `b2_sqlite_db.dart` (upgrade v2→v3 non destructif), `b8_offline_queue.dart`, `p1_lifecycle_test.dart` (testé avec fallback mémoire ; non testé sur `sqflite` Android physique). |
| Flutter UI/UX, Timeline, clair/sombre, navigation | **VALIDÉ AVEC LIMITATIONS** | `flutter analyze` (0 issue) et `flutter test` (**33/33 PASS**) validés sur ce code exact avant P1.1 (aucune modif Flutter en P1.1 ; blocage de verrou Dart Windows lors de la relance parallèle). |
| Exécution sur Supabase Cloud & Render Production | **NON TESTÉ** | Interdit sans autorisation explicite (aucun push, aucun déploiement, aucune migration distante). |
| Test visuel sur appareil Android physique (Redmi 13C) | **NON TESTÉ** | Hors périmètre de cette mission (aucun APK compilé). |

---

## 3. Étapes obligatoires avant activation en production

1. Sur autorisation explicite : exécuter `backend_api/migrations/003_p1_lifecycle.sql` sur le projet Supabase `signalement-urbain-prod`.
2. Committer et pousser le code vers GitHub, puis déclencher le déploiement Render.
3. Vérifier `/health`, `GET /api/signalements`, `GET /api/signalements/<id>/history` et un signalement existant (`statut: RECEIVED`, `is_legacy_without_history: true`).
4. Compiler et tester l'APK final sur appareil Android physique (thèmes clair/sombre, mode hors ligne B8, synchronisation et timeline).
