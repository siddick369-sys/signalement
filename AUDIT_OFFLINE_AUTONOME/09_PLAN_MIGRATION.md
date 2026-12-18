# 09 — PLAN DE MIGRATION TECHNIQUE (SI VALIDÉ PAR LE GROUPE)

*Note : Aucun fichier n'est modifié durant cette phase d'audit.*

1. **Lot M1 — Schéma SQLite v3 & Seed initial (`b2_sqlite_db.dart`) :**
   - Ajouter tables `local_users`, `local_reactions`, `local_revoked_tokens` dans `onCreate` et `onUpgrade` (`oldVersion < 3`).
   - Pré-charger un jeu initial réaliste de signalements à Ngaoundéré + compte démo (`demo` / `password123` haché avec sel) uniquement si les tables sont vides.
2. **Lot M2 — Services métier locaux (`lib/services/local/`) :**
   - `LocalAuthService` (inscription, login, `/auth/me` local, logout avec révocation locale).
   - `LocalMediaService` (copie durable dans `ApplicationDocumentsDirectory` — ajout éventuel de `path_provider` dans `pubspec.yaml` ou chemin `sqflite`/`Directory` natif).
   - `RoutingService` (`SERVICE_MAP` A5) + `LocalReactionService` (A2 transactionnel).
3. **Lot M3 — Branchement Providers & Écrans :**
   - `SignalementsProvider` lit et pagine directement `B2SqliteDb.getAll()` en mode autonome.
   - `AuthSessionProvider` et `AuthHttpClient` utilisent un adaptateur local (`LocalAuthService`) lorsqu'un mode `offline_autonomous` est actif.
   - `B1CreateForm` sauvegarde directement le signalement + photos durables + routage A5 dans SQLite.
4. **Lot M4 — Tests & Recette sur téléphone vierge sans réseau :**
   - Exécuter la batterie complète sur appareil physique en mode avion.
