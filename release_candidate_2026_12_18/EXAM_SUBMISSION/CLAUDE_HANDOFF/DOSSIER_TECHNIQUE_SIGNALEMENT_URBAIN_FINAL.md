# DOSSIER TECHNIQUE FINAL — SIGNALEMENT URBAIN

**Projet :** Signalement Urbain — Application Mobile Citoyenne & API REST  
**Groupe :** RSI 2 — Travaux Pratiques (GLO / RSI / RT) — Sujet B4 (Authentification et Jetons JWT)  
**Zone cible :** Ngaoundéré, Cameroun (`7.32765, 13.58472`)  
**Effectif :** **13 membres actifs**  
**Date :** 18 décembre 2026 | **Version :** 1.0

---

## 1. Présentation du projet
- **Problématique :** Dans les zones urbaines comme Ngaoundéré, les incidents du quotidien (voirie dégradée, déchets, éclairage, sécurité, pannes télécoms) peinent à être remontés de façon structurée, géolocalisée et orientée vers le bon service technique, notamment lorsque le réseau est instable.
- **Objectif :** Offrir une application Android simple permettant la consultation libre sans compte (**mode visiteur**), la publication sécurisée de signalements avec photos et GPS, le fonctionnement hors ligne (**SQLite**) et le routage automatique vers le service compétent.
- **Public cible :** Citoyens, services techniques (Mairie, Police, Sapeurs-pompiers, Collecte des déchets, Opérateurs téléphoniques) et jury d'évaluation.

---

## 2. Architecture technique
- **Client mobile (`Flutter 3.44.6` / `Dart 3.12.2`) :** interface Material 3 (Liste paginée, Carte OpenStreetMap, Formulaire B1, File hors ligne B8, Menu Android), état réactif `Provider`, stockage chiffré `flutter_secure_storage` (Android Keystore) et base locale `sqflite` (`B2`).
- **Backend (`Python 3.11.8` / `Flask 3.1.3` / `Gunicorn 22.0.0` / `Docker`) :** API REST JSON sécurisée par JWT `HS256` (`PyJWT 2.13.0`), révocation des jetons (`revoked_tokens`), 12 microservices pédagogiques RSI 2, compatibilité duale SQLite (local) / **PostgreSQL Supabase** (`chbvbarvwxnlmwymavft`, région `eu-west-3`) et **Supabase Storage** privé (`signalements-photos`).

---

## 3. Fonctionnalités réalisées
- **B1** Création d'un signalement (catégorie, titre, description, urgence, multi-photos caméra/galerie, GPS).
- **B2** Persistance SQLite locale (`signalements` v2, index `idx_type` et `idx_synced`, opérations CRUD).
- **B3** Liste paginée (`10` éléments par page), défilement progressif, déduplication et rafraîchissement.
- **B4** Mode visiteur, inscription, connexion, jeton JWT `HS256` (`3600 s`), persistance Android Keystore et déconnexion révoquée.
- **B5** Communication REST JSON avec gestion des codes `2xx/4xx/5xx` et bascule centralisée réseau.
- **B6** Upload et chargement asynchrone des images avec galerie plein écran.
- **B7** Cartographie OpenStreetMap (`flutter_map`), marqueurs temps réel, bouton « Ma position » et attribution OSM.
- **B8** File d'attente hors ligne SQLite et synchronisation automatique/manuelle au retour du réseau.
- **A2** Réactions citoyennes unicitaires (*Aimer*, *Ne pas aimer*, *Insister*).
- **A4** Qualification du niveau d'urgence (*Faible*, *Moyen*, *Critique*).
- **A5** Routage automatique vers le service compétent (`SERVICE_MAP`).
- **RSI 2** Architecture pédagogique en 12 étapes modulaires d'authentification JWT.

---

## 4. Technologies et versions vérifiées
- **Langages :** Python `3.11.8`, Dart `3.12.2`
- **Frameworks :** Flask `3.1.3` (`Flask-CORS 6.0.5`, `Werkzeug 3.1.9`), Flutter `3.44.6` (`stable`)
- **Bases de données :** PostgreSQL (Supabase), SQLite `3.43.1` (serveur dev) et `sqflite 2.4.5` (mobile)
- **Sécurité & Cloud :** `PyJWT 2.13.0`, `flutter_secure_storage 9.2.4`, Docker `28.4.0`, Gunicorn `22.0.0`, Supabase Storage privé
- **Cartographie & Médias :** `flutter_map 6.2.1`, `latlong2 0.9.1`, `geolocator 11.1.0`, `image_picker 1.2.4`, `provider 6.1.5+1`, `http 1.6.0`
- **Android Build :** OpenJDK `21.0.13.1 LTS`, Gradle `9.1.0`, `minSdk 24` (Android 7.0+) / `targetSdk 36`

---

## 5. Membres du groupe et répartition (13 membres actifs)
1. **ABOUBAKAR IBRAHIM SIDDICK — Contributeur principal n° 1 :** authentification, interfaces de connexion et inscription, navigation (Drawer), intégration transversale, coordination technique et préparation de la version livrable.
2. **KAPSEU KENGNE FELICITE EDENA — Contributrice secondaire n° 2 :** validation des données, pagination B3, validation des formulaires, chargement progressif, déduplication et tests associés.
3. **TALA MARYAM OUSMANOU — Contributrice secondaire n° 3 :** accès visiteur, OpenStreetMap, GPS et contribution au périmètre des jetons.
4. **NGUECHE NJOUJIP TOKO STEVY ARNAUD :** persistance sécurisée du JWT (Android Keystore) et base SQLite mobile B2.
5. **AYOUBA BOUBAKARY :** vérification des identifiants côté serveur, routes `/auth/login` & `/auth/register` et configuration réseau/BDD.
6. **ANGO MENGAME JULIEN AIMÉ :** gestion de la durée de vie (`3600 s`) et du suivi d'expiration des jetons JWT.
7. **AKOUAKENG FOZAP CRATOS :** intercepteur client injectant l'en-tête `Authorization: Bearer <token>` sur les requêtes protégées.
8. **MOUBEKE (50 %) & TIBOKBE NDOMGA WILFREID (50 %) :** binôme sur le formulaire de création B1, la sélection multi-photos/caméra et l'intégration du parcours de création.
9. **SAKINATOU YAYA :** middleware d'autorisation serveur (`@require_auth`), validation des uploads et galerie d'images B6.
10. **ITA PROSPER IGOR :** déconnexion, révocation des jetons (`revoked_tokens`) et file de synchronisation hors ligne B8.
11. **MAHAMAT ADOUM HASSAN ANNOUR (70 %) & KHAN DIEUDONNE (30 %) :** binôme sur les fonctionnalités avancées A2 (réactions), A4 (urgence) et A5 (routage), avec responsabilités principales assurées par Mahamat Adoum Hassan Annour (modèle de données et non-régression).

---

## 6. Installation, accès et utilisation par le professeur
- **APK disponible pour la remise :** `Signalement_Urbain_Final.apk` (copie de `app-localhttp-debug.apk`, `181 391 899` octets, `com.example.signalement_urbain.localhttp`, `minSdk 24`) — ou `app-debug.apk` (`189 499 890` octets, mode HTTPS local).
- **État réel du déploiement cloud :** la base PostgreSQL et le bucket privé Supabase (`signalement-urbain-prod`, `eu-west-3`) sont créés et migrés, le code Dockerisé est publié sur GitHub, mais le service public Render (`https://signalement-urbain-api.onrender.com`) retourne actuellement `404` (`x-render-routing: no-server`) car le déploiement final du conteneur n'est pas encore achevé.
- **Ce que le professeur peut tester immédiatement avec l'APK seul :** installation sur Android 7.0+, ouverture de l'application, autorisations (GPS, Caméra, Photos), navigation en mode visiteur, interface Liste/Carte (tuiles OSM avec Internet) et conservation locale SQLite B2/B8.
- **Pour tester les échanges serveur complets :** finaliser le démarrage du service Render (ou lancer le backend Flask local sur le même réseau Wi-Fi/Hotspot via Menu ☰ -> *IP du serveur* avec le compte `demo` / `password123`).
