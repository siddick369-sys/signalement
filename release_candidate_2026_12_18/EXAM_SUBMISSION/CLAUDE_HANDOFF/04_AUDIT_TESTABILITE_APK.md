# 04 — AUDIT DE TESTABILITÉ DE L'APK SEUL

**Question critique :** *Le professeur peut-il tester l'application avec uniquement le fichier APK sur son propre téléphone ?*  
**Réponse honnête basée sur le code réel :** **NON, pas pour les fonctionnalités nécessitant le serveur.** L'application est une architecture client-serveur : sans connexion au backend Flask, seules l'ouverture, la navigation visiteur et la consultation d'un cache local déjà rempli fonctionnent.

---

## 1. Matrice de fonctionnement vérifiée dans le code

| Fonctionnalité | APK seul (sans PC serveur) | Backend Flask nécessaire | Internet nécessaire | Preuve dans le code |
|---|---|---|---|---|
| **Ouverture de l'application** | **Oui** | Non | Non | `main.dart` (`SignalementApp` + `MainScaffold`) |
| **Mode visiteur** | **Oui** | Non | Non | `visitor_guard.dart` (`isAuthenticated == false`) |
| **Liste des signalements** | **Partiel** (vide au 1er lancement ; cache ensuite) | **Oui** (données initiales) | Non (LAN/Hotspot suffit) | `signalements_provider.dart` L.50-90 (`GET /api/signalements` -> fallback `B2SqliteDb.getAll()`, aucune donnée fictive en dur) |
| **Carte (`B7`)** | **Partiel** (UI + GPS sans marqueurs serveur) | **Oui** (marqueurs) | **Oui** (tuiles OpenStreetMap) | `b7_osm_map.dart` (`flutter_map` + `SignalementsProvider.items`) |
| **Création (`B1`)** | **Non** au 1er lancement (requiert d'être connecté) | **Oui** (pour se connecter puis publier) | Non (LAN/Hotspot suffit) | `main.dart` (`VisitorGuard` bloque `/create` si non connecté) ; `b1_create_form.dart` |
| **Stockage SQLite (`B2`)** | **Oui** (sur disque Android) | Non | Non | `b2_sqlite_db.dart` (`sqflite` local) |
| **Authentification (`B4`)** | **Non** | **Oui** (`/auth/login`, `/auth/register`, `/auth/me`) | Non (LAN/Hotspot suffit) | `auth_http_client.dart`, `auth_session_provider.dart` |
| **Réactions (`A2`)** | **Non** | **Oui** (`POST /api/signalements/<id>/reactions`) | Non (LAN/Hotspot suffit) | `signalements_provider.dart` + `main_server.py` |
| **Urgence (`A4`)** | **Partiel** (affichage si données déjà en cache) | **Oui** (création & récupération) | Non | `Signalement.fromJson`, `A4UrgenceBadge` |
| **Routage (`A5`)** | **Non** à la création (calculé côté serveur) | **Oui** (`SERVICE_MAP` dans `main_server.py`) | Non | `main_server.py` L.509 (`SERVICE_MAP[type_sig]`) |
| **Upload photo (`B6`)** | **Non** | **Oui** (`POST /api/upload` & `/uploads/*`) | Non (LAN/Hotspot suffit) | `b1_create_form.dart` + `app_photo_gallery.dart` |
| **Synchronisation (`B8`)** | **Mise en file oui** (si déjà connecté) ; **synchro non** | **Oui** (`isBackendReachable()` + POST) | Non (LAN/Hotspot suffit) | `b8_offline_queue.dart` |

---

## 2. Évaluation des options pour l'examen

- **Option A (APK autonome sans serveur) :** Impossible pour un test complet car l'authentification JWT, la base centrale partagée, l'upload d'images et les réactions sont gérés par Flask (`signalements.db`).
- **Option B (Backend local sur PC du groupe + Wi-Fi/Hotspot partagé — RETENUE) :** **La plus fiable avant 16 h.** Le PC lance Flask en `APP_NETWORK_MODE=local_http`, le téléphone du professeur se connecte au même Hotspot, et l'IPv4 du PC est saisie dans **Menu (☰) -> IP du serveur (Hotspot)**.
- **Option C (Déploiement temporaire sur Internet) :** Hors périmètre et risqué dans le délai imparti (nécessite VPS, nom de domaine/TLS public et recompilation/configuration).
- **Option D (Données locales simulées) :** Déconseillée et explicitement évitée dans le code (`SignalementsProvider` n'injecte plus de fausses données Unsplash) pour ne pas tromper l'évaluateur.
