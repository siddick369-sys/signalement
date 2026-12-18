# SUPABASE DEPLOYMENT REPORT — SIGNALEMENT URBAIN

**Date :** 18 décembre 2026  
**Organisation :** `siddick369@gmail.com's Org` (`lroefcklkllpuyvmrbfb`)  
**Plan :** Gratuit (`$0`)

---

## 1. Projet créé
- **Nom :** `signalement-urbain-prod`
- **Référence (`project_id` / `ref`) :** `chbvbarvwxnlmwymavft`
- **Région :** `eu-west-3` (Paris)
- **Statut :** `ACTIVE_HEALTHY`
- **URL API Supabase :** `https://chbvbarvwxnlmwymavft.supabase.co`

---

## 2. Base de données PostgreSQL & Migration
- **Migrations appliquées via Supabase MCP (`apply_migration`) :**
  1. `init_signalement_urbain_schema` (`001_init_supabase.sql`) — `success: true`
  2. `add_reactions_signalement_id_idx` (`idx_reactions_signalement_id`) — `success: true`
- **Tables créées dans `public` :**
  - `public.users` (`id`, `username UNIQUE`, `password_hash`, `created_at`)
  - `public.signalements` (`id`, `type`, `titre`, `description`, `photo_url`, `photos JSONB`, `latitude DOUBLE PRECISION`, `longitude DOUBLE PRECISION`, `statut`, `date_creation TIMESTAMPTZ`, `user_id REFERENCES users`, `urgence`, `service_competent`, compteurs `reactions_*`, `is_synced`)
  - `public.signalement_reactions` (`PRIMARY KEY (user_id, signalement_id)`, `ON DELETE CASCADE`, `CHECK (reaction IN ('jaime','naime_pas','insister'))`)
  - `public.revoked_tokens` (`jti PRIMARY KEY`, `revoked_at TIMESTAMPTZ`)
- **Données initiales :** aucune donnée fictive ni aucun compte admin par défaut injecté.

---

## 3. Supabase Storage (Bucket Privé)
- **Nom du bucket :** `signalements-photos`
- **Visibilité :** **`public = false` (PRIVÉ)**
- **Limite taille fichier :** `10 Mo` (`10485760` octets)
- **Types MIME autorisés :** `image/jpeg`, `image/jpg`, `image/png`, `image/webp`, `image/gif`
- **Sécurité :** aucune clé `service_role` dans Flutter ; accès anonyme direct sur `/storage/v1/object/public/signalements-photos/...` vérifié bloqué (`HTTP 400`).

---

## 4. Vérifications de sécurité & tests exécutés
- **RLS (`pg_class.relrowsecurity`) :** `true` vérifié sur `users`, `signalements`, `signalement_reactions`, `revoked_tokens`, `storage.buckets` et `storage.objects`.
- **Advisors (`get_advisors`) :** 0 alerte critique ; 1 recommandation `unindexed_foreign_keys` corrigée immédiatement par `idx_reactions_signalement_id`.
- **Test SQL transactionnel réel (`BEGIN ... INSERT/UPDATE/ON CONFLICT/GREATEST ... ROLLBACK`) :** `users_ok=1`, `sig_ok=1`, `react_ok=1`, `rev_ok=1` (`ROLLBACK` propre sans polluer la base).

---

## 5. Variables Render liées à Supabase (sans secrets exposés)
- `SUPABASE_URL=https://chbvbarvwxnlmwymavft.supabase.co`
- `SUPABASE_STORAGE_BUCKET=signalements-photos`
- `DATABASE_URL` -> à copier depuis Supabase Dashboard -> *Project Settings -> Database -> Connection string* dans `RENDER_ENV_VARIABLES.txt` (local).
- `SUPABASE_SERVICE_ROLE_KEY` -> à copier depuis Supabase Dashboard -> *Project Settings -> API -> service_role* dans `RENDER_ENV_VARIABLES.txt` (local).

---

## 6. Limitations
- Les tests HTTP end-to-end depuis le conteneur Render vers Supabase PostgreSQL/Storage réels nécessitent `DATABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY` renseignés manuellement lors du déploiement Render.
