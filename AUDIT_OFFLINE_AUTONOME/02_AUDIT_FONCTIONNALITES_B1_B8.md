# 02 — AUDIT COMPLET DES FONCTIONNALITÉS B1 À B8 (TRANSFORMATION OFFLINE-FIRST)

## B1 — Création des signalements
- **État actuel (`b1_create_form.dart`) :** Le formulaire valide titre/description/type/urgence, capture le GPS (`geolocator`) et les photos (`UniversalPhotoPicker`). À la soumission, il tente `POST /api/upload` puis `POST /api/signalements` via `AuthorizedHttpClient`, et bascule vers `B8OfflineQueue.enqueue()` uniquement sur erreur réseau.
- **Dépendance backend :** L'écran `/create` est bloqué par `VisitorGuard` si non connecté (donc impossible sans login préalable) et privilégie le réseau.
- **Plan local :** Enregistrer directement en transaction dans SQLite local (`LocalSignalementRepository`), copier les photos dans `getApplicationDocumentsDirectory()` (stockage interne durable), et insérer immédiatement dans `SignalementsProvider`.

## B2 — Persistance SQLite
- **État actuel (`b2_sqlite_db.dart`) :** Table `signalements` v2 (`id TEXT PRIMARY KEY`, `type`, `titre`, `description`, `photo_url`, `photos`, `latitude`, `longitude`, `statut`, `date_creation`, `user_id`, `urgence`, `service_competent`, compteurs `reactions_*`, `is_synced`, `last_error`), index `idx_type` et `idx_synced`, migration `onUpgrade` v1->v2.
- **Manques pour un mode 100 % autonome :** Pas de table `local_users`, ni `local_reactions` (pour l'unicité A2 par utilisateur), ni de clé étrangère ou de seed initial d'exemples réalistes à la première ouverture.
- **Plan local :** Étendre `B2SqliteDb` en v3 (ajout non destructif de `local_users` et `local_reactions` + seed initial idempotent si base vide).

## B3 — Liste et pagination
- **État actuel (`signalements_provider.dart`) :** `fetchSignalements()` appelle `GET /api/signalements?page=1&per_page=10` et ne lit `B2SqliteDb.getAll()` qu'en `catch` (sans `loadMore()` local paginé).
- **Plan local :** Faire lire `B2SqliteDb.getAll(page: _currentPage, perPage: 10)` avec `ORDER BY date_creation DESC LIMIT 10 OFFSET ...`, tri/filtre par catégorie et pull-to-refresh locaux.

## B4 — Authentification
- **État actuel :** `AuthHttpClient.login()` / `register()` appellent Flask `/auth/login` et `/auth/register`. `AuthSessionProvider` sauvegarde le JWT dans `flutter_secure_storage` et le valide au démarrage via `GET /auth/me`.
- **Plan local sécurisé :** Créer un `LocalAuthService` adossé à la table `local_users` (`id`, `username` UNIQUE, `password_hash` PBKDF2/SHA-256 salé avec sel aléatoire par utilisateur, `created_at`), générer un jeton de session local signé ou UUID conservé dans `flutter_secure_storage`, préserver `VisitorGuard` (visiteur vs connecté) et l'isolation des suppressions (`creator_id == currentUserId`). *Aucune conservation des mots de passe en clair ni dans `SharedPreferences`.*

## B5 — Communication HTTP / REST / JSON (Point pédagogique sensible)
- **État actuel :** Tous les appels passent par `SecureHttp.client` (`ApiConfig.baseUrl`) et les modèles `Signalement.fromJson()` / `toJson()`.
- **Conséquence pédagogique :** Si le backend Flask est supprimé, **il n'y a plus de communication réseau client-serveur réelle entre deux machines**. Une interface locale (`LocalApiAdapter`) peut conserver les mêmes contrats JSON/DTO et modèles Dart, mais **ne constitue pas une vraie communication HTTP distante** — cela doit être déclaré explicitement.

## B6 — Chargement asynchrone des images
- **État actuel (`app_photo_gallery.dart`) :** Supporte déjà les chemins locaux (`FileImage`) et les URLs réseau (`SecureHttp.client.get`), mais en mode connecté `B1` envoie les photos vers `/api/upload` (`http://.../uploads/...`).
- **Plan local durable :** Copier chaque photo choisie/prise dans `<app_documents>/signalement_photos/<uuid>.jpg` afin qu'elle survive au nettoyage du cache temporaire (`image_picker`) et au redémarrage de l'application, avec placeholder propre si un fichier manque.

## B7 — Carte / GPS / OpenStreetMap
- **État actuel (`b7_osm_map.dart`) :** Le GPS (`geolocator`) et les permissions fonctionnent 100 % hors ligne sur le téléphone. Les marqueurs proviennent de `SignalementsProvider.items`. En revanche, les tuiles cartographiques (`tile.openstreetmap.org`) **nécessitent Internet**.
- **Comportement sans réseau :** Le GPS, le centrage et les marqueurs restent fonctionnels, mais le fond de carte reste gris/vide sans Internet (embarquer des tuiles OSM hors ligne poserait des contraintes de volume APK et de politique d'usage OSM).

## B8 — File d'attente et synchronisation (Point pédagogique sensible)
- **État actuel (`b8_offline_queue.dart`) :** Enfile `is_synced = 0` dans `B2SqliteDb`, puis tente `POST /api/signalements` toutes les 30s quand `isBackendReachable()` répond.
- **Ce qui reste pertinent sans serveur :** Sans backend Flask, il n'y a **pas de synchronisation distante**. L'enregistrement SQLite reste local (`is_synced = 1` en mode autonome ou file locale de traitement différé). Il ne faut jamais appeler un simple `INSERT` SQLite « synchronisation serveur ».
