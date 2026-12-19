# P1.2 — Rapport de Synchronisation Hors Ligne (B2 / B8)

**Date :** 19 décembre 2026  

---

## 1. Vérification du code et des tests locaux

- **Distinction local / serveur :**
  - Un signalement créé hors ligne est enregistré avec `is_synced = 0`, `statut = 'en_attente'`, et affiché **`En attente d'envoi`** (jamais `Reçu`).
  - `SignalementDetailScreen` n'appelle pas `/history` tant que `item.isPendingOffline == true`.
- **Idempotence & gestion des doublons :**
  - `b8_offline_queue.dart` envoie l'identifiant local `id` (`offline-<micros>`) comme clé d'idempotence.
  - `POST /api/signalements` détecte un `id` existant et renvoie `200 ("Signalement déjà synchronisé")` sans dupliquer ni le signalement ni l'historique (`test_06_idempotent_b8_sync_and_immutable_history_routes`).
- **Synchronisation partielle et échecs :**
  - Seuls les éléments ayant reçu HTTP `200` ou `201` appellent `B2SqliteDb.markSynced(sid, serverStatus: serverStatus)` (qui met à jour `is_synced = 1` et `statut = 'RECEIVED'`).
  - Les éléments en erreur réseau/timeout restent `is_synced = 0` avec `last_error` renseigné.
- **Migration SQLite v2 → v3 (`b2_sqlite_db.dart`) :** `ALTER TABLE` protégés par `try/catch` ajoutant `updated_at` et `rejection_reason` sans perte de données locales.

## 2. Limites honnêtes

- Testé via le fallback mémoire (`B2SqliteDb.useMemoryFallback = true`) dans `flutter test`, **non testé sur `sqflite` Android réel** (fermeture forcée + redémarrage d'un téléphone physique).
- Scénario K (réponse serveur reçue suivie d'un crash avant écriture SQLite locale) : couvert côté serveur par l'idempotence (`200` au rejeu), non simulé bout-en-bout sur appareil physique.
