# P5 — Plan d'Application des Migrations sur Production

**Cible :** `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`) — **À EXÉCUTER UNIQUEMENT SUR AUTORISATION EXPLICITE**

---

## Ordre impératif d'exécution

1. **`003_p1_lifecycle.sql`** (ajoute `users.role`, `signalements.updated_at`, `signalements.rejection_reason`, crée `signalement_status_history` + index + RLS).
2. **`004_p2_admin_audit.sql`** (crée `audit_logs` + index + RLS).
3. **`005_p3_evolution.sql`** (ajoute `signalements.resolution_photo_url`, `idx_status_history_created_desc`, étend `audit_logs_action_check` avec `CSV_EXPORT`).

## Vérification post-migration (lecture seule)
- Vérifier `rowsecurity = true` sur les 6 tables (`pg_tables`).
- Vérifier la présence des colonnes `users.role`, `signalements.updated_at`, `rejection_reason`, `resolution_photo_url`.
- Vérifier qu'aucun dossier existant (`statut = 'ouvert'`) n'a été altéré ou supprimé.
