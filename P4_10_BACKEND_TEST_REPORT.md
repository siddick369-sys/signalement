# P4.10 — Rapport des Tests Backend

**Date :** 19 décembre 2026  

---

| Suite | Environnement | Résultat | Durée |
|---|---|---|---|
| `python tests/test_p4_10_remediations.py` | SQLite isolé local | **5/5 PASS** (`OK`) | `7.525s` |
| `python tests/test_p3_features.py` | SQLite isolé local | **3/3 PASS** (`OK`) | `7.419s` |
| `python tests/test_p2_admin.py` | SQLite isolé local | **5/5 PASS** (`OK`) | `13.746s` |
| `python tests/test_p1_lifecycle.py` | SQLite isolé local | **9/9 PASS** (`OK`) | `11.143s` |
| Vérif rôles + propriété + RLS (`execute_sql`) | **PostgreSQL 17.12 Staging** (`msulkyzljmoieoyrxvyq`) | **PASS** (lecture seule) | - |
| Tests HTTP Render live | Render | **NON EXÉCUTÉ** (pas de déploiement) | - |

**Total tests Python exécutés en P4.10 :** **22/22 PASS** (`EXIT_CODES: P410=0 P3=0 P2=0 P1=0`).
