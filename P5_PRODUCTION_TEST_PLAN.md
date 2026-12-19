# P5 — Plan de Campagne de Test Post-Déploiement en Production

**Règle :** N'exécuter qu'**après** migrations `003`/`004`/`005` sur `chbvbarvwxnlmwymavft` et déploiement Render. Utiliser exclusivement des comptes et dossiers préfixés `qa_p5_` pour un nettoyage ciblé sans toucher aux données légitimes.

---

| # | Scénario | Préconditions | Action | Résultat attendu | Preuve à collecter | Nettoyage sûr |
|---|---|---|---|---|---|---|
| 1 | **Health check Render** | Service Render déployé | `GET /health` | HTTP `200`, `mode: production` | Status HTTP + JSON | Aucun |
| 2 | **Connexion PG prod** | `DATABASE_URL` configurée | `GET /ready` | HTTP `200`, `{"status":"ready"}` | JSON `/ready` | Aucun |
| 3 | **Inscription & Auth** | Backend live | `POST /auth/register` (`qa_p5_cit`), `GET /auth/me`, `POST /auth/logout` | `201`, `role: citizen`, `200`, puis `401` après logout | Logs HTTP | Supprimer `qa_p5_*` en fin de campagne |
| 4 | **Création signalement** | JWT `qa_p5_cit` | `POST /api/signalements` (`titre: "[QA_P5] Test"`) | `201`, `statut: RECEIVED` + historique | Réponse JSON | `DELETE /api/signalements/<id>` |
| 5 | **Upload & consultation photo** | JWT `qa_p5_cit`, image PNG < 1 Mo | `POST /api/upload` puis `GET /api/media/<uuid>.png` + `?signed=1` | `200` + octets PNG + URL signée | Code HTTP + `Content-Type` | Supprimé avec `DELETE` du dossier |
| 6 | **Pagination & filtres** | Dossiers en base | `GET /api/signalements?page=1&per_page=10&sort=urgence&mine=1` | `200`, tri & filtre exacts | JSON | Aucun |
| 7 | **Réactions A2** | JWT `qa_p5_cit`, dossier test | `POST /reactions` (`jaime` -> `insister` -> `insister`) | `+1`, bascule, puis retrait | Compteurs JSON | Supprimé avec dossier |
| 8 | **Signalement urgent A4** | Dossier `urgence: critique` | Vérifier badge Flutter & `stats.urgent_open` | Badge `CRITIQUE` + compteur | Capture écran / JSON | Supprimé avec dossier |
| 9 | **Routage service A5** | `type: incendie` | `POST /api/signalements` | `service_competent: Sapeurs-pompiers` | JSON | Supprimé avec dossier |
| 10 | **Cycle de vie & historique** | Compte `qa_p5_adm` (`role='admin'` temporaire) | `RECEIVED -> UNDER_REVIEW -> IN_PROGRESS -> RESOLVED` + test `409` | `200` sur valides, `409` sur saut, 4 entrées `/history` | JSON `/history` | Supprimé avec dossier |
| 11 | **Modération** | Flutter connecté `qa_p5_adm` | Dashboard -> filtre -> `Charger plus` -> rejet avec motif | Stats réelles + motif visible citoyen | Capture écran | Supprimé avec dossier |
| 12 | **Gestion utilisateurs** | Flutter `qa_p5_adm` | `AdminUsersScreen` -> promouvoir `qa_p5_cit` en `moderator` -> remettre `citizen` | `200`, auto-modif bloquée `409` | JSON + UI | Rétrograder / supprimer `qa_p5_*` |
| 13 | **Export CSV** | JWT `qa_p5_adm` | `GET /api/admin/signalements/export` (et `403` avec citoyen) | `200` UTF-8 BOM + `X-Export-Truncated` | En-têtes + extrait | Aucun |
| 14 | **Journal d'audit** | JWT `qa_p5_adm` | `GET /api/admin/audit-logs` | Présence `STATUS_CHANGE`, `ROLE_CHANGE`, `CSV_EXPORT` | JSON | Conserver ou purger `qa_p5_*` si autorisé |
| 15 | **Notifications P3.2** | JWT `qa_p5_cit` | `GET /api/notifications` & `NotificationsScreen` | Liste des transitions de son dossier uniquement | JSON + UI | Aucun |
| 16 | **Mode offline B8** | Mode avion sur Redmi 13C | Créer un signalement hors ligne + redémarrer l'app | Badge `En attente d'envoi` (jamais `Reçu`), persisté SQLite | Capture écran | Sync puis `DELETE` |
| 17 | **Synchro reconnexion** | Couper mode avion | Appuyer sur `Synchroniser` | Passe à `Reçu` (`RECEIVED`), aucun doublon | Capture écran + DB | `DELETE` dossier test |
| 18 | **Android physique** | APK final installé sur Redmi 13C | Parcourir Liste/Carte/Détail/Profil/Modération en clair & sombre | Aucun crash, aucun overflow, photos affichées | Captures + checklist | Désinstaller comptes `qa_p5_*` |
