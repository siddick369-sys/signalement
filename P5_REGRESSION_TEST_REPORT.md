# P5 — Rapport d'Audit Final des Tests

**Date :** 19 décembre 2026  

---

| Catégorie | Commande / Cible | Environnement | Résultat |
|---|---|---|---|
| **Backend SQLite** | `python tests/test_p4_10_remediations.py` | SQLite isolé local | **5/5 PASS** (`7.323s`) |
| **Backend SQLite** | `python tests/test_p3_features.py` | SQLite isolé local | **3/3 PASS** (`7.143s`) |
| **Backend SQLite** | `python tests/test_p2_admin.py` | SQLite isolé local | **5/5 PASS** (`15.041s`) |
| **Backend SQLite** | `python tests/test_p1_lifecycle.py` | SQLite isolé local | **9/9 PASS** (`10.331s`) |
| **PostgreSQL (local)** | `test_p1_postgres16.py` *(P1.1)* | PG 16 Docker local | **5/5 PASS** (`55.211s`) |
| **PostgreSQL (staging)** | `signalement-urbain-staging` (`msulkyzljmoieoyrxvyq`) | PG **17.12** Supabase | Schéma 6 tables + RLS + rôles vérifiés |
| **PostgreSQL (prod)** | `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`) | PG **17.12** Supabase | Inspection lecture seule uniquement (`001` présent ; `003/004/005` à appliquer) |
| **Docker** | `docker build -t signalement-backend:p5-check ./backend_api` | Docker Desktop local | **EXIT 0** (image supprimée après test) |
| **Flutter** | `dart analyze lib/ test/` | Flutter local | **0 erreur, 0 warning** (`15 info` préexistants) |
| **Flutter** | `flutter test --no-pub` | Flutter TestBinding | **42/42 PASS** (`00:08 +42`) |
| **Git** | `git diff --check` | Dépôt `main` | **EXIT 0** |
| **HTTP Render / Android physique** | - | - | **NON EXÉCUTÉ** (prévu en campagne post-déploiement `P5_PRODUCTION_TEST_PLAN.md`) |
