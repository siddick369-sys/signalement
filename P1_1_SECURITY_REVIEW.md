# P1.1 — Revue de Sécurité (RLS, Auth, Rôles & Confidentialité)

**Date :** 19 décembre 2026  

---

## 1. Audit Supabase RLS (`003_p1_lifecycle.sql`)

- **Activation RLS :** `ALTER TABLE public.signalement_status_history ENABLE ROW LEVEL SECURITY;` est bien présent dans `003_p1_lifecycle.sql`, en complément des 4 tables déjà protégées dans `001_init_supabase.sql` (`users`, `signalements`, `signalement_reactions`, `revoked_tokens`).
- **Preuve PostgreSQL 16 (`test_04_rls_enabled_on_all_tables_and_blocks_unprivileged_role`) :**
  - `pg_class.relrowsecurity = true` vérifié sur les **5 tables**.
  - Un rôle non privilégié (`anon_audit`) ayant `SELECT/INSERT/UPDATE/DELETE` sur le schéma `public` obtient **`0` ligne** sur `signalement_status_history` et `signalements` (politique *default-deny* sans `CREATE POLICY` public).
- **Mise en garde honnête (Backend privilégié) :**
  - Le backend Flask se connecte via `DATABASE_URL` avec un rôle privilégié qui **contourne la RLS**.
  - La RLS protège donc contre tout accès direct via l'API Data / PostgREST Supabase, **mais ne suffit pas à elle seule** : l'isolation des droits dépend entièrement des contrôles applicatifs Flask.

## 2. Contrôles applicatifs côté Backend (`main_server.py` & `lifecycle.py`)

| Contrôle | Implémentation vérifiée | Statut |
|---|---|---|
| Changement de statut (`PATCH /api/signalements/<sid>/status`) | `@require_auth` (JWT + `revoked_tokens`) + requête SQL `SELECT role FROM users WHERE id=?` vérifiant `role in {'admin', 'moderator'}` en base. | **VALIDÉ** (`401` si non connecté, `403` si citoyen) |
| Compte administrateur par défaut | Aucun compte admin/modérateur créé dans `init_db()`, `001_init_supabase.sql` ou `003_p1_lifecycle.sql`. Rôle par défaut à l'inscription : `'citizen'`. | **VALIDÉ** |
| Immuabilité de l'historique | Aucune route `PUT`/`PATCH`/`DELETE` sur `/api/signalements/<sid>/history` (`405 Method Not Allowed`). | **VALIDÉ** |
| Confidentialité de l'historique public | `get_signalement_history()` ne sélectionne **pas** `changed_by` et n'expose que `changed_by_role` (`'citizen'` ou `'service'`). | **VALIDÉ** |
| Absence de clé sensible dans Flutter | `SUPABASE_SERVICE_ROLE_KEY` et `DATABASE_URL` restent strictement côté backend (`config.py`, `storage_service.py`). Aucune référence dans `mobile_app_flutter/`. | **VALIDÉ** |
| CORS | `PATCH` ajouté dans `methods` CORS (`main_server.py` L60, L68) pour autoriser les futurs clients Web admin éventuels sans bloquer l'API existante. | **VALIDÉ** |

## 3. Audit Authentification & Mode Visiteur

- **Mode visiteur :**
  - `GET /api/signalements`, `GET /api/signalements/<id>`, `GET /api/signalements/<id>/history` accessibles sans JWT (lecture publique citoyenne).
  - `POST /api/signalements`, `DELETE /api/signalements/<id>`, `POST /api/signalements/<id>/reactions`, `PATCH /api/signalements/<id>/status` protégés par `@require_auth` (`401` sans jeton valide).
  - Côté Flutter : `VisitorGuard` bloque toujours la création (`B1CreateForm`), les réactions A2 redirigent vers `LoginScreen`, le bouton supprimer reste masqué si `!isCreator`.
- **Aucune régression détectée** sur l'expiration JWT (`3600s`), la révocation `/auth/logout`, ni le mode visiteur.
