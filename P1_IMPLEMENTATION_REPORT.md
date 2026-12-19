# P1 — Rapport d'Implémentation : Cycle de Vie des Signalements

**Date :** 18 décembre 2026  
**Statut :** Implémenté et testé **localement** (non poussé, non déployé, migration Supabase non exécutée sur la base distante).

---

## 1. Modifications Backend (`backend_api/`)

| Fichier | Rôle |
|---|---|
| `backend_api/lifecycle.py` *(nouveau)* | Machine à états canonique (`RECEIVED`, `UNDER_REVIEW`, `IN_PROGRESS`, `RESOLVED`, `REJECTED`), compatibilité ascendante `'ouvert' -> 'RECEIVED'`, validation stricte des transitions et motifs de rejet (`min 5`, `max 500`), rôles habilités (`admin`, `moderator`). |
| `backend_api/migrations/003_p1_lifecycle.sql` *(nouveau)* | Migration PostgreSQL non destructive et idempotente pour Supabase (colonnes `users.role`, `signalements.updated_at`, `signalements.rejection_reason`, table `signalement_status_history`, index composite, RLS activée). |
| `backend_api/db.py` | Ajout de la propriété `rowcount` sur `CompatCursor` pour permettre le contrôle de concurrence optimiste atomique. |
| `backend_api/main_server.py` | Ajout de `PATCH` dans CORS ; mise à jour non destructive de `init_db()` (PG & SQLite) ; sérialisation normalisée (`updated_at`, `rejection_reason`, `status_label`) ; insertion atomique du signalement + événement initial dans `POST /api/signalements` ; ajout de `GET /api/signalements/<sid>/history` (chronologique, paginé, sans ID utilisateur privé) ; ajout de `PATCH /api/signalements/<sid>/status` (JWT + rôle DB + transaction + garde optimiste `WHERE id=? AND statut IN (...)`) ; nettoyage transactionnel de l'historique sur `DELETE`. |
| `backend_api/tests/test_p1_lifecycle.py` *(nouveau)* | Suite `unittest` isolée couvrant 9 scénarios métier, sécurité, concurrence, idempotence B8 et traduction SQL PostgreSQL. |

## 2. Modifications Flutter (`mobile_app_flutter/`)

| Fichier | Rôle |
|---|---|
| `lib/models/signalement_lifecycle.dart` *(nouveau)* | Modèles `SignalementStatusHistoryEntry` et `SignalementHistoryResponse`, helper `SignalementLifecycle` (normalisation, libellés FR, descriptions, couleurs `AppColors`, icônes). |
| `lib/widgets/signalement_timeline.dart` *(nouveau)* | Timeline verticale Material 3 (clair/sombre) gérant : hors-ligne (`En attente d'envoi`), étapes terminées/actuelle/futures, motif de rejet, dossier historique vide, erreur réseau/hors-ligne avec bouton `Réessayer`. |
| `lib/models/signalement.dart` | Ajout rétrocompatible de `updatedAt`, `rejectionReason`, `isSynced` et getter `isPendingOffline`. |
| `lib/core_20_sur_20/b2_sqlite_db.dart` | Migration SQLite locale v2 → v3 non destructive (`updated_at`, `rejection_reason`) ; `markSynced(..., serverStatus: ...)` passe proprement d'`en_attente` à `RECEIVED`. |
| `lib/core_20_sur_20/b8_offline_queue.dart` | Transmet le `statut` retourné par le serveur à `B2SqliteDb.markSynced`. |
| `lib/providers/signalements_provider.dart` | Ajout de `fetchSignalementDetail()` et `fetchSignalementHistory()` chargés **uniquement à la demande** (zéro N+1, zéro polling). |
| `lib/screens/signalement_detail_screen.dart` | Conversion en `StatefulWidget` : chargement unique de l'historique à l'ouverture (ignoré si hors ligne), pull-to-refresh + bouton d'actualisation, `StatusPill` normalisé, affichage de `Mis à jour le` et intégration de `SignalementTimeline`. |
| `lib/core_20_sur_20/b3_b6_paginated_list.dart` | Ajout d'un `StatusPill` de statut (`En attente d'envoi`, `Reçu`, `En cours d'examen`, `En cours de traitement`, `Résolu`, `Rejeté`) sur chaque carte. |
| `test/p1_lifecycle_test.dart` *(nouveau)* | 8 tests unitaires et widgets couvrant normalisation, détection hors ligne, B2/B8 sync, timeline, rejet en thème sombre, dossier legacy et erreur réseau. |

## 3. Ce qui est préservé

- Fonctionnalités **B1 à B8**, **A2**, **A4**, **A5**, refonte **P0** (Design System, `ProfileScreen`, filtres locaux, `AppDrawer`, fenêtre de connectivité).
- Aucun compte administrateur par défaut créé.
- Aucun polling permanent ni requête supplémentaire dans la liste paginée.
