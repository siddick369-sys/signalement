# P1 — Architecture et Règles Métier du Cycle de Vie

**Date :** 18 décembre 2026  
**Statut :** Conception validée pour implémentation locale

---

## 1. Machine à états officielle

États canoniques (en majuscules, stockés en base) :

| Code statut | Libellé FR | Description citoyenne | Terminal |
|---|---|---|---|
| `RECEIVED` | Reçu | Le signalement a été accepté et enregistré par le serveur. | Non |
| `UNDER_REVIEW` | En cours d'examen | Le dossier est en cours d'analyse par les services concernés. | Non |
| `IN_PROGRESS` | En cours de traitement | L'intervention sur le terrain a commencé. | Non |
| `RESOLVED` | Résolu | Le problème signalé a été déclaré résolu. | Oui |
| `REJECTED` | Rejeté | Le signalement n'a pas été retenu (motif obligatoire). | Oui |

### Compatibilité ascendante avec les données existantes
- Les anciens signalements portant `statut = 'ouvert'` sont **normalisés en lecture** vers `RECEIVED` (sans modification destructive en base ni fabrication de fausses transitions historiques).
- Les signalements hors ligne en file locale (`is_synced = 0`) portent un indicateur **local distinct** : **`En attente d'envoi`**. Ils ne sont **jamais** affichés comme `RECEIVED` tant que le serveur n'a pas retourné HTTP `200` ou `201`.

### Transitions autorisées

```text
RECEIVED     ──► UNDER_REVIEW
RECEIVED     ──► REJECTED        (motif obligatoire)
UNDER_REVIEW ──► IN_PROGRESS
UNDER_REVIEW ──► REJECTED        (motif obligatoire)
IN_PROGRESS  ──► RESOLVED
```

Toute autre transition est **refusée (HTTP 409 Conflict)**, y compris :
- Saut d'étape (`RECEIVED → RESOLVED`, `RECEIVED → IN_PROGRESS`, `UNDER_REVIEW → RESOLVED`).
- Retour arrière (`IN_PROGRESS → UNDER_REVIEW`, `UNDER_REVIEW → RECEIVED`).
- Modification d'un état terminal (`RESOLVED → *`, `REJECTED → *`).
- Transition identique / doublon (`X → X`).

---

## 2. Règles métier & sécurité

1. **Rôles utilisateurs (`users.role`) :**
   - Valeur par défaut à l'inscription : `'citizen'`.
   - Rôles autorisés à modifier un statut : `'admin'` ou `'moderator'` (vérifiés en base à chaque appel `PATCH`, jamais uniquement dans le JWT ou Flutter).
   - **Aucun compte administrateur par défaut** n'est créé automatiquement.
2. **Motif de rejet obligatoire :**
   - Pour `new_status == 'REJECTED'`, `reason` doit être une chaîne non vide (min. 5 caractères, max. 500 caractères). Sinon HTTP `400 Bad Request`.
   - Le motif est stocké dans `signalements.rejection_reason` et dans `signalement_status_history.reason`.
3. **Intégrité transactionnelle & concurrence :**
   - La mise à jour de `signalements` et l'insertion dans `signalement_status_history` s'exécutent dans **une seule transaction**.
   - Garde optimiste atomique : `UPDATE signalements SET statut = ?, updated_at = ?, rejection_reason = ? WHERE id = ? AND statut IN (...)` — si `rowcount == 0`, rollback et HTTP `409 Conflict` (empêche deux transitions concurrentes de produire un historique incohérent ou en double).
   - En cas d'exception, `conn.rollback()` est systématiquement exécuté.
4. **Immuabilité de l'historique :**
   - Aucune route `PUT`, `PATCH` ou `DELETE` n'est exposée sur `/api/signalements/<id>/history`.
   - La table `signalement_status_history` est protégée par RLS sur Supabase PostgreSQL.
5. **Confidentialité :**
   - L'endpoint public `GET /api/signalements/<id>/history` n'expose **ni** l'identifiant interne `changed_by` **ni** le mot de passe ou données privées de l'agent. Il expose uniquement `changed_by_role` (ex. `'service'` / `'citizen'`).

---

## 3. Schéma de données cible

### Colonnes ajoutées (non destructives)
- `users.role TEXT NOT NULL DEFAULT 'citizen'` (check `'citizen'`, `'moderator'`, `'admin'`)
- `signalements.updated_at TIMESTAMPTZ` (PG) / `TEXT` (SQLite)
- `signalements.rejection_reason TEXT`

### Nouvelle table `signalement_status_history`

| Colonne | Type PG | Type SQLite | Rôle |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `TEXT PRIMARY KEY` | UUID v4 |
| `signalement_id` | `TEXT NOT NULL REFERENCES signalements(id) ON DELETE CASCADE` | `TEXT NOT NULL` | Dossier concerné |
| `previous_status` | `TEXT` (nullable pour création) | `TEXT` | Ancien statut (`NULL` à la création) |
| `new_status` | `TEXT NOT NULL` | `TEXT NOT NULL` | Nouveau statut |
| `comment` | `TEXT` | `TEXT` | Commentaire optionnel |
| `reason` | `TEXT` | `TEXT` | Motif de rejet (si `REJECTED`) |
| `changed_by` | `TEXT REFERENCES users(id) ON DELETE SET NULL` | `TEXT` | Auteur interne (non exposé publiquement) |
| `changed_by_role` | `TEXT NOT NULL DEFAULT 'service'` | `TEXT NOT NULL DEFAULT 'service'` | Rôle public (`citizen` / `service`) |
| `created_at` | `TIMESTAMPTZ NOT NULL DEFAULT NOW()` | `TEXT NOT NULL` | Horodatage UTC |

Index : `idx_status_history_sig_date ON signalement_status_history(signalement_id, created_at ASC)`.

---

## 4. Contrat d'API REST

| Méthode | Route | Auth | Rôle | Réponses |
|---|---|---|---|---|
| `GET` | `/api/signalements/<id>` | Optionnelle | Public | `200` (inclut `statut`, `updated_at`, `rejection_reason`), `404` |
| `GET` | `/api/signalements/<id>/history` | Optionnelle | Public | `200` (`history[]`, `current_status`, `rejection_reason`, `is_legacy_without_history`, `total`, `page`, `per_page`), `404` |
| `PATCH` | `/api/signalements/<id>/status` | JWT requis | `admin` / `moderator` | `200` (signalement + entrée créée), `400`, `401`, `403`, `404`, `409` |
| `POST` | `/api/signalements` | JWT requis | Tout utilisateur | `201` (`statut: 'RECEIVED'` + événement initial transactionnel) ou `200` (idempotence B8) |

---

## 5. Respect des contraintes Free Tier

- **Render Free :** aucun polling, aucun worker en arrière-plan, aucun ping keep-alive.
- **Supabase Free :** zéro requête N+1 dans `GET /api/signalements`, chargement de l'historique uniquement à l'ouverture de l'écran de détail, pagination supportée sur `/history` (`page`, `per_page`, défaut 50, max 100).
