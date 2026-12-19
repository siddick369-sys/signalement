# P1.2 — Certification Staging Supabase (PostgreSQL 17.12)

**Date :** 19 décembre 2026  
**Projet Staging :** `signalement-urbain-staging` (`ref: msulkyzljmoieoyrxvyq`, région `eu-west-3`, plan `free`, `ACTIVE_HEALTHY`)  
**Projet Production (NON TOUCHÉ) :** `signalement-urbain-prod` (`ref: chbvbarvwxnlmwymavft`)  
**Verdict P1.2 :** **`P1_2_CERTIFIED_WITH_LIMITATIONS`** — **`P2_AUTHORIZED`**

---

## 1. Parité Staging / Production vérifiée

- **PostgreSQL Staging :** `PostgreSQL 17.12 on aarch64-unknown-linux-gnu` (`17.12.0.010`).
- **PostgreSQL Production :** `17.12.0.010`.
- **Écart de version : AUCUN** (parité majeure/mineure exacte).

## 2. Migrations & Idempotence vérifiées sur Staging (`msulkyzljmoieoyrxvyq`)

1. `001_init_supabase` appliquée via `apply_migration` : `{"success": true}`.
2. `003_p1_lifecycle` appliquée via `apply_migration` : `{"success": true}`.
3. Ré-exécution d'idempotence de `003_p1_lifecycle` via `execute_sql` : `idempotent_ok`.
4. 12 index présents et valides (`pg_indexes`).

## 3. Sécurité RLS & Storage privé vérifiés sur Staging (`msulkyzljmoieoyrxvyq`)

- `relrowsecurity = true` vérifié sur les **5 tables** (`users`, `signalements`, `signalement_reactions`, `revoked_tokens`, `signalement_status_history`).
- `SET LOCAL ROLE anon` : **`0` ligne** sur les 5 tables (transaction annulée par `ROLLBACK`).
- `SET LOCAL ROLE authenticated` : **`0` ligne** sur `users`, `signalements`, `signalement_status_history` (transaction annulée par `ROLLBACK`).
- Bucket privé `signalements-photos` créé sur staging : `public: false`, `file_size_limit: 10485760` (10 Mo), MIME images uniquement (`image/jpeg`, `image/jpg`, `image/png`, `image/webp`, `image/gif`).

## 4. Limites honnêtes restantes

- Aucun backend Render de staging séparé n'est déployé (les tests HTTP/API/concurrence ont été validés sur PostgreSQL 16 local `5/5 PASS` et SQLite `9/9 PASS`).
- Aucun test physique sur téléphone Android (`sqflite` natif) n'a été réalisé dans cette session.
