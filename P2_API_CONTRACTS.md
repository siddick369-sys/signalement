# P2 — Contrats API & Schéma de Données

## 1. Migration `backend_api/migrations/004_p2_admin_audit.sql`
Table `public.audit_logs` (RLS activée, non destructive, idempotente) :
- `id TEXT PRIMARY KEY`
- `actor_id TEXT REFERENCES public.users(id) ON DELETE SET NULL`
- `actor_role TEXT NOT NULL`
- `action TEXT NOT NULL` (`STATUS_CHANGE`, `STATUS_REJECT`, `ROLE_CHANGE`)
- `resource_type TEXT NOT NULL` (`signalement`, `user`)
- `resource_id TEXT NOT NULL`
- `details JSONB NOT NULL DEFAULT '{}'::jsonb`
- `outcome TEXT NOT NULL DEFAULT 'SUCCESS'`
- `created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()`

Index : `idx_audit_logs_created_desc (created_at DESC)`, `idx_audit_logs_resource (resource_type, resource_id)`.

## 2. Endpoints ajoutés / enrichis
- `GET /auth/me` : retourne `{ user_id, username, role }`.
- `GET /api/admin/stats` (`moderator`/`admin`) : `{ total, by_status, by_urgence, urgent_open }`.
- `GET /api/admin/signalements?page=1&per_page=20&status=&type=&urgence=&q=` (`moderator`/`admin`).
- `GET /api/admin/users?page=1&per_page=20` (`admin`) : jamais `password_hash`.
- `PATCH /api/admin/users/<uid>/role` (`admin`) : body `{ role }`, interdit auto-modification et rétrogradation du dernier admin actif (`409`), écrit dans `audit_logs`.
- `GET /api/admin/audit-logs?page=1&per_page=50` (`admin`) : lecture seule (`PUT`/`PATCH`/`DELETE` → `405`).
