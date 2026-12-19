# P1 — Rapport de Migration Base de Données

**Date :** 18 décembre 2026  
**Fichier de migration :** [003_p1_lifecycle.sql](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/migrations/003_p1_lifecycle.sql)  
**État d'exécution distante :** **NON EXÉCUTÉE** (en attente d'autorisation explicite).

---

## 1. Nature de la migration

La migration `003_p1_lifecycle.sql` est **strictement additive, non destructive et idempotente** :
- Aucune table existante n'est supprimée ni recréée.
- Aucune ligne existante n'est supprimée.
- Les anciens signalements ayant `statut = 'ouvert'` sont conservés intacts (normalisés en lecture vers `RECEIVED` sans inventer d'historique).

## 2. Changements effectués

### PostgreSQL (Supabase — `003_p1_lifecycle.sql`)
1. `public.users` : ajout de `role TEXT NOT NULL DEFAULT 'citizen'` + contrainte `users_role_check` (`'citizen'`, `'moderator'`, `'admin'`).
2. `public.signalements` : ajout de `updated_at TIMESTAMPTZ` (initialisé à `date_creation` si `NULL`) et `rejection_reason TEXT`.
3. `public.signalement_status_history` : création de la table d'historique avec clé étrangère `ON DELETE CASCADE`, `CHECK` sur `new_status` et `changed_by_role`, `changed_by` (`ON DELETE SET NULL`), et `created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()`.
4. Index créés :
   - `idx_status_history_sig_date (signalement_id, created_at ASC)`
   - `idx_signalements_statut (statut)`
5. Sécurité : `ALTER TABLE public.signalement_status_history ENABLE ROW LEVEL SECURITY;`.

### SQLite mobile (`mobile_app_flutter/lib/core_20_sur_20/b2_sqlite_db.dart`)
- Passage automatique et non destructif de `version: 2` à `version: 3` via `ALTER TABLE` protégé (`updated_at TEXT`, `rejection_reason TEXT`).

## 3. Procédure manuelle recommandée (après autorisation)

1. Exécuter `backend_api/migrations/003_p1_lifecycle.sql` dans l'éditeur SQL de Supabase (ou via MCP Supabase **après** feu vert explicite).
2. Vérifier la présence des colonnes et de la table :
   - `users.role`
   - `signalements.updated_at`, `signalements.rejection_reason`
   - `signalement_status_history` (avec RLS activée)
3. Pour désigner **manuellement** un compte administrateur de test (ne jamais laisser d'identifiant par défaut dans le code) :
   ```sql
   UPDATE public.users SET role = 'admin' WHERE username = '<VOTRE_IDENTIFIANT>';
   ```
4. Déployer le backend mis à jour sur Render (puis vérifier `GET /health` et `GET /api/signalements/<id>/history`).

## 4. Rollback (si nécessaire)

Aucune donnée existante n'étant écrasée, un rollback applicatif vers le commit précédent reste compatible (les nouvelles colonnes nullable / à valeur par défaut sont ignorées par l'ancien code).
