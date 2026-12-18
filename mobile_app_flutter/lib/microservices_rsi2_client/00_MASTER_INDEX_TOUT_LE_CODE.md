# Index Maître Complet du Code — Chaque Fichier, Chaque Membre

Ce fichier garantit qu'**aucun fichier du projet et qu'aucun membre** ne reste orphelin devant le jury. Si le professeur pose une question sur n'importe quel fichier du dépôt, voici exactement **où aller** et **qui répond**.

---

## 1. Backend Python (`backend_api/`)

| Fichier | Rôle exact | Responsable principal | Suppléant |
|---|---|---|---|
| `backend_api/config.py` | Chemin SQLite absolu (`DB_PATH`), `SECRET_KEY`, `JWT_TTL_SECONDS=3600`, `MAX_UPLOAD_BYTES`, `get_db_connection()` (`PRAGMA foreign_keys = ON`) | **Ayouba** | **Faiza** |
| `backend_api/main_server.py` (`init_db`, `/auth/login`, `/auth/register`, `/auth/verify`) | Initialisation SQLite (4 tables + seed Ngaoundéré), auth SHA-256, création compte | **Ayouba** | **Siddick** |
| `backend_api/main_server.py` (`generate_token`, `ssl_context`) | Émission JWT `HS256`, option TLS (`SSL_CERT_FILE`, `SSL_KEY_FILE`) | **Faiza** | **Julien** |
| `backend_api/main_server.py` (`require_auth`, `/api/upload`, `/uploads/`, `_rewrite_local_upload`) | Garde middleware JWT, validation MIME/taille uploads, URL dynamique | **Sakinatou** | **Kratos** |
| `backend_api/main_server.py` (`logout`) | Inscription du `jti` dans `revoked_tokens` | **Ita** | **Tres_Simple** |
| `backend_api/main_server.py` (`list_signalements`, `create_signalement`, `get_signalement`) | Pagination `?page=&per_page=`, validation POST + idempotence | **Edena** (pagination) & **Ayouba** (validation) | **Moubeke** |
| `backend_api/main_server.py` (`SERVICE_MAP`, `react`, `delete_signalement`) | Routage A5, réactions A2 unicitaires, suppression créateur `403` | **Tres_Simple** | **Sakinatou** |
| `backend_api/microservices_rsi2/01_Maryam/` .. `12_Tres_Simple/` | Les 12 blueprints Flask individuels RSI 2 | Chaque membre selon son numéro `01` à `12` | **Tres_Simple** |

---

## 2. Frontend Flutter (`mobile_app_flutter/lib/` & `test/`)

| Fichier | Rôle exact | Responsable principal | Suppléant |
|---|---|---|---|
| `lib/main.dart` | `MultiProvider`, routes (`/create`, `/login`, `/register`, `/offline-queue`), `MainScaffold` (2 onglets : `Liste`, `Carte`), FAB visiteur/connecté, `startAutoSync` | **Maryam** (visiteur/carte) & **Tres_Simple** (intégration) | **Siddick** |
| `lib/config/api_config.dart` | Résolution dynamique URL serveur Web (`localhost:5000`) vs Android (`192.168.1.235:5000`) | **Ayouba** | **Kratos** |
| `lib/models/signalement.dart` | Modèle `Signalement`, conversion JSON (`fromJson`/`toJson`), `allPhotos`, `urgenceColor` | **Tres_Simple** | **Edena** |
| `lib/providers/signalements_provider.dart` | État réactif liste, pagination `pageSize=10`, `loadMore()`, déduplication, cache SQLite, `reactToSignalement`, `deleteSignalement` | **Edena** (pagination) & **Nguetche** (cache) | **Tres_Simple** |
| `lib/core_20_sur_20/b1_create_form.dart` | Formulaire B1, photos multipart/Base64, GPS réel, bascule hors-ligne B8 sur erreur réseau | **Moubeke** | **Maryam** |
| `lib/core_20_sur_20/b2_sqlite_db.dart` | Base SQLite locale v2 (`sqflite`), index `idx_type`/`idx_synced`, migration `onUpgrade`, `useMemoryFallback` | **Nguetche** | **Ita** |
| `lib/core_20_sur_20/b3_b6_paginated_list.dart` | Cartes signalements, `ScrollController` B3, badges A4/A5, réactions A2, suppression créateur, `Wrap` responsive | **Siddick** (UI/Wrap) & **Edena** (scroll B3) | **Tres_Simple** |
| `lib/core_20_sur_20/b5_https_client.dart` | Client utilitaire B5 isolé (gestion erreurs HTTP `401/403/404/500/SocketException`, non appelé dans le flux principal) | **Tres_Simple** (explication) | **Faiza** |
| `lib/core_20_sur_20/b7_osm_map.dart` | Carte OpenStreetMap Ngaoundéré, marqueurs temps réel, « Ma position », refus GPS, attribution OSM | **Maryam** | **Moubeke** |
| `lib/core_20_sur_20/b8_offline_queue.dart` | File d'attente hors-ligne, verrou `_isSyncing`, `isBackendReachable()`, upload photos + idempotence, timer 30s | **Ita** | **Nguetche** |
| `lib/core_20_sur_20/b8_offline_queue_page.dart` | Écran UI `/offline-queue` listant les envois en attente, erreurs et bouton `Synchroniser maintenant` | **Ita** | **Siddick** |
| `lib/core_20_sur_20/advanced_a2_a4_a5.dart` | Widgets `A2ReactionBar`, `A4UrgenceBadge`, `A5ServiceBadge` | **Tres_Simple** | **Moubeke** |
| `lib/widgets/app_drawer.dart` | Menu burger Android (Signalements récents, Carte interactive, Créer, File hors-ligne, Connexion/Inscription/Déconnexion) | **Siddick** | **Maryam** |
| `lib/widgets/app_photo_gallery.dart` | Affichage asynchrone B6 mono/multi-photos + plein écran | **Sakinatou** | **Moubeke** |
| `lib/widgets/app_svg_icons.dart` | Icônes vectorielles SVG pures (zéro emoji) | **Tres_Simple** | **Siddick** |
| `lib/services/photo_picker/*` | Sélecteur multi-photos conditionnel Android/iOS (`image_picker`) vs Web (HTML5) | **Moubeke** | **Sakinatou** |
| `lib/microservices_rsi2_client/<Membre>/` | Modules RSI 2 individuels + `GUIDE_CODE_ET_ORAL_<MEMBRE>.md` | Chaque membre `01` à `12` | **Tres_Simple** |
| `lib/demo_panel/demo_rsi2_panel.dart` | Ancien panneau de démo interactif (conservé sur disque, retiré des menus pour présentation directe du code) | **Tres_Simple** | **Maryam** |
| `test/widget_test.dart` | Suite de 5 tests unitaires/widgets non-régression | **Tres_Simple** | **Edena** |
| `android/app/src/main/AndroidManifest.xml` & `ios/Runner/Info.plist` | Permissions Caméra, Galerie, GPS, Internet | **Moubeke** (permissions médias/GPS) & **Faiza** (`usesCleartextTraffic`) | **Ayouba** |
