# P1.2 — Rapport d'Intégration API (Machine à États, Auth & Mode Visiteur)

**Date :** 19 décembre 2026  

---

## 1. Parcours vérifiés localement (SQLite + PostgreSQL 16)

- **Mode visiteur :** `GET /api/signalements`, `GET /api/signalements/<id>`, `GET /api/signalements/<id>/history` accessibles sans JWT. `POST /api/signalements`, `DELETE /api/signalements/<id>`, `POST /reactions`, `PATCH /status` retournent `401`.
- **Machine à états (`lifecycle.py` & `main_server.py`) :**
  - `POST /api/signalements` crée le dossier en `RECEIVED` et insère l'événement initial dans la **même transaction**.
  - Transitions autorisées (`RECEIVED → UNDER_REVIEW → IN_PROGRESS → RESOLVED`, `RECEIVED/UNDER_REVIEW → REJECTED`) validées (`200`).
  - Sauts d'étape, retours arrière, transitions identiques et modification d'un statut terminal refusés (`409`).
  - Rejet sans motif ou motif `< 5` caractères refusé (`400`).
  - Course critique réelle sur PostgreSQL 16 (`threading.Barrier(2)`) : **`[200, 409]`** et exactement **2** entrées d'historique.
  - Dossier legacy `'ouvert'` normalisé en lecture vers `RECEIVED` avec `is_legacy_without_history: true` (aucun historique inventé).

## 2. Résultats des suites backend

- `backend_api/tests/test_p1_lifecycle.py` (SQLite isolé) : **9/9 PASS** (`98.267s`).
- `backend_api/tests/test_p1_postgres16.py` (PostgreSQL 16 réel) : **5/5 PASS** (`55.211s`).
- **Non testé à distance :** exécution HTTP/HTTPS contre un service Render de staging.
