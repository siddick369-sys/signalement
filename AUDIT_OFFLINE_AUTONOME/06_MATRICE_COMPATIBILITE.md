# 06 — MATRICE DE COMPATIBILITÉ GLOBALE

| Fonctionnalité | Implémentation actuelle | Fonctionnement local possible | Modifications nécessaires | Perte pédagogique éventuelle | Risque |
|---|---|---|---|---|---|
| **B1 — Création** | `b1_create_form.dart` -> HTTP puis B8 | **Oui** | Sauvegarde SQLite directe + copie photo durable | Aucune sur B1 ; perte de l'envoi serveur | MODÉRÉ |
| **B2 — SQLite** | `B2SqliteDb` v2 (`sqflite`) | **Oui** | Migration v3 (`local_users`, `local_reactions`, seed) | Aucune (renforce même GLO SQLite) | FAIBLE |
| **B3 — Pagination** | `SignalementsProvider` -> HTTP `GET` | **Oui** | Lire `B2SqliteDb.getAll(page, 10)` en priorité | Perte de la pagination côté serveur Flask | FAIBLE |
| **B4 — Auth** | Flask `/auth/*` + `SecureSessionStorage` | **Oui** | `LocalAuthService` + hachage salé dans SQLite | **Perte d'une vraie identité certifiée par serveur** | ÉLEVÉ |
| **B5 — HTTP/REST** | `SecureHttp` + `ApiConfig` | **Partiel (simulé localement)** | Adaptateur local conservant les contrats JSON | **Perte totale du réseau HTTP réel client-serveur** | CRITIQUE |
| **B6 — Médias** | `/api/upload` + `AppPhotoGallery` | **Oui** | Stockage fichier dans `ApplicationDocumentsDirectory` | Perte de l'upload multipart serveur | MODÉRÉ |
| **B7 — Carte/GPS** | `geolocator` + `flutter_map` (OSM) | **Partiel** | GPS & marqueurs OK ; tuiles OSM nécessitent Internet | Fond de carte gris hors ligne (hors tuiles en cache OS) | MODÉRÉ |
| **B8 — Hors-ligne** | `B8OfflineQueue` -> Flask `/api/signalements` | **Partiel** | Conserver file locale mais sans synchro serveur réelle | **Perte de la synchronisation distante réelle** | ÉLEVÉ |
| **A2 — Réactions** | Flask `signalement_reactions` | **Oui** | Table `local_reactions` + transaction SQLite | Unicité limitée aux comptes locaux du téléphone | FAIBLE |
| **A4 — Urgence** | Colonne `urgence` + `A4UrgenceBadge` | **Oui** | Validation locale + persistance SQLite | Aucune | FAIBLE |
| **A5 — Routage** | `SERVICE_MAP` côté Flask | **Oui** | Porter `SERVICE_MAP` dans `RoutingService` Dart | Aucune | FAIBLE |
| **RSI 2 (12 modules)** | 12 blueprints Flask + 12 clients Dart | **Partiel** | Pipeline modulaire local 01..12 en Dart | **Perte de la séparation physique client/serveur** | ÉLEVÉ |
| **Sécurité & Sessions** | JWT `HS256` serveur + Keystore | **Oui (local)** | Vérification locale + `revoked_tokens` local | Confiance locale uniquement (pas d'autorité tierce) | MODÉRÉ |
