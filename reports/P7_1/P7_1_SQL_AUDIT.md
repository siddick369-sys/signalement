# P7_1_SQL_AUDIT — Audit SQL de `backend_api/migrations/006_p7_features.sql`

**Fichier audité :** [006_p7_features.sql](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/migrations/006_p7_features.sql)  
**Cible :** PostgreSQL 17 (Supabase)

## 1. Vérification structurelle
- **Ordre d'application :** dépend de `public.users` (`001`) et `public.signalements` (`001`). Doit être appliquée après `001`, `003`, `004`, `005`.
- **Colonnes ajoutées sur `public.users` :** `avatar_url`, `status`, `suspended_until`, `moderation_note`, `notifications_enabled`, toutes avec `ADD COLUMN IF NOT EXISTS` et valeurs par défaut sûres (`''`, `'active'`, `TRUE`). Sur PostgreSQL 11+, l'ajout de colonnes `NOT NULL DEFAULT` constant est une opération métadonnées sans réécriture complète de la table (verrou `ACCESS EXCLUSIVE` très bref).
- **Clés étrangères et intégrité :**
  - `push_tokens.user_id` → `users(id) ON DELETE CASCADE`
  - `notification_reads.user_id` → `users(id) ON DELETE CASCADE`
  - `user_blocks.(blocker_id, blocked_id)` → `users(id) ON DELETE CASCADE` + `UNIQUE (blocker_id, blocked_id)`
  - `conversations.(requester_id, recipient_id)` → `users(id) ON DELETE CASCADE`, `signalement_id` → `signalements(id) ON DELETE SET NULL`, `CHECK (status IN ('pending', 'accepted', 'rejected', 'closed'))`
  - `chat_messages.conversation_id` → `conversations(id) ON DELETE CASCADE`, `sender_id` → `users(id) ON DELETE CASCADE`
  - `user_reports.(reporter_id, reported_user_id)` → `users(id) ON DELETE CASCADE`, `decided_by` → `users(id) ON DELETE SET NULL`, `CHECK (status IN ('open', 'in_review', 'resolved', 'dismissed'))`
  - `user_sanctions.user_id` → `users(id) ON DELETE CASCADE`, `admin_id` → `users(id) ON DELETE SET NULL`, `report_id` → `user_reports(id) ON DELETE SET NULL`, `CHECK (action IN ('none', 'warning', 'suspend', 'ban', 'reactivate'))`
- **Index :** 8 index dédiés couvrant les requêtes paginées et filtres (`push_tokens`, `user_blocks`, `conversations`, `chat_messages`, `user_reports`, `user_sanctions`).
- **RLS :** activée sur toutes les 7 nouvelles tables sans politique permissive publique ; l'accès reste réservé au backend via rôle privilégié.

## 2. Anomalies / points d'attention identifiés
| Gravité | Fichier / Objet | Cause | Preuve | Correction recommandée |
|---|---|---|---|---|
| **Faible** | `006_p7_features.sql` (`user_blocks`, `conversations`, `user_reports`, `users.status`) | Absence de contraintes `CHECK` SQL explicites `blocker_id <> blocked_id`, `requester_id <> recipient_id`, `reporter_id <> reported_user_id` et `users.status IN (...)` (actuellement contrôlé dans `p7_features.py`). | Inspection lignes 8–99 de `006_p7_features.sql`. | Optionnel : ajouter ces `CHECK` en défense en profondeur dans une future migration `007` sans impacter les données existantes. |
| **Moyenne** | Stratégie de rollback antérieure (`P7_DATABASE_MIGRATIONS.md`) | Un rollback par `DROP TABLE` détruirait l'historique de chat, modération et sanctions. | Relecture de `P7_DATABASE_MIGRATIONS.md`. | Remplacer par une stratégie **non destructive** ci-dessous. |

## 3. Stratégie de rollback NON DESTRUCTIVE (obligatoire en production)
1. **Ne jamais exécuter `DROP TABLE` sur `conversations`, `chat_messages`, `user_reports` ou `user_sanctions`** une fois des données de production créées.
2. Effectuer une **sauvegarde logique préalable (`pg_dump`)** avant l'application de `006_p7_features.sql`.
3. En cas d'incident post-migration :
   - Désactiver les routes P7 côté backend (redéploiement du tag applicatif précédent) tout en **conservant les tables et données intactes**.
   - Si une table doit être isolée sans perte de données, utiliser `ALTER TABLE ... RENAME TO ..._archive_YYYYMMDD;` plutôt qu'un `DROP TABLE`.
