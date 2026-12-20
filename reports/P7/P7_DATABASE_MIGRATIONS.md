# P7_DATABASE_MIGRATIONS — Migration 006 et stratégie de retour arrière

**Fichier :** [006_p7_features.sql](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/migrations/006_p7_features.sql)  
**Statut Production :** **PRÊTE, NON APPLIQUÉE** (attente d'autorisation explicite).  
**Compatibilité SQLite local :** Miroir automatique idempotent dans `init_p7_sqlite(conn)`.

## Objets créés / modifiés (idempotent)
- `public.users` : ajout de `avatar_url`, `status`, `suspended_until`, `moderation_note`, `notifications_enabled`.
- `public.push_tokens` (RLS activée)
- `public.notification_reads` (RLS activée)
- `public.user_blocks` (RLS activée)
- `public.conversations` (RLS activée, contrainte `status IN ('pending','accepted','rejected','closed')`)
- `public.chat_messages` (RLS activée)
- `public.user_reports` (RLS activée)
- `public.user_sanctions` (RLS activée)

## Stratégie de rollback (en cas de besoin avant données P7)
```sql
DROP TABLE IF EXISTS public.user_sanctions;
DROP TABLE IF EXISTS public.user_reports;
DROP TABLE IF EXISTS public.chat_messages;
DROP TABLE IF EXISTS public.conversations;
DROP TABLE IF EXISTS public.user_blocks;
DROP TABLE IF EXISTS public.notification_reads;
DROP TABLE IF EXISTS public.push_tokens;
ALTER TABLE public.users
  DROP COLUMN IF EXISTS notifications_enabled,
  DROP COLUMN IF EXISTS moderation_note,
  DROP COLUMN IF EXISTS suspended_until,
  DROP COLUMN IF EXISTS status,
  DROP COLUMN IF EXISTS avatar_url;
```
