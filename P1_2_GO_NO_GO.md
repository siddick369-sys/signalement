# P1.2 — Décision Go / No-Go & Gate vers P2

**Date :** 19 décembre 2026  

## Verdict Final P1.2

> **`P1_2_CERTIFIED_WITH_LIMITATIONS` — `P2_AUTHORIZED`**

### Résumé des preuves
- **Staging Supabase dédié créé et isolé :** `signalement-urbain-staging` (`msulkyzljmoieoyrxvyq`, PostgreSQL **17.12**, parité exacte avec prod `17.12`).
- **Production `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`) :** strictement **intacte**.
- **Migrations `001` + `003` + idempotence :** validées sur PostgreSQL **17.12** staging (`{"success": true}` + `idempotent_ok`).
- **RLS sur 5 tables :** `rls_enabled = true`, rôles `anon` et `authenticated` bloqués à `0` ligne sur staging.
- **Bucket privé `signalements-photos` :** créé sur staging (`public: false`, 10 Mo, MIME whitelist).
- **Tests backend :** SQLite `9/9 PASS`, PostgreSQL 16 réel `5/5 PASS` (incluant concurrence multi-threads `[200, 409]`).
- **Flutter :** `flutter analyze` (0 issue) et `flutter test` (`33/33 PASS`) validés sur les SHA-256 actuels.

### Limitations non bloquantes pour P2 local/staging
- Pas de service Render de staging séparé (backend testé localement).
- Pas de test physique sur smartphone Android.

**Décision :** passage autorisé à **Phase C — P2 Administration & Modération**.
