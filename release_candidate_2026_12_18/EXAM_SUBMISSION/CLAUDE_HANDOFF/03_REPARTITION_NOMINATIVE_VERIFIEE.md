# 03 — RÉPARTITION NOMINATIVE VÉRIFIÉE DES CONTRIBUTIONS

## 1. Réconciliation officielle de l'effectif du groupe

Le groupe initialement listé comportait **13 noms** incluant **Fayza Nabila Mohamed** (qui ne fait plus partie du groupe actif) et **Ita Prosper Igor** (identifiant `Ita`).  
Après retrait de **Fayza Nabila Mohamed** et intégration de **Tibokbe Ndomga Wilfreid** en binôme avec **Moubeke**, le groupe final actif compte **12 membres actifs**.

| # | Nom complet | Identifiant dépôt | Statut |
|---|---|---|---|
| 1 | **ABOUBAKAR IBRAHIM SIDDICK** | `Siddick` | Actif — **Contributeur principal (Niveau 1)** |
| 2 | **KAPSEU KENGNE FELICITE EDENA** | `Edena` | Actif — **Deuxième contributrice (Niveau 2)** |
| 3 | **NGUECHE NJOUJIP TOKO STEVY ARNAUD** | `Nguetche` | Actif |
| 4 | **AYOUBA BOUBAKARY** | `Ayouba` | Actif |
| 5 | **TALA MARYAM OUSMANOU** | `Maryam` | Actif (périmètre fusionné avec l'ancien axe jetons/accès) |
| 6 | **ANGO MENGAME JULIEN AIMÉ** | `Julien` | Actif |
| 7 | **AKOUAKENG FOZAP CRATOS** | `Kratos` | Actif |
| 8 | **MOUBEKE** *(Nom complet à compléter avant dépôt)* | `Moubeke` | Actif — Binôme 50 % avec Tibokbe |
| 9 | **TIBOKBE NDOMGA WILFREID** | `Binôme B1/Médias` | Actif — Binôme 50 % avec Moubeke |
| 10 | **SAKINATOU YAYA** | `Sakinatou` | Actif |
| 11 | **ITA PROSPER IGOR** | `Ita` | Actif |
| 12 | **MAHAMAT ADOUM HASSAN ANNOUR** | `Tres_Simple` | Actif |
| — | ~~FAYZA NABILA MOHAMED~~ | ~~`Faiza`~~ | **Retirée du groupe final** (périmètre repris et fusionné) |

---

## 2. Matrice détaillée des contributions (avec preuves techniques)

| Membre | Responsabilité principale | Fonctionnalités associées | Preuves dans le code / rapports |
|---|---|---|---|
| **ABOUBAKAR IBRAHIM SIDDICK** | **Architecture d'intégration, interfaces d'authentification & navigation** | Écrans Connexion & Inscription (`B4`), Menu latéral Android (*Drawer*), configuration réseau & intégration transversale, préparation Release Candidate | `login_screen.dart`, `register_screen.dart`, `app_drawer.dart`, `02_Siddick/login_form_receiver.py`, corrections UI/responsive (`b3_b6_paginated_list.dart`) |
| **KAPSEU KENGNE FELICITE EDENA** | **Validation des données & Pagination `B3`** | Validation locale des champs (login/inscription), pagination incrémentale (`pageSize=10`), déduplication et tests | `03_Edena/client_validator.py`, `client_validator.dart`, `SignalementsProvider` (`loadMore`), `widget_test.dart` |
| **NGUECHE NJOUJIP TOKO STEVY ARNAUD** | **Persistance sécurisée JWT (`RSI 3`) & SQLite mobile (`B2`)** | Sauvegarde Android Keystore (`flutter_secure_storage`), restauration `/auth/me`, schéma SQLite v2 avec index | `secure_session_storage.dart`, `auth_session_provider.dart`, `b2_sqlite_db.dart`, `07_Nguetche/token_session.py` |
| **AYOUBA BOUBAKARY** | **Vérification d'authentification backend & Configuration serveur** | Routes `/auth/login`, `/auth/register`, configuration centralisée (`DB_PATH`, `APP_NETWORK_MODE`), client HTTP auth | `04_Ayouba/auth_verifier.py`, `auth_http_client.dart`, `backend_api/config.py`, `lib/config/api_config.dart` |
| **TALA MARYAM OUSMANOU** | **Contrôle d'accès visiteur, Carte `B7` & Périmètre émission/contrôle jetons** *(fusionné)* | Mode visiteur bloquant l'écriture, carte OpenStreetMap Ngaoundéré + GPS, reprise du périmètre d'émission/inspection JWT `HS256` | `01_Maryam/access_control.py`, `visitor_guard.dart`, `b7_osm_map.dart`, `main_server.py` (`generate_token`), `token_inspector.dart` |
| **ANGO MENGAME JULIEN AIMÉ** | **Gestion de la durée de vie et expiration JWT** | Calcul `expires_in` (`3600 s`), suivi du compte à rebours et cohérence d'expiration | `06_Julien/token_ttl.py`, `token_countdown.dart` |
| **AKOUAKENG FOZAP CRATOS** | **Intercepteur de requêtes protégées** | Injection automatique de l'en-tête `Authorization: Bearer <token>` sur les appels REST et uploads | `08_Kratos/auth_header_builder.py`, `auth_interceptor.dart` (`AuthorizedHttpClient`) |
| **MOUBEKE (50 %)** & **TIBOKBE NDOMGA WILFREID (50 %)** | **Binôme Création de signalement (`B1`) & Gestion des médias** | Formulaire de création B1 (type, titre, description, urgence, GPS), sélecteur multi-photos Android/Web, intégration du parcours de création | `09_Moubeke/protected_action.py`, `b1_create_form.dart`, `lib/services/photo_picker/*` |
| **SAKINATOU YAYA** | **Middleware d'autorisation serveur & Affichage images (`B6`)** | Décorateur `@require_auth`, validation MIME/taille des uploads (`/api/upload`), galerie asynchrone plein écran | `10_Sakinatou/auth_middleware.py`, `response_handler.dart`, `main_server.py` (`upload_files`), `app_photo_gallery.dart` |
| **ITA PROSPER IGOR** | **Déconnexion, Révocation JWT & Synchronisation hors-ligne (`B8`)** | Révocation `jti` (`revoked_tokens`), purge stockage sécurisé, file d'attente hors-ligne et écran `/offline-queue` | `11_Ita/logout_service.py`, `logout_button.dart`, `b8_offline_queue.dart`, `b8_offline_queue_page.dart` |
| **MAHAMAT ADOUM HASSAN ANNOUR** | **Fonctionnalités avancées (`A2/A4/A5`), Modèle de données & Non-régression** | Réactions unicitaires (`A2`), badges d'urgence (`A4`), routage `SERVICE_MAP` (`A5`), modèle `Signalement`, tests | `12_Tres_Simple/post_logout_blocker.py`, `advanced_a2_a4_a5.dart`, `signalement.dart`, `widget_test.dart` |
