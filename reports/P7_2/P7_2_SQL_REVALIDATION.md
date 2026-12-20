# P7_2_SQL_REVALIDATION — Revalidation SQL après correctif `006_p7_features.sql` (LOT 1)

**Statut :** **`VALIDATED`** (sur PostgreSQL 16.15 Docker isolé ; limitation PG 17 documentée dans `P7_2_POSTGRES17_VALIDATION.md`)

## 1. Exécution sur base vierge isolée (`p7_2_pg_gate`)
- **Passe 1 (`ON_ERROR_STOP=1`) :**
  - `001_init_supabase.sql` : `EXIT=0`
  - `003_p1_lifecycle.sql` : `EXIT=0`
  - `004_p2_admin_audit.sql` : `EXIT=0`
  - `005_p3_evolution.sql` : `EXIT=0`
  - `006_p7_features.sql` : `EXIT=0`
- **Passe 2 (idempotence) :** toutes les 5 migrations terminées avec `EXIT=0` (`already exists, skipping`).

## 2. Contraintes, index, clés étrangères et RLS vérifiés
- **`audit_logs` (`pg_constraint`) :**
  - `audit_logs_action_check` : `STATUS_CHANGE`, `STATUS_REJECT`, `ROLE_CHANGE`, `CSV_EXPORT`, `USER_REPORT_UPDATE`, `USER_SANCTION_NONE`, `USER_SANCTION_WARNING`, `USER_SANCTION_SUSPEND`, `USER_SANCTION_BAN`, `USER_SANCTION_REACTIVATE`.
  - `audit_logs_resource_type_check` : `signalement`, `user`, `user_report`.
- **Tables `public` (`13` tables) :** toutes ont `rowsecurity = t`.
- **Compteurs vérifiés :** `FK_COUNT = 21`, `IDX_COUNT = 34`, `TRIG_COUNT = 0`.
- **Test réel d'application RLS (`SET ROLE app_anon`) :**
  - Sans `GRANT` : `ERROR: permission denied for table users` et `ERROR: permission denied for table conversations`.
  - Avec `GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_anon` : RLS default-deny retourne **`0` ligne** (`users_visible_with_rls = 0`, `conv_visible_with_rls = 0`, `reports_visible_with_rls = 0`).
