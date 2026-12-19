# P4.3 — Audit PostgreSQL 17.12 & Supabase Staging

**Date :** 19 décembre 2026  
**Cible auditée :** `signalement-urbain-staging` (`ref: msulkyzljmoieoyrxvyq`, PostgreSQL **17.12.0.010**)  
**Production (`chbvbarvwxnlmwymavft`) :** **NON TOUCHÉE**.

---

## 1. Structure & Migrations (`001`, `003`, `004`, `005`)
- Inspection directe via `information_schema.columns` sur `msulkyzljmoieoyrxvyq` : les **6 tables** (`users`, `signalements`, `signalement_reactions`, `revoked_tokens`, `signalement_status_history`, `audit_logs`) et **45 colonnes** sont conformes (types `TIMESTAMPTZ`, `JSONB`, `DOUBLE PRECISION`, clés étrangères `ON DELETE CASCADE` / `SET NULL`, contraintes `CHECK`).

## 2. Audit RLS (`pg_tables` & `pg_policies`)
- `pg_tables.rowsecurity = true` vérifié sur **les 6 tables** du schéma `public`.
- `pg_policies` sur `public` et `storage` retourne `[]` (**aucune policy permissive**).
- **Interprétation rigoureuse :**
  - Les rôles `anon` et `authenticated` via l'API Data / PostgREST sont soumis à la politique *default-deny* (`0` ligne accessible).
  - Le résultat `auth_audit_logs: 0` prouve ce blocage côté PostgREST, **mais** le backend Flask utilise `DATABASE_URL` (rôle privilégié contournant la RLS). L'isolation métier repose donc sur les contrôles Flask (`@require_auth`, `_get_user_role`).

## 3. Supabase Storage (`signalements-photos`)
- Vérification `storage.buckets` sur `msulkyzljmoieoyrxvyq` :
  - `id = 'signalements-photos'`, `public = false`, `file_size_limit = 10485760` (10 Mo), `allowed_mime_types = ['image/jpeg', 'image/jpg', 'image/png', 'image/webp', 'image/gif']`.
- Aucun objet direct accessible publiquement sans passer par `/api/media/<filename>` ou une URL signée générée par `service_role` côté backend (`storage_service.py`).
- **Limite honnête :** aucun test d'upload HTTP réel contre le bucket Storage staging n'a été exécuté (pas de backend Render de staging connecté à `msulkyzljmoieoyrxvyq`).
