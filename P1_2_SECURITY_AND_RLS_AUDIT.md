# P1.2 — Audit Sécurité, Supabase RLS & Stockage Privé

**Date :** 19 décembre 2026  

---

## 1. Supabase RLS

- Vérifié sur **PostgreSQL 16 local** (`test_04_rls_enabled_on_all_tables_and_blocks_unprivileged_role`) :
  - `relrowsecurity = true` sur les 5 tables : `users`, `signalements`, `signalement_reactions`, `revoked_tokens`, `signalement_status_history`.
  - Un rôle non privilégié (`anon_audit`) avec `GRANT SELECT, INSERT, UPDATE, DELETE` lit **`0` ligne** sur `signalements` et `signalement_status_history` (default-deny sans `CREATE POLICY` public).
- **Rappel critique :** le backend Flask utilise `DATABASE_URL` (rôle privilégié contournant la RLS). La sécurité repose donc sur les contrôles applicatifs dans `main_server.py`.

## 2. Contrôles applicatifs vérifiés

| Scénario | Résultat |
|---|---|
| Élévation de privilèges à l'inscription | **BLOQUÉ** (`role` non lu depuis le JSON, défaut `'citizen'` en base). |
| Changement de statut par un citoyen (`PATCH /status`) | **BLOQUÉ** (`403 Forbidden`, vérifié en base). |
| Changement de statut sans JWT | **BLOQUÉ** (`401 Unauthorized`). |
| Modification / suppression directe de l'historique (`/history`) | **BLOQUÉ** (`405 Method Not Allowed`). |
| Fuite de `changed_by` dans l'historique public | **ABSENTE** (`changed_by` n'est pas sélectionné dans la requête SQL publique). |
| Compte administrateur par défaut | **ABSENT** dans `init_db()` et dans les migrations SQL. |
| Suppression par un non-créateur | **BLOQUÉE** (`403 Forbidden`). |

## 3. Stockage des photos (`backend_api/storage_service.py`)

- Utilise `SUPABASE_SERVICE_ROLE_KEY` exclusivement côté backend (jamais dans Flutter).
- Upload via `/storage/v1/object/<bucket>/<safe_name>` (`x-upsert: false`, nom UUID généré, `os.path.basename` contre path traversal).
- Contrôle d'extension (`ALLOWED_IMAGE_EXTENSIONS`), de MIME (`ALLOWED_IMAGE_MIMES`) et de taille (`MAX_UPLOAD_BYTES = 10 Mo`) dans `main_server.py`.
- Lecture via proxy backend `/api/media/<filename>` (`object/authenticated/...`) ou URL signée temporaire (`?signed=1`, authentification requise, `expires_in=3600`).
- **Limite honnête :** aucun test live sur un bucket privé Supabase Storage de staging n'a pu être réalisé faute de projet staging distinct.
