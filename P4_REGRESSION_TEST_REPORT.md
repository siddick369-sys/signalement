# P4.7 — Rapport Complet des Tests de Non-Régression

**Date :** 19 décembre 2026  

---

| Suite / Commande | Environnement | Code sortie | Total | PASS | FAIL | SKIP | Limites honnêtes |
|---|---|---|---|---|---|---|---|
| `python tests/test_p1_lifecycle.py` | SQLite isolé local | `0` | 9 | 9 | 0 | 0 | SQLite ≠ PostgreSQL |
| `python tests/test_p2_admin.py` | SQLite isolé local | `0` | 5 | 5 | 0 | 0 | SQLite ≠ PostgreSQL |
| `python tests/test_p3_features.py` | SQLite isolé local | `0` | 3 | 3 | 0 | 0 | SQLite ≠ PostgreSQL |
| `test_p1_postgres16.py` *(exécuté en P1.1)* | PG 16 Docker local | `0` | 5 | 5 | 0 | 0 | Non relancé en P4 (code P1 inchangé) |
| Vérif SQL schéma + RLS + Storage (`execute_sql`) | **PG 17.12 Staging** (`msulkyzljmoieoyrxvyq`) | `0` | 3 | 3 | 0 | 0 | Lecture seule / métadonnées |
| `dart analyze lib/ test/` | Flutter local | `0` | - | 0 err/warn | 0 | - | 15 `info` préexistants hors P0-P3 |
| `flutter test --no-pub` | Flutter TestBinding | `0` | 40 | 40 | 0 | 0 | Fallback mémoire pour `sqflite` |
| `git diff --check` | Dépôt local `main` | `0` | - | OK | 0 | - | Warnings CRLF/LF Windows uniquement |
| Tests HTTP Render live | Render | - | - | - | - | - | **NON EXÉCUTÉ** (pas de déploiement) |
| Tests smartphone Android physique | Redmi 13C / Android 15 | - | - | - | - | - | **NON EXÉCUTÉ** (pas de build APK) |
