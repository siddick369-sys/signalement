# P7_3_PRODUCTION_BACKUP — Backup certifié Supabase Production avant P7.3

**Verdict final :** **`BACKUP_VERIFIED`**  
**Projet Supabase Production :** `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`, PostgreSQL `17.12`)  
**Date :** 2026-12-20

## 1. Méthode de connexion et sécurité
- **Source d'authentification :** variable `DATABASE_URL` lue localement depuis `.env.render.local` (ignoré par Git), convertie en mémoire vers le **Session Pooler Supabase IPv4** (`aws-0-eu-west-3.pooler.supabase.com:5432`) avec **`sslmode=require`** (aucun identifiant ni mot de passe affiché ou enregistré dans les logs ou rapports).
- **Outil :** `pg_dump` exécuté depuis le conteneur officiel `postgres:17-alpine` (correspondance exacte de version majeure **PostgreSQL 17**).
- **Options :** `--schema=public --no-owner --no-privileges --format=plain`.

## 2. Fichier de sauvegarde généré (hors dépôt Git)
- **Chemin local :** `C:\Users\USER\.signalement_backups\prod_chbvbarvwxnlmwymavft_20261220_125332.sql`
- **Code de sortie `pg_dump` :** `0` (`PG_DUMP_EXIT=0`)
- **Taille :** `1 740 543` octets (~1,74 Mo)
- **SHA-256 :** `FC3C23BEFA3C29DEFC60188A2317BC89BCD1118FCA07DD4AC7C84F53CFEB7596`

## 3. Preuve de restauration dans une base PostgreSQL 17.12 isolée
Restauration exécutée dans un conteneur éphémère isolé `postgres:17-alpine` (`PostgreSQL 17.12`, sans aucun impact sur Production) :
- **Précondition constatée :** sur une base vierge contenant déjà un schéma `public` vide, `psql -v ON_ERROR_STOP=1` s'arrête sur `CREATE SCHEMA public;` (`ERROR: schema "public" already exists`). Après `DROP SCHEMA IF EXISTS public CASCADE;` sur la base cible vierge, la restauration complète réussit avec **`RESTORE_EXIT=0`**.
- **Tables restaurées (`6` tables, toutes avec `rowsecurity = t`) :**
  - `users` (`5` colonnes)
  - `signalements` (`20` colonnes)
  - `signalement_status_history` (`9` colonnes)
  - `signalement_reactions` (`3` colonnes)
  - `revoked_tokens` (`2` colonnes)
  - `audit_logs` (`9` colonnes)
- **Contraintes vérifiées :** `FK_COUNT = 6`, `CHECK_COUNT = 6`.
- **Données et relations vérifiées :**
  - `users_cnt = 1`, `sig_cnt = 1`, `hist_cnt = 1`, `react_cnt = 1`, `rev_cnt = 0`, `audit_cnt = 0` (identique à Production).
  - Jointure `signalements ↔ users ↔ signalement_status_history ↔ signalement_reactions` vérifiée (`sig-1797703019552746`, statut `RECEIVED`, auteur `Sasuke`, `h_cnt = 1`, `r_cnt = 1`).

## 4. Limites documentées (objets Supabase hors `pg_dump --schema=public`)
Ce dump couvre **100% du schéma et des données applicatives `public`**, mais n'inclut pas :
1. Les schémas internes Supabase (`auth.*`, `storage.*`, `realtime.*`, `supabase_migrations.schema_migrations`).
2. Les fichiers binaires stockés dans le bucket privé **Supabase Storage** (`signalements-photos`).
3. Les rôles PostgreSQL gérés par Supabase, secrets Vault et paramètres du Dashboard Supabase.
