# P4.10 — Vérification RLS & Rôles PostgreSQL (Staging `msulkyzljmoieoyrxvyq`)

**Date :** 19 décembre 2026  
**Cible :** `signalement-urbain-staging` (`ref: msulkyzljmoieoyrxvyq`, PostgreSQL **17.12.0.010**).

---

## 1. Rôles PostgreSQL & Propriété des Tables (requêtes `pg_roles` / `pg_tables`)

| Rôle | `rolsuper` | `rolbypassrls` | `rolcanlogin` | Propriétaire tables `public` |
|---|---|---|---|---|
| `postgres` *(utilisé par `DATABASE_URL`)* | `false` | **`true`** | `true` | **Oui (6 tables)** |
| `service_role` | `false` | **`true`** | `false` | Non |
| `authenticator` | `false` | `false` | `true` | Non |
| `anon` | `false` | `false` | `false` | Non |
| `authenticated` | `false` | `false` | `false` | Non |

## 2. Signification exacte de `pg_policies = []` + `rowsecurity = true`

- Toutes les 6 tables (`users`, `signalements`, `signalement_reactions`, `revoked_tokens`, `signalement_status_history`, `audit_logs`) ont `rowsecurity = true` et aucune policy permissive (`pg_policies = []`).
- **Conséquence pour `anon` et `authenticated` (API Data / PostgREST) :** blocage total (*default-deny*, `0` ligne lisible ou modifiable).
- **Conséquence pour `postgres` (`DATABASE_URL` Flask) :** possède `rolbypassrls = true` et est propriétaire des tables. **La RLS ne filtre donc pas les requêtes du backend Flask.**
- **Garantie réelle :** l'autorisation métier est appliquée **exclusivement dans Flask** (`@require_auth`, `_get_user_role`, contrôle `user_id == request.user_id` sur `DELETE`, `role in {'admin', 'moderator'}` sur modération, `role == 'admin'` sur users/audit/CSV).
