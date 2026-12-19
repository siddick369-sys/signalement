# P1 — Audit Technique Initial : Cycle de vie des signalements

**Date :** 18 décembre 2026  
**Projet :** Signalement Urbain (`C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`)  
**Verdict global :** **ABSENT (base minimale existante)** — seule une colonne `statut` figée à `'ouvert'` existe. Aucune machine à états, aucun historique, aucun rôle administrateur et aucune route de changement de statut ne sont implémentés.

---

## 1. État actuel du backend (`backend_api/`)

| Composant | Constat réel |
|---|---|
| Modèle `signalements` (`main_server.py`, `migrations/001_init_supabase.sql`) | Possède `id TEXT PRIMARY KEY`, `statut` (défaut `'ouvert'`), `date_creation` (`TIMESTAMPTZ` PG / `TEXT` SQLite), `user_id`, `urgence`, `service_competent`. **Manquent :** `updated_at`, `rejection_reason`, contrainte `CHECK` sur `statut`. |
| Table `users` | Colonnes `id`, `username`, `password_hash`, `created_at`. **Manque :** colonne `role` (`'citizen'` / `'admin'`). |
| Table d'historique | **Absente.** Aucune table `signalement_status_history`. |
| Endpoints existants | `GET /api/signalements`, `GET /api/signalements/<sid>`, `POST /api/signalements`, `DELETE /api/signalements/<sid>`, `POST /api/signalements/<sid>/reactions`. **Manquent :** `GET /api/signalements/<sid>/history`, `PATCH /api/signalements/<sid>/status`. |
| CORS (`main_server.py`) | Méthodes autorisées : `GET, POST, PUT, DELETE, OPTIONS`. **`PATCH` est absent** et doit être ajouté. |
| Contrôle de rôles | Seule la propriété créateur (`user_id == request.user_id`) existe pour `DELETE`. Aucune séparation citoyen / administrateur / modérateur. |
| Transactions | `CompatConnection` (`db.py`) expose `commit()` et `rollback()`. Les routes actuelles ne font pas de `try/except: conn.rollback()` explicite. |
| Déploiement (`Dockerfile`, `requirements.txt`) | Python 3.11-slim, Flask 3.1.3, PyJWT 2.13.0, psycopg2-binary 2.9.9, gunicorn 22.0.0 (2 workers, 4 threads). Compatible Render Free et Supabase Free. |

### Réponses aux 10 questions d'audit

1. **Champ de statut existant ?** Oui, `statut` (défaut `'ouvert'`).
2. **Valeurs acceptées ?** Aucune validation côté serveur. `'ouvert'` côté serveur, `'en_attente'` côté offline local (`b1_create_form.dart`).
3. **Historique existant ?** Non.
4. **Règles métier de transition ?** Non.
5. **Séparation citoyen / administrateur ?** Non.
6. **Identifiant stable ?** Oui (`id TEXT PRIMARY KEY`, idempotence B8 gérée sur `POST /api/signalements`).
7. **Dates fiables ?** `date_creation` est fiable (UTC), mais il n'existe pas de `updated_at`.
8. **API exposant le suivi ?** Uniquement `statut` et `date_creation`.
9. **Incohérences SQLite / PostgreSQL ?** Types natifs différents (`TIMESTAMPTZ`/`JSONB`/`DOUBLE PRECISION` vs `TEXT`/`REAL`), contraintes `NOT NULL` et FK absentes côté SQLite.
10. **Mécanisme de transaction ?** Disponible via `CompatConnection`, mais sans `rollback()` explicite dans les routes existantes.

## 2. État actuel de Flutter (`mobile_app_flutter/`)

- `lib/models/signalement.dart` : possède `statut = 'ouvert'` et `dateCreation`. Ne possède pas `updatedAt`, `rejectionReason`, ni modèle d'événement historique.
- `lib/providers/signalements_provider.dart` : gère pagination B3, cache SQLite B2, suppression et réactions A2. Ne possède pas de méthode `fetchSignalementDetail()` ni `fetchSignalementHistory()`.
- `lib/screens/signalement_detail_screen.dart` : `StatelessWidget` affichant uniquement `StatusPill(label: item.statut.toUpperCase())` sans timeline, sans date de mise à jour, sans motif de rejet et sans rafraîchissement.
- `lib/core_20_sur_20/b2_sqlite_db.dart` : schéma SQLite v2 sans `updated_at` ni `rejection_reason` ni `is_synced` dans le modèle `Signalement`.
- `lib/core_20_sur_20/b8_offline_queue.dart` : envoie `id` (`offline-<micros>`) comme clé d'idempotence et conserve `is_synced = 0` jusqu'à HTTP 200/201.
- **Bonne nouvelle :** la refonte P0 (`AppTheme`, `AppColors`, `AppSurfaceCard`, `StatusPill`, `EmptyStateView`, `SectionHeader`) est directement réutilisable.

## 3. Contraintes Free Tier & risques

- **Render Free :** pas de polling permanent, pas de worker de fond, pas de ping artificiel. Chargement de l'historique uniquement à l'ouverture de l'écran de détail (`GET /api/signalements/<id>/history`).
- **Supabase Free :** index sur `(signalement_id, created_at ASC)`, pas de N+1 dans `GET /api/signalements` (les historiques ne sont **pas** joints dans la liste paginée).
- **Risque de régression :** conserver la compatibilité avec les anciens enregistrements ayant `statut = 'ouvert'` (traités comme équivalent d'affichage de `RECEIVED`, sans inventer d'historique artificiel).
- **Sécurité :** aucun compte administrateur par défaut ne doit être créé automatiquement. Le rôle est stocké côté serveur (`users.role`, défaut `'citizen'`).

## 4. Plan de modification minimal et sûr

1. **Migration SQL préparée (`migrations/003_p1_lifecycle.sql`)** : ajout idempotent de `users.role`, `signalements.updated_at`, `signalements.rejection_reason`, création de `signalement_status_history` + index + RLS. **Non exécutée sur Supabase distant.**
2. **Backend (`backend_api/lifecycle.py` + `main_server.py`)** :
   - Machine à états explicite et pure (`RECEIVED`, `UNDER_REVIEW`, `IN_PROGRESS`, `RESOLVED`, `REJECTED` ; alias hérité `'ouvert'` → `'RECEIVED'`).
   - Transaction atomique `UPDATE signalements` + `INSERT INTO signalement_status_history` avec `rollback()` sur erreur et verrou logique (`AND statut = ?` anti-concurrence).
   - `POST /api/signalements` enregistre `statut = 'RECEIVED'` et l'événement initial dans la même transaction.
   - `GET /api/signalements/<sid>` expose `updated_at`, `rejection_reason` et `status_label`.
   - `GET /api/signalements/<sid>/history` retourne l'historique chronologique paginé (sans exposer d'ID privé ni de données confidentielles).
   - `PATCH /api/signalements/<sid>/status` réservé strictement à `role IN ('admin', 'moderator')` côté backend (jamais citoyen).
   - Ajout de `PATCH` dans `CORS`.
3. **Flutter** :
   - Modèle `SignalementStatusHistoryEntry` et extension rétrocompatible de `Signalement` (`updatedAt`, `rejectionReason`, `isPendingOffline`).
   - Helper de présentation `SignalementLifecycle` (libellés FR, couleurs clair/sombre, icônes).
   - Widget `SignalementTimeline` (étapes réelles vs futures, motif de rejet, états vide/erreur/hors ligne).
   - Mise à jour de `SignalementDetailScreen` (StatefulWidget avec rafraîchissement manuel ciblé, zéro polling).
   - Mise à jour de `b3_b6_paginated_list.dart` (badge de statut harmonisé sur chaque carte).
   - Mise à jour de `b2_sqlite_db.dart` (migration v3 ajoutant `updated_at` et `rejection_reason` sans perte de données).
