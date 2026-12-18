# DOCUMENT TECHNIQUE OFFICIEL — APPLICATION « SIGNALEMENT URBAIN »

---

## Page de garde

- **Établissement :** *[À COMPLÉTER PAR LE GROUPE — Ville cible de démonstration : Ngaoundéré, Cameroun]*
- **Nom du projet :** **Signalement Urbain**
- **Type de projet :** Application mobile multiplateforme (Android / Web) et API REST avec microservices pédagogiques (Travaux Pratiques — GLO / RSI / RT)
- **Groupe :** **RSI 2** (Sujet de spécialité : B4 — Authentification et Jetons JWT, socle complet B1–B8 & A2/A4/A5)
- **Liste des membres identifiés dans le dépôt (12 membres — noms de famille à compléter avant dépôt) :**
  1. Maryam *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  2. Siddick *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  3. Edena *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  4. Ayouba *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  5. Faiza *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  6. Julien *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  7. Nguetche *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  8. Kratos *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  9. Moubeke *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  10. Sakinatou *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  11. Ita *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
  12. Tres_Simple *(Nom complet : À CONFIRMER PAR LE MEMBRE)*
- **Date de l'évaluation :** 18 décembre 2026
- **Version du document :** v1.0 (Release Candidate finale)

---

## Chapitre 1 — Présentation générale

### 1.1 Problématique
Dans les zones urbaines (comme la ville cible de **Ngaoundéré**), les incidents affectant le cadre de vie (voirie dégradée, éclairage public défaillant, accumulation de déchets, coupures d'eau/électricité, insécurité) sont difficilement signalés de manière structurée, géolocalisée et traçable vers les services compétents, surtout lorsque la connectivité réseau est instable.

### 1.2 Objectifs
- Permettre aux citoyens de consulter librement les signalements urbains (liste et carte) sans création de compte préalable (**mode visiteur**).
- Sécuriser la création, la réaction et la suppression de signalements par une **authentification JWT HS256** persistante.
- Garantir la **continuité hors ligne** grâce à une base SQLite locale et une file d'attente de synchronisation automatique.
- Orienter automatiquement chaque incident selon sa catégorie vers le service compétent (**Mairie, Police, Sapeurs-pompiers, Collecte des déchets, Opérateurs**).

### 1.3 Public cible
- **Citoyens / Visiteurs :** consultation ouverte (liste, carte, détails) et publication authentifiée de signalements géolocalisés avec photos.
- **Évaluateurs / Services techniques :** visualisation des priorités (niveaux d'urgence), du routage par service et de la traçabilité des signalements.

### 1.4 Solution proposée et fonctionnement général
L'écosystème repose sur :
1. Une **application mobile Flutter** (Android / Web) organisée autour de deux onglets principaux (**Liste** et **Carte**), d'un menu latéral Android (*Drawer*), d'un formulaire de création avec caméra/galerie/GPS et d'un écran dédié à la file d'attente hors ligne.
2. Un **backend Python Flask** exposant une API REST JSON, une base **SQLite** serveur (`signalements.db`), la gestion des fichiers `/uploads/` et les **12 microservices pédagogiques RSI 2**.

---

## Chapitre 2 — Architecture technique

### 2.1 Architecture globale
```text
[ Application Mobile Flutter (Android / Web) ]
   ├── UI : Liste (B3/B6), Carte OSM (B7), Formulaire (B1), File Hors-Ligne (B8), Drawer
   ├── État : AuthSessionProvider (RSI 3 Keystore), SignalementsProvider
   ├── Stockage local : B2SqliteDb (sqflite v2 + index) + FlutterSecureStorage (JWT)
   └── Réseau : ApiConfig (APP_NETWORK_MODE = local_http | secure_https) + SecureHttp
            │
            ▼   HTTP (LAN/Hotspot) ou HTTPS/TLS strict (JSON + Multipart)
[ Backend Python Flask (backend_api/main_server.py) ]
   ├── Contrôleurs REST : /auth/*, /api/signalements/*, /api/upload, /uploads/*
   ├── Sécurité : @require_auth (JWT HS256 + table revoked_tokens) + CORS
   ├── 12 Microservices RSI 2 : blueprints 01_Maryam .. 12_Tres_Simple
   └── Persistance : SQLite (signalements.db, PRAGMA foreign_keys = ON) + /uploads/
```

### 2.2 Backend Flask, API REST JSON et SQLite
- Le serveur (`backend_api/main_server.py`) centralise sa configuration dans `backend_api/config.py` (`DB_PATH` absolu, `SECRET_KEY`, `JWT_TTL_SECONDS = 3600`, `APP_NETWORK_MODE`, `SSL_CERT_FILE`, `SSL_KEY_FILE`, `MAX_UPLOAD_BYTES = 10 Mo`).
- La base serveur SQLite (`signalements.db`) stocke les utilisateurs, les signalements (incluant `urgence` et `service_competent`), les réactions unicitaires (`signalement_reactions`) et les jetons révoqués (`revoked_tokens`).

### 2.3 Application mobile Flutter et 12 microservices RSI 2
- Le frontend (`mobile_app_flutter/lib/`) utilise `MultiProvider` (`AuthSessionProvider`, `SignalementsProvider`).
- Les 12 étapes du cycle d'authentification B4 sont découpées en 12 modules backend (`backend_api/microservices_rsi2/01_Maryam/` à `12_Tres_Simple/`) et 12 modules clients (`lib/microservices_rsi2_client/Maryam/` à `Tres_Simple/`).

### 2.4 Fonctionnement hors ligne et synchronisation
- En cas d'indisponibilité réseau (`SocketException` / timeout), `B1CreateForm` enregistre le signalement (avec ses chemins photos locaux) dans `B2SqliteDb` (`is_synced = 0`) via `B8OfflineQueue.enqueue()`.
- Au retour du réseau (détecté par `B8OfflineQueue.isBackendReachable()` ou déclenché manuellement depuis `/offline-queue`), la file téléverse d'abord les photos, puis crée le signalement avec clé d'idempotence et marque `is_synced = 1`.

---

## Chapitre 3 — Fonctionnalités réalisées

| Code | Fonctionnalité | État d'implémentation | Remarque de vérification |
|---|---|---|---|
| **B1** | Création d'un signalement (type, titre, description, photo, GPS) | Implémenté | Code & tests unitaires OK ; parcours interactif caméra/GPS sur appareil non certifié sur ce dernier APK |
| **B2** | Persistance SQLite locale (`B2SqliteDb`, v2, `idx_type`, `idx_synced`, CRUD) | Implémenté | Tests unitaires OK (fallback mémoire en test VM ; `sqflite` natif sur Android) |
| **B3** | Liste des signalements et pagination (`pageSize = 10`, `ScrollController`, déduplication) | Implémenté | Testé backend + `SignalementsProvider` |
| **B4** | Authentification JWT, inscription, connexion, mode visiteur, révocation | Implémenté | Tests automatisés backend & Flutter OK (18/18) |
| **B5** | Communication REST JSON, gestion erreurs `4xx/5xx`, double mode HTTP/HTTPS | Implémenté | Tests backend HTTP (8/8) et HTTPS (10/10) OK |
| **B6** | Upload multipart/Base64 et chargement asynchrone des images (`AppPhotoGallery`) | Implémenté | Testé côté backend HTTP/HTTPS |
| **B7** | Carte OpenStreetMap (`flutter_map`), marqueurs temps réel, Ma position, attribution OSM | Implémenté | Widget & navigation vérifiés ; GPS terrain non retesté sur ce dernier APK |
| **B8** | File d'attente hors ligne, persistance SQLite et synchronisation | Implémenté | `enqueue` & `markSynced` testés en VM ; scénario mode avion complet sur téléphone à valider |
| **A2** | Réactions unicitaires (`jaime`, `naime_pas`, `insister`) + compteurs | Implémenté | Testé backend + widget `A2ReactionBar` |
| **A4** | Niveaux d'urgence (`faible`, `moyen`, `critique`) + badges colorés | Implémenté | Testé backend + widget `A4UrgenceBadge` |
| **A5** | Routage automatique vers le service compétent (`SERVICE_MAP`) | Implémenté | Testé backend + widget `A5ServiceBadge` |
| **RSI 2** | 12 microservices pédagogiques d'authentification (01 à 12) | Implémenté | Blueprints Flask enregistrés dans `main_server.py` |

*Note d'honnêteté :* Les fonctionnalités avancées **A1, A3 et A6 à A10** ne font pas partie du périmètre implémenté dans ce code.

---

## Chapitre 4 — Technologies, outils et versions exactes

Toutes les versions ci-dessous ont été vérifiées directement sur l'environnement de build (`pubspec.lock`, `importlib.metadata`, `--version`, `aapt2`).

| Couche | Technologie / Package | Version exacte vérifiée | Rôle |
|---|---|---|---|
| **Backend** | Python | `3.11.8` | Langage serveur |
| **Backend** | Flask | `3.1.3` | Framework API REST |
| **Backend** | Flask-CORS | `6.0.5` | Autorisation des requêtes Cross-Origin (`CORS(app)`) |
| **Backend** | PyJWT | `2.13.0` | Signature et vérification des jetons JWT `HS256` |
| **Backend** | Werkzeug | `3.1.9` | Serveur WSGI / TLS local |
| **Backend** | Cryptography | `50.0.0` | Génération de la CA locale et certificats SAN |
| **Backend** | SQLite (`sqlite3`) | `3.43.1` | Base de données relationnelle serveur |
| **Frontend** | Flutter | `3.44.6` (`stable`) | Framework UI multiplateforme |
| **Frontend** | Dart | `3.12.2` | Langage applicatif mobile/web |
| **Frontend** | `http` | `1.6.0` | Client REST HTTP/HTTPS |
| **Frontend** | `sqflite` / `path` | `2.4.5` / `1.9.1` | Base SQLite locale Android (B2 / B8) |
| **Frontend** | `flutter_secure_storage` | `9.2.4` | Stockage chiffré Android Keystore (RSI 3) |
| **Frontend** | `provider` | `6.1.5+1` | Gestion d'état réactive |
| **Frontend** | `flutter_map` / `latlong2` | `6.2.1` / `0.9.1` | Cartographie OpenStreetMap (B7) |
| **Frontend** | `geolocator` | `11.1.0` | Géolocalisation GPS |
| **Frontend** | `image_picker` | `1.2.4` | Caméra & galerie multi-photos |
| **Frontend** | `flutter_svg` | `2.3.2` | Rendu d'icônes vectorielles SVG |
| **Build Android** | OpenJDK (Temurin) | `21.0.13.1` LTS | Compilation Java/Kotlin |
| **Build Android** | Gradle | `9.1.0` | Système de build Android |
| **Build Android** | Android SDK (APK) | `minSdk 24` / `targetSdk 36` | Cible Android 7.0+ |
| **Outillage** | Git / ReportLab | `2.55.0` / `4.5.1` | Versioning (hors dépôt local) / Génération PDF |

---

## Chapitre 5 — Sécurité

1. **Authentification JWT (`HS256`) :** émission lors de `/auth/login` et `/auth/register` avec `sub` (`user_id`), `username`, `jti` unique, `iat` et `exp` (`JWT_TTL_SECONDS = 3600`).
2. **Révocation des jetons :** `POST /auth/logout` enregistre le `jti` dans la table SQLite `revoked_tokens`. Le décorateur `@require_auth` rejette tout jeton révoqué (`401`).
3. **Persistance sécurisée du JWT (RSI 3) :** `SecureSessionStorage` utilise `flutter_secure_storage` (`AndroidOptions(encryptedSharedPreferences: true)`). Le jeton est sauvegardé avant l'activation de la session, validé au redémarrage par `GET /auth/me`, supprimé sur `401/403` ou `logout`, et **conservé** si le serveur est temporairement injoignable. Aucun JWT brut n'est journalisé.
4. **Protection des routes & Validation :** création (`POST /api/signalements`), upload (`POST /api/upload`), réactions et suppression (réservée au créateur, sinon `403`) exigent un JWT valide. Validation stricte des champs, extensions images autorisées, taille max 10 Mo et protection contre les traversées de répertoires.
5. **HTTPS/TLS & Double Mode (`APP_NETWORK_MODE`) :**
   - **Mode `secure_https` :** chiffrement TLS avec CA locale (`C:\Users\USER\.signalement_tls\local_ca.pem` embarquée publiquement dans l'app), `SecureHttp` sans `badCertificateCallback` ni `HttpOverrides.global`, et `cleartextTrafficPermitted="false"` sur Android.
   - **Mode `local_http` (soutenance LAN/Hotspot) :** HTTP local (`APP_NETWORK_MODE=local_http`) via la variante Android `localHttp` pour faciliter la démonstration sur point d'accès mobile sans installation manuelle de CA. *Limitation :* en mode `local_http`, le trafic Wi-Fi n'est pas chiffré ; son usage doit rester strictement limité au réseau local privé de démonstration.

---

## Chapitre 6 — Membres et répartition du travail

| Membre | Responsabilité (RSI 2 + Socle) | Travaux réalisés (vérifiés dans le code) | État |
|---|---|---|---|
| **Maryam** | Étape 01 + B7 Carte & Visiteur | `01_Maryam/access_control.py`, `visitor_guard.dart`, `b7_osm_map.dart` | Implémenté (carte/visiteur à revalider sur terrain) |
| **Siddick** | Étape 02 + UI Login/Register/Drawer | `02_Siddick/login_form_receiver.py`, `login_screen.dart`, `register_screen.dart`, `app_drawer.dart` | Implémenté |
| **Edena** | Étape 03 + Validation & Pagination B3 | `03_Edena/client_validator.py`, `client_validator.dart`, pagination `SignalementsProvider` | Implémenté & testé |
| **Ayouba** | Étape 04 + Auth Backend & Config | `04_Ayouba/auth_verifier.py`, `auth_http_client.dart`, `config.py`, routes `/auth/login` & `/auth/register` | Implémenté & testé |
| **Faiza** | Étape 05 + Émission JWT | `05_Faiza/token_issuer.py`, `token_inspector.dart`, `generate_token()` (`HS256`, `3600s`) | Implémenté & testé |
| **Julien** | Étape 06 + TTL & Expiration | `06_Julien/token_ttl.py`, `token_countdown.dart` | Implémenté |
| **Nguetche** | Étape 07 + RSI 3 + SQLite B2 | `07_Nguetche/token_session.py`, `auth_session_provider.dart`, `secure_session_storage.dart`, `b2_sqlite_db.dart` | Implémenté & testé (VM) |
| **Kratos** | Étape 08 + Intercepteur Bearer | `08_Kratos/auth_header_builder.py`, `auth_interceptor.dart` (`AuthorizedHttpClient`) | Implémenté |
| **Moubeke** | Étape 09 + Création B1 & Médias | `09_Moubeke/protected_action.py`, `b1_create_form.dart`, `services/photo_picker/*` | Implémenté |
| **Sakinatou** | Étape 10 + Middleware & Images B6 | `10_Sakinatou/auth_middleware.py`, `response_handler.dart`, `@require_auth`, `app_photo_gallery.dart` | Implémenté & testé (backend) |
| **Ita** | Étape 11 + Logout & Hors-ligne B8 | `11_Ita/logout_service.py`, `logout_button.dart`, `b8_offline_queue.dart`, `b8_offline_queue_page.dart` | Implémenté & testé (VM) |
| **Tres_Simple** | Étape 12 + A2/A4/A5 & Intégration | `12_Tres_Simple/post_logout_blocker.py`, `advanced_a2_a4_a5.dart`, `signalement.dart`, `widget_test.dart` | Implémenté & testé |

*Note :* Les noms de famille et prénoms complets des 12 membres doivent être confirmés et complétés manuellement dans la page de garde avant le dépôt final.

---

## Chapitre 7 — Installation et accès à l'application

### 7.1 Installation de l'APK sur Android
1. Récupérer le fichier **`Signalement_Urbain_Final.apk`** (copie de `app-localhttp-debug.apk`).
2. Sur le téléphone Android (Android 7.0+ / API 24+), ouvrir le fichier et autoriser l'installation depuis cette source (*Sources inconnues*).
3. Accorder les permissions demandées à l'usage : **Localisation (GPS)**, **Appareil photo** et **Photos/Médias**.

### 7.2 Conditions réseau et accès depuis le téléphone du professeur
- **Architecture réseau actuelle :** le backend Flask et la base `signalements.db` s'exécutent **localement sur le PC de développement** (port TCP `5000`), et non sur un serveur cloud public.
- **Conséquence directe :** si le professeur installe l'APK sur son propre téléphone depuis un autre réseau (données mobiles ou autre Wi-Fi), l'application **ne pourra pas joindre le serveur backend**, sauf si :
  1. Le téléphone du professeur est connecté au **même réseau Wi-Fi / Point d'accès mobile** que le PC hébergeant le backend, **ET**
  2. Le backend est démarré sur le PC avec :
     ```powershell
     cd backend_api
     $env:APP_NETWORK_MODE = "local_http"
     python main_server.py
     ```
  3. L'IPv4 du PC (`ipconfig`) est renseignée une fois dans l'application via **Menu (☰) -> IP du serveur (Hotspot)** (par défaut `192.168.1.235`).

### 7.3 Parcours d'utilisation
- **Mode visiteur :** consulter la liste et la carte dès l'ouverture sans compte.
- **Connexion / Inscription :** Menu (☰) -> **Se connecter** (compte démo documenté : `demo` / `password123`) ou **S'inscrire**.
- **Créer un signalement :** bouton **Créer un signalement** -> type, titre, description, urgence, photo(s), GPS -> Envoyer.
- **Carte :** onglet **Carte** -> bouton **Ma position** + marqueurs en temps réel.
- **Hors ligne & Synchro :** sans réseau, l'envoi est sauvegardé dans SQLite et visible dans Menu (☰) -> **File d'attente hors-ligne** avec bouton **Synchroniser maintenant**.

---

## Chapitre 8 — Tests et limites

| Niveau | Résultats vérifiés | Limites / Non testé |
|---|---|---|
| **CODE** | `flutter analyze` : **0 erreur, 0 warning** (22 `info` préexistants) ; code source vérifié pour B1–B8, A2/A4/A5, RSI 1, RSI 3, 12 microservices | Dépôt non initialisé en Git (pas d'historique de commits) |
| **AUTOMATED** | Backend `local_http` : **8/8 PASS** ; Backend `secure_https` : **10/10 PASS** ; Flutter (`local_http` & `secure_https`) : **18/18 PASS** | Les tests `AuthSessionProvider` et `B2SqliteDb` utilisent un stockage en mémoire et `MockClient` sur la VM Dart |
| **DEVICE** | APK `com.example.signalement_urbain.localhttp` installé (`Success`) et lancé (`Events injected: 1`) sur **Redmi 13C (`23106RN0DA`, Android 15)** | Le parcours interactif complet sur téléphone (caméra, GPS terrain, mode avion + synchro, kill + restauration `/auth/me`) reste à valider manuellement en conditions réelles |
| **DEMO** | Procédure LAN/Hotspot et IP dynamique intégrées et prêtes | Dépend de la présence du PC serveur sur le même Wi-Fi/Hotspot que le téléphone démonstrateur |

---

## Chapitre 9 — Conclusion

Le projet **Signalement Urbain** répond à l'ensemble des objectifs fonctionnels et pédagogiques demandés (B1–B8, A2/A4/A5, 12 microservices RSI 2), tout en intégrant une persistance sécurisée du JWT (RSI 3 via Android Keystore) et un double mode réseau centralisé (`local_http` pour la soutenance locale / `secure_https` avec CA locale pour un transport chiffré). La principale perspective d'évolution consiste à déployer le backend Flask derrière un serveur WSGI + Nginx avec certificat TLS public (Let's Encrypt) afin de rendre l'application accessible depuis Internet sans dépendre d'un réseau local.
