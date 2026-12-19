# P5 — Comparaison des Schémas Supabase (Production vs Staging)

**Date :** 19 décembre 2026  
**Production :** `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`, PG 17.12, région `eu-west-3`)  
**Staging :** `signalement-urbain-staging` (`msulkyzljmoieoyrxvyq`, PG 17.12, région `eu-west-3`)

---

## Matrice de comparaison réelle (lecture seule sur `information_schema` & `pg_tables`)

| Migration | Production (`chbvbarvwxnlmwymavft`) | Staging (`msulkyzljmoieoyrxvyq`) | Action requise sur Production | Risque |
|---|---|---|---|---|
| `001_init_supabase.sql` | **Appliquée** (4 tables : `users`, `signalements`, `signalement_reactions`, `revoked_tokens`, `rowsecurity = true`) | **Appliquée** | Aucune | Nul |
| `003_p1_lifecycle.sql` | **ABSENTE** (`users.role`, `updated_at`, `rejection_reason`, `signalement_status_history` manquants) | **Appliquée** | **À appliquer (étape 1)** | Faible (additif, idempotent, `updated_at = date_creation`) |
| `004_p2_admin_audit.sql` | **ABSENTE** (`audit_logs` manquante) | **Appliquée** | **À appliquer (étape 2)** | Nul (nouvelle table + RLS) |
| `005_p3_evolution.sql` | **ABSENTE** (`resolution_photo_url`, `idx_status_history_created_desc`, contrainte `CSV_EXPORT` manquants) | **Appliquée** | **À appliquer (étape 3)** | Nul (additif, dépend de `003` et `004`) |

- **Storage Bucket `signalements-photos` :** déjà présent et identique sur Production (`public = false`, `10 Mo`, MIME images uniquement).
