# 03 — AUDIT DES FONCTIONNALITÉS AVANCÉES (A2, A4, A5)

## A2 — Réactions (`A2ReactionBar`)
- **Actuellement :** `SignalementsProvider.reactToSignalement()` appelle `POST /api/signalements/<id>/reactions` ; le backend maintient la table `signalement_reactions` (`PRIMARY KEY (signalement_id, user_id)`).
- **Adaptation locale :** Ajouter une table `local_reactions(signalement_id, user_id, reaction, PRIMARY KEY(signalement_id, user_id))` dans `B2SqliteDb` et mettre à jour les compteurs `reactions_jaime`, `reactions_naime_pas`, `reactions_insister` dans une **transaction SQLite** atomique (ajout, bascule ou annulation de réaction).

## A4 — Niveaux d'urgence (`A4UrgenceBadge`)
- **Actuellement :** Déclarée dans `B1CreateForm` (`faible`, `moyen`, `critique`), validée côté Flask, stockée en colonne `urgence` et affichée via `A4UrgenceBadge`.
- **Adaptation locale :** Déjà stockée dans `B2SqliteDb.signalements.urgence`. Ajouter une méthode locale de mise à jour du statut/urgence si nécessaire et valider les 3 valeurs côté `LocalSignalementService`.

## A5 — Routage vers les services compétents (`A5ServiceBadge`)
- **Actuellement :** Le mapping `SERVICE_MAP` est calculé côté Flask lors du `POST /api/signalements` (`voirie` -> `Mairie`, `dechets` -> `Collecte des déchets`, `securite` -> `Police`, `incendie` -> `Sapeurs-pompiers`, `telecom` -> `Opérateurs téléphoniques`, etc.), puis lu via `Signalement.serviceCompetent`.
- **Adaptation locale :** Porter `SERVICE_MAP` dans un `RoutingService` Dart pur afin que tout signalement créé localement calcule et persiste immédiatement son `service_competent` dans SQLite.
