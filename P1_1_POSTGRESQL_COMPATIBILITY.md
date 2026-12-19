# P1.1 — Audit de Compatibilité PostgreSQL 16

**Date :** 19 décembre 2026  
**Moteur testé :** `postgres:16-alpine` (conteneur local éphémère, détruit après exécution).

---

## 1. Exécution des migrations SQL sur PostgreSQL 16

- Exécution de `backend_api/migrations/001_init_supabase.sql` puis deux exécutions consécutives de `backend_api/migrations/003_p1_lifecycle.sql` via `psql -v ON_ERROR_STOP=1`.
- **Résultat :** **0 erreur**. La seconde exécution affiche les `NOTICE` PostgreSQL attendues (`already exists, skipping`) et confirme l'**idempotence complète**.

## 2. Vérification point par point sur PostgreSQL 16

| Élément | Constat réel sur PostgreSQL 16 |
|---|---|
| Placeholders `? -> %s` (`db.py`) | `translate_qmark_to_percent_s` traduit correctement toutes les nouvelles requêtes P1 (`IN (?,?)`, `INSERT`, `UPDATE`, `SELECT`). |
| `CompatCursor.rowcount` (`db.py`) | Retourne `1` lors d'un `UPDATE` réussi et `0` lorsqu'une transaction concurrente a déjà modifié `statut`. |
| `TIMESTAMPTZ` (`date_creation`, `updated_at`, `created_at`) | Les chaînes ISO-8601 UTC passées via `psycopg2` sont acceptées et retournées sous forme de `datetime.datetime` aware, puis sérialisées en `.isoformat()`. |
| `JSONB` (`photos`) | `json.dumps(photos)` est accepté sans erreur lors du `INSERT INTO public.signalements` et désérialisé proprement dans `_serialize_signalement_row`. |
| Contraintes & Clés étrangères | `users_role_check`, `new_status CHECK`, `changed_by_role CHECK`, `ON DELETE CASCADE` (`signalement_id`), `ON DELETE SET NULL` (`changed_by`) validés. |
| Index | `idx_status_history_sig_date (signalement_id, created_at ASC)` et `idx_signalements_statut (statut)` créés et valides. |
| Transactions & Rollback | `create_signalement`, `update_signalement_status` et `delete_signalement` exécutent `conn.commit()` en bloc atomique et `conn.rollback()` en cas d'exception ou `rowcount == 0`. |
| Concurrence réelle (`test_03_real_concurrent_patch_on_pg16`) | Deux threads synchronisés par `threading.Barrier(2)` exécutant `PATCH /status` sur le même dossier : **`[200, 409]`** et exactement **2** lignes d'historique (`RECEIVED` + `UNDER_REVIEW`). |
| Données historiques (`'ouvert'`) | Un dossier inséré avec `statut = 'ouvert'` avant migration est lu comme `statut: 'RECEIVED'`, `is_legacy_without_history: true`, sans aucune ligne fabriquée. |

## 3. Suite d'intégration exécutée (`backend_api/tests/test_p1_postgres16.py`)

- **Résultat :** **`Ran 5 tests in 55.211s — OK`** (5/5 PASS sur `postgres:16-alpine`).
- **Limite honnête :** bien que validé sur PostgreSQL 16 local avec les mêmes migrations SQL, l'environnement de production Supabase (connexion Pooler IPv4/port 6543, latence réseau et données existantes réelles) n'a pas encore exécuté `003_p1_lifecycle.sql`.
