# DOSSIER TECHNIQUE DE RÉFÉRENCE — SIGNALEMENT URBAIN

> **Document de référence technique et éditoriale (destiné au dépôt universitaire et à la mise en forme finale)**  
> **Projet :** Signalement Urbain — Groupe **RSI 2** (12 membres actifs)  
> **Date de l'évaluation :** 18 décembre 2026 | **Version :** 1.0 (Release Candidate vérifiée)

---

## Page 1 — Couverture
- **Titre :** SIGNALEMENT URBAIN — Application Mobile Citoyenne et API REST Sécurisée
- **Sous-titre :** Architecture Flutter / Python Flask, SQLite Hors-Ligne et Microservices d'Authentification JWT
- **Établissement :** *[À COMPLÉTER PAR LE GROUPE — Ville cible de démonstration : Ngaoundéré, Cameroun]*
- **Groupe & Spécialité :** Groupe RSI 2 — Travaux Pratiques (GLO / RSI / RT) — Sujet B4 (Authentification & Jetons)
- **Effectif actif :** **12 membres actifs** *(réconciliation effectuée : retrait de Fayza Nabila Mohamed, intégration de Tibokbe Ndomga Wilfreid en binôme avec Moubeke, et réconciliation de Ita Prosper Igor)*
- **Date d'évaluation :** 18 décembre 2026 — **Version :** v1.0

---

## Page 2 — Présentation du projet
- **Problématique :** Dans les zones urbaines (ex. Ngaoundéré), la remontée d'incidents (voirie, éclairage, déchets, eau/électricité, sécurité) manque d'un canal structuré, géolocalisé, tolérant aux coupures réseau et orienté vers les services compétents.
- **Objectif principal :** Fournir une application mobile simple permettant la consultation libre par tout citoyen, la déclaration sécurisée et géolocalisée d'incidents avec photos, la continuité hors ligne et le routage automatique vers les services techniques.
- **Public cible :** Citoyens (consultation et signalement), agents/services compétents (Mairie, Police, Sapeurs-pompiers, Collecte des déchets, Opérateurs), et jury d'évaluation.
- **Solution proposée :** Client mobile **Flutter** (Android / Web) relié à une API REST **Python Flask** + **SQLite**, intégrant les 8 fonctionnalités de base (**B1–B8**), 3 fonctionnalités avancées (**A2, A4, A5**), la persistance sécurisée du jeton (**RSI 3**), et une architecture pédagogique en **12 microservices RSI 2**.
- **Scénario d'utilisation concret :** Un citoyen ouvre l'application en mode visiteur, consulte la liste et la carte des incidents, se connecte (ou s'inscrit), photographie un nid-de-poule avec sa position GPS et un niveau d'urgence, l'envoie (ou le met en file d'attente hors ligne s'il n'a pas de réseau), puis voit l'incident routé vers la Mairie et ouvert aux réactions.

---

## Page 3 — Architecture technique

```text
+-------------------------------------------------------------------------+
|               APPLICATION MOBILE FLUTTER (Android / Web)                |
|  UI : Liste paginée (B3/B6) | Carte OSM (B7) | Formulaire (B1) | Drawer |
|  État : AuthSessionProvider (RSI 3)  |  SignalementsProvider (B3/A2)    |
|  Stockage : B2SqliteDb (sqflite v2 + index) | FlutterSecureStorage (JWT)|
|  Réseau : ApiConfig (APP_NETWORK_MODE = local_http | secure_https)      |
+------------------------------------+------------------------------------+
                                     |  HTTP (LAN/Hotspot) ou HTTPS/TLS
                                     v  JSON + Multipart + Bearer JWT
+-------------------------------------------------------------------------+
|                 BACKEND PYTHON FLASK (main_server.py)                   |
|  API REST : /auth/* | /api/signalements/* | /api/upload | /uploads/*    |
|  Sécurité : @require_auth (JWT HS256 + table revoked_tokens) + CORS     |
|  12 Microservices RSI 2 : blueprints pédagogiques 01..12                |
|  Persistance : SQLite serveur (signalements.db, FK ON) + /uploads/      |
+-------------------------------------------------------------------------+
```

- **Points clés :** SQLite mobile (`B2SqliteDb`) assure le cache et la file d'attente `B8` indépendamment de SQLite serveur (`signalements.db`). La carte utilise **OpenStreetMap** (`flutter_map`) centrée sur Ngaoundéré (`7.32765, 13.58472`). Les 12 microservices RSI 2 modélisent étape par étape le cycle complet d'authentification JWT.

---

## Page 4 — Fonctionnalités réalisées (B1–B8 & A2, A4, A5)

| Code | Fonctionnalité | Utilité & Fonctionnement | État de validation |
|---|---|---|---|
| **B1** | Création d'un signalement | Formulaire (type, titre, description, urgence, photos, GPS) avec envoi ou bascule hors-ligne | Implémenté (tests unitaires OK ; caméra/GPS terrain à valider sur appareil) |
| **B2** | Base SQLite locale | Table `signalements` v2, migration non destructive, index `idx_type` et `idx_synced`, CRUD | Implémenté & testé (fallback mémoire en VM ; `sqflite` natif sur Android) |
| **B3** | Liste & pagination | Chargement progressif (`10` éléments/page), `ScrollController`, déduplication, pull-to-refresh | Implémenté & testé (backend + `SignalementsProvider`) |
| **B4** | Authentification & Visiteur | Consultation libre visiteur, inscription, connexion, JWT HS256 (`3600s`), révocation logout | Implémenté & testé (backend + `18/18` Flutter) |
| **B5** | Communication REST JSON | Gestion HTTP `2xx/4xx/5xx`, timeouts, double mode centralisé `local_http` / `secure_https` | Implémenté & testé (`8/8` HTTP + `10/10` HTTPS) |
| **B6** | Chargement d'images | Upload multipart/Base64 (max 10 Mo), galerie asynchrone + aperçu plein écran | Implémenté & testé côté backend |
| **B7** | Carte & Géolocalisation | Carte OpenStreetMap (`flutter_map`), marqueurs temps réel, bouton « Ma position », attribution OSM | Implémenté (navigation testée ; GPS terrain à valider sur appareil) |
| **B8** | Mode hors ligne & Synchro | File d'attente SQLite (`is_synced=0`), détection joignabilité serveur, envoi photos + idempotence | Implémenté & testé en VM ; scénario mode avion à valider sur appareil |
| **A2** | Réactions unicitaires | Boutons « Aimer », « Ne pas aimer », « Insister » avec unicité par utilisateur/signalement | Implémenté & testé (backend + `widget_test.dart`) |
| **A4** | Niveaux d'urgence | Qualification (`faible`, `moyen`, `critique`) avec badges colorés persistés en base | Implémenté & testé (backend + `widget_test.dart`) |
| **A5** | Routage service compétent | Association automatique catégorie -> service (Mairie, Police, Pompiers, Déchets, Opérateurs) | Implémenté & testé (backend + `widget_test.dart`) |

*Les fonctionnalités A1, A3 et A6–A10 ne font pas partie du périmètre implémenté dans ce projet.*

---

## Page 5 — Technologies et outils (versions vérifiées)

- **Langages :** Python `3.11.8` (Backend), Dart `3.12.2` (Frontend).
- **Frameworks :** Flask `3.1.3` (+ Flask-CORS `6.0.5`, Werkzeug `3.1.9`), Flutter `3.44.6` (canal `stable`).
- **Bases de données :** SQLite `3.43.1` (serveur) et `sqflite 2.4.5` (mobile Android).
- **Packages essentiels :** `PyJWT 2.13.0`, `cryptography 50.0.0`, `flutter_secure_storage 9.2.4`, `http 1.6.0`, `provider 6.1.5+1`, `flutter_map 6.2.1`, `geolocator 11.1.0`, `image_picker 1.2.4`, `flutter_svg 2.3.2`.
- **Environnement Android & Outillage :** OpenJDK `21.0.13.1` LTS, Gradle `9.1.0`, APK `minSdk 24` (Android 7.0+) / `targetSdk 36`, ReportLab `4.5.1`.

---

## Page 6 — Membres et responsabilités (12 membres actifs)

Voir détail complet dans `03_REPARTITION_NOMINATIVE_VERIFIEE.md`. Hiérarchie éditoriale :
1. **ABOUBAKAR IBRAHIM SIDDICK** (Contributeur principal) : interfaces de connexion et d'inscription, menu latéral Android (*Drawer*), architecture d'intégration et coordination du socle technique.
2. **KAPSEU KENGNE FELICITE EDENA** (Deuxième contributrice) : validation des formulaires côté client, pagination incrémentale B3, contrôles de cohérence des données et intégration/tests.
3. **Autres membres actifs :** Ngueche Njoujip Toko Stevy Arnaud (session persistante RSI 3 + SQLite B2), Ayouba Boubakary (vérification auth & configuration réseau/DB), Tala Maryam Ousmanou (contrôle d'accès visiteur, carte B7 & consolidation du périmètre sécurité/jeton), Ango Mengame Julien Aimé (gestion durée de vie/expiration JWT), Akouakeng Fozap Cratos (intercepteur `Authorization`), **Moubeke & Tibokbe Ndomga Wilfreid** (binôme 50 % / 50 % sur création B1 & gestion des photos), Sakinatou Yaya (middleware serveur JWT & affichage images B6), Ita Prosper Igor (déconnexion/révocation & file hors-ligne B8), Mahamat Adoum Hassan Annour (fonctionnalités avancées A2/A4/A5, modèle de données & tests de non-régression).

---

## Page 7 — Sécurité et qualité
- **JWT HS256 & Révocation :** jetons signés valables `3600 s` (`jti` unique révoqué en base SQLite lors du logout).
- **Stockage sécurisé Android (RSI 3) :** `flutter_secure_storage` (Android Keystore / `EncryptedSharedPreferences`), restauration via `GET /auth/me` au démarrage, suppression sur `401/403` ou `logout`, conservation si serveur injoignable.
- **Mode réseau de l'APK remis :** l'APK `Signalement_Urbain_Final.apk` est compilé avec la variante **`localHttp`** (`APP_NETWORK_MODE=local_http`) afin de fonctionner simplement sur Wi-Fi / Point d'accès mobile lors de l'évaluation ; la variante stricte **`secureHttps`** (CA locale hors dépôt, `cleartextTrafficPermitted=false`) est conservée séparément dans le projet pour les déploiements chiffrés.
- **Tests exécutés :** `flutter analyze` (`0` erreur, `0` warning), backend HTTP (`8/8 PASS`), backend HTTPS (`10/10 PASS`), Flutter (`18/18 PASS` en modes `local_http` et `secure_https`). Sur appareil Redmi 13C : APK installé et lancé (`Events injected: 1`) ; tests interactifs terrain (caméra, GPS, mode avion) restant à exécuter en conditions réelles.

---

## Page 8 — Installation, test en moins de 5 minutes et audit d'accès professeur
- **Audit honnête :** l'application dépend du backend Flask local pour les opérations serveur (liste initiale, login/inscription, création serveur, upload, réactions, synchro). Sur un téléphone isolé sans connexion au PC serveur, seuls l'ouverture, le mode visiteur, la consultation du cache SQLite existant et la mise en file locale (si déjà connecté) sont autonomes.
- **Parcours « Comment tester notre application en moins de 5 minutes » :**
  1. Connecter le téléphone et le PC démonstrateur au **même Wi-Fi ou Point d'accès mobile** (backend démarré en `APP_NETWORK_MODE=local_http`).
  2. Télécharger et installer **`Signalement_Urbain_Final.apk`** (autoriser les sources inconnues si demandé).
  3. Ouvrir l'application, accorder les permissions (GPS, Caméra, Photos), puis ouvrir **Menu (☰) -> IP du serveur (Hotspot)** et saisir l'IPv4 du PC si différente de `192.168.1.235`.
  4. Explorer en **mode visiteur** (Liste + Carte OSM), puis se connecter avec le compte de démonstration documenté (`demo` / `password123`) ou créer un compte.
  5. Créer un signalement avec photo + GPS, tester les réactions (`A2`), couper le Wi-Fi pour tester la file hors ligne (`B8`), puis rétablir et synchroniser.

---

## Page 9 — Conclusion et perspectives
Le groupe **RSI 2** livre une application complète, structurée et honnêtement documentée couvrant les fonctionnalités B1–B8, A2/A4/A5, la persistance sécurisée RSI 3 et les 12 microservices pédagogiques. L'évolution prioritaire consiste à déployer le backend Flask derrière Gunicorn/Nginx avec un certificat TLS public (Let's Encrypt) pour permettre un accès autonome depuis Internet sans dépendre d'un réseau local.
