# P1.1 — Revue de Non-Régression (Machine à États, B2/B8 & Suites de Tests)

**Date :** 19 décembre 2026  

---

## 1. Audit de la machine à états (`backend_api/lifecycle.py`)

- **Transitions autorisées vérifiées :**
  - `RECEIVED → UNDER_REVIEW`
  - `RECEIVED → REJECTED` (motif 5..500 caractères obligatoire)
  - `UNDER_REVIEW → IN_PROGRESS`
  - `UNDER_REVIEW → REJECTED` (motif 5..500 caractères obligatoire)
  - `IN_PROGRESS → RESOLVED`
- **Transitions interdites vérifiées (`409 Conflict`) :** sauts d'étape, retours en arrière, transitions identiques (`X → X`), modification d'un état terminal (`RESOLVED` / `REJECTED`).
- **Résilience aux timeouts / rejeux :**
  - Rejeu d'un `PATCH /status` après timeout alors que le 1er a réussi : `curr == raw_new` → `409 Conflict`, **aucun doublon d'historique**.
  - Rejeu d'un `POST /api/signalements` (B8) avec le même `id` : retourne `200 ("Signalement déjà synchronisé")`, **aucun doublon ni de signalement ni d'historique**.

## 2. Audit SQLite local B2 & file hors ligne B8

- **Migration v2 → v3 (`b2_sqlite_db.dart`) :** `ALTER TABLE` protégés par `try/catch` ajoutant `updated_at TEXT` et `rejection_reason TEXT` sans perte des signalements ni des éléments en attente (`is_synced = 0`).
- **Distinction local / serveur :**
  - Hors ligne (`is_synced = 0` ou `statut == 'en_attente'`) → `Signalement.isPendingOffline == true` → affiché **`En attente d'envoi`**, jamais `Reçu`.
  - L'écran de détail n'interroge pas `/history` pour un élément `isPendingOffline`.
  - Après `POST /api/signalements` réussi, `b8_offline_queue.dart` transmet le `statut` serveur (`RECEIVED`) à `B2SqliteDb.markSynced(...)`.
  - En cas de synchronisation partielle (1 succès, 1 échec), seul l'élément accepté passe à `is_synced = 1` (`RECEIVED`) ; l'élément en échec reste `is_synced = 0` avec `last_error` renseigné.
- **Rafraîchissement de la timeline :** `SignalementDetailScreen` privilégie `_historyResponse!.currentStatus` lorsque l'appel serveur réussit, et `fetchSignalementDetail()` met à jour `_items` et le cache `B2SqliteDb` sans écraser les données par un cache obsolète.

## 3. Résultats des suites de tests

| Suite | Résultat | Remarques honnêtes |
|---|---|---|
| `backend_api/tests/test_p1_lifecycle.py` (SQLite isolé) | **9/9 PASS** (`98.267s — OK`) | Réexécuté pendant P1.1. |
| `backend_api/tests/test_p1_postgres16.py` (PostgreSQL 16 réel) | **5/5 PASS** (`55.211s — OK`) | Exécuté sur conteneur éphémère `postgres:16-alpine`. |
| `flutter analyze` (9 fichiers P1) | **0 issue** (`ran in 2.2s`) | Exécuté sur le code Flutter final (non modifié depuis). |
| `flutter test` (`dual_network_mode`, `p1_lifecycle`, `production_connectivity`, `widget_test`) | **33/33 PASS** | Exécuté sur le code Flutter final (non modifié depuis ; la relance pendant P1.1 a subi un blocage de verrou Dart Windows et a été annulée). |

## 4. Défauts corrigés pendant P1.1

- Aucun défaut fonctionnel ou de sécurité démontré nécessitant une correction de code applicatif ; ajout de `backend_api/tests/test_p1_postgres16.py` pour couvrir réellement PostgreSQL 16, la concurrence multi-threads et la RLS.
