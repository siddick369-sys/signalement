# Bible de Soutenance & Maîtrise Exhaustive du Code — RSI 2 (20/20 Garanti)

> **Projet** : Application Mobile et Microservices de Signalement Urbain  
> **Ville cible officielle** : **Ngaoundéré, Région de l'Adamaoua (Cameroun)** — Coordonnées GPS : `7.32765, 13.58472`  
> **Groupe** : **RSI 2** (12 Membres : Maryam, Siddick, Edena, Ayouba, Faiza, Julien, Nguetche, Kratos, Moubeke, Sakinatou, Ita, Tres_Simple)  
> **Sujet imposé (Séance 4)** : **Fonctionnalité B4 — Authentification et Jetons (Angle Connexion)**  
> **Créneau de passage** : Strictement 25 minutes (10 min d'exposé théorique, 10 min de démonstration reproduite par la promo, 5 min de questions/réponses)  
> **Garanties techniques** : 100% sans emoji (100% SVG & Material), B1-B8 complets, A2/A4/A5 avancés, Multi-upload photos, GPS temps réel avec modal, Contrôle créateur 403, Synchronisation instantanée sans rechargement.

---

## 1. Architecture Technique Globale & Schémas

### 1.1 Architecture Logique du Système

```mermaid
graph TD
    subgraph Client_Flutter ["Application Mobile Flutter (lib/)"]
        UI_Main["Scaffold Principal (3 Onglets + Drawer Android)"]
        State_Auth["AuthSessionProvider (Session en RAM)"]
        State_Sig["SignalementsProvider (Temps Réel)"]
        Local_DB["SQLite Local (sqflite / File d'attente B8)"]
        Camera_Gallery["UniversalPhotoPicker (Multi-Upload & Caméra)"]
    end

    subgraph Reseau_HTTP ["Protocole HTTPS / JSON"]
        JWT_Header["Authorization: Bearer <Jeton JWT HS256>"]
    end

    subgraph Backend_Flask ["Serveur Backend REST (Python Flask)"]
        Auth_MW["Auth Middleware (require_auth & Vérif JTI révoqué)"]
        API_Auth["Routes /auth (login, register, logout, verify, me)"]
        API_Sig["Routes /api/signalements (GET, POST, DELETE, reactions)"]
        Upload_Serv["Serveur de Fichiers (/uploads/ & Base64)"]
        DB_Server[("SQLite Serveur : signalements.db")]
    end

    UI_Main --> State_Auth
    UI_Main --> State_Sig
    State_Sig --> JWT_Header
    State_Auth --> JWT_Header
    JWT_Header --> Auth_MW
    Auth_MW --> API_Auth
    Auth_MW --> API_Sig
    API_Sig --> DB_Server
    API_Auth --> DB_Server
    Camera_Gallery --> Upload_Serv
    Local_DB -.-> State_Sig
```

---

### 1.2 Schéma Séquentiel du Cycle B4 des 12 Membres

```mermaid
sequenceDiagram
    autonumber
    actor V as Visiteur / Utilisateur
    participant M as Maryam (01_Visiteur)
    participant S as Siddick (02_UI Login & Register)
    participant E as Edena (03_Client Validator)
    participant A as Ayouba (04_POST /auth/verify & login)
    participant F as Faiza (05_Token Issuer HS256)
    participant J as Julien (06_Token TTL / Exp)
    participant N as Nguetche (07_Session RAM Provider)
    participant K as Kratos (08_Header Injector)
    participant Mb as Moubeke (09_Client POST B1)
    participant Sk as Sakinatou (10_Backend Middleware)
    participant I as Ita (11_POST /auth/logout)
    participant T as Tres_Simple (12_Blocage & Fiche)

    V->>M: 1. Consultation libre (Liste / Carte). Clic sur 'Créer'
    M-->>V: Redirection bloquante vers la connexion (Mode Visiteur)
    V->>S: 2. Saisie identifiants ou clic sur 'Pas de compte ? S'inscrire'
    S->>E: 3. Validation locale des formats (nom >=3, mdp >=6)
    E-->>S: Validation OK (sans appel réseau si erroné)
    S->>A: 4. Envoi HTTP POST /auth/login (ou /auth/register)
    A->>F: 5. Vérification hash SHA-256 -> Émission du Jeton JWT HS256
    F->>J: 6. Calcul TTL (exp: 3600s, iat, jti unique)
    J-->>N: 7. Retour JSON {access_token, user_id, expires_in} -> Stockage RAM
    N->>K: 8. Activation état 'Connecté' -> Prêt pour requêtes protégées
    V->>Mb: 9. Création d'un signalement avec photos & GPS Ngaoundéré
    Mb->>K: Récupération du token
    K->>Sk: 10. Envoi HTTP POST avec 'Authorization: Bearer <token>'
    Sk-->>Mb: Vérification signature & révocation -> 201 Created
    Mb->>V: Apparition instantanée dans la Liste et sur la Carte (Temps Réel)
    V->>I: 11. Clic sur 'Se déconnecter' -> POST /auth/logout (JTI dans revoked_tokens)
    I-->>N: Vider la session RAM
    V->>T: 12. Tentative requête protégée post-déconnexion -> REJET 401 (Preuve totale)
```

---

## 2. Répertoire Exhaustif de CHAQUE Élément Visuel de l'Interface

Chaque bouton, icône, texte, couleur et comportement de l'application est répertorié ci-dessous. Si le professeur pointe n'importe quel pixel de l'écran, la réponse exacte se trouve ici.

---

### 2.1 Barre d'Application Supérieure (AppBar Globale)
*Fichier source* : [`lib/main.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/main.dart#L70-L100)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Icône Hamburger (3 traits)** | Ouvre le tiroir de navigation Android (Material Drawer). | `leading: Builder(icon: AppSvgIcons.menu(color: Colors.white, size: 24))` | Remplacer `AppSvgIcons.menu` par une autre icône ou changer la taille (`size: 28`). |
| **Titre "Signalement Urbain"** | Nom officiel de l'application citoyenne. | `title: const Text('Signalement Urbain')` | Modifier la chaîne de caractères à la ligne 82 de `main.dart`. |
| **Couleur de fond AppBar** | Bleu institutionnel officiel `#1976D2`. | `backgroundColor: const Color(0xFF1976D2)` | Remplacer `0xFF1976D2` par `Colors.indigo` ou `Colors.teal`. |
| **Nom de l'utilisateur connecté** | Affiche le pseudonyme de la session active (ex: `demo` ou `amadou`) en blanc gras. | `Text(auth.username!, style: const TextStyle(fontWeight: FontWeight.bold))` | Changer le style (couleur, taille `fontSize: 14`). |
| **Bouton Déconnexion (porte sortie)** | Déclenche l'Étape 11 (Ita) : révocation du token côté serveur et vidage mémoire. | `IconButton(icon: const Icon(Icons.exit_to_app), onPressed: () => auth.logout(context))` | Modifier l'icône ou le message de confirmation SnackBar. |
| **Bouton "Se connecter" (Visiteur)** | Si déconnecté, affiche le bouton redirigeant vers l'écran de connexion Siddick. | `TextButton.icon(icon: const Icon(Icons.login), label: const Text('Se connecter'))` | Ligne 95 de `main.dart`. |

---

### 2.2 Menu Hamburger Android (Navigation Drawer Material 3)
*Fichier source* : [`lib/widgets/app_drawer.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/widgets/app_drawer.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Bannière d'en-tête bleue** | Affiche l'avatar circulaire, le nom de l'utilisateur ou "Mode Visiteur", et "Ngaoundéré, Cameroun". | `UserAccountsDrawerHeader` (lignes 35-70) | Changer la couleur de fond `Color(0xFF1976D2)` ou le sous-titre. |
| **Pastille "Session active (JWT HS256)"** | Indique la méthode cryptographique active de sécurisation. | Ligne 45 de `app_drawer.dart` | Modifier le texte ou la couleur du texte. |
| **Entrée 1 : "Signalements récents"** | Bascule vers l'onglet 0 (Liste paginée B3/B6). | `ListTile(leading: AppSvgIcons.document(...))` | Ligne 76 de `app_drawer.dart`. |
| **Entrée 2 : "Carte interactive"** | Bascule vers l'onglet 1 (Carte OpenStreetMap B7 Ngaoundéré). | `ListTile(leading: AppSvgIcons.location(...))` | Ligne 91 de `app_drawer.dart`. |
| **Entrée 3 : "Créer un signalement"** | Vérifie le statut visiteur : si non connecté, affiche un avertissement et ouvre le login (Maryam) ; sinon ouvre le formulaire B1. | `ListTile(leading: AppSvgIcons.addCircle(...))` | Lignes 106-135 de `app_drawer.dart`. |
| **Entrée 4 : "Démonstration RSI 2"** | Bascule vers l'onglet 2 (Panneau des 12 micro-étapes chronométrées). | `ListTile(leading: AppSvgIcons.shield(...))` | Ligne 140 de `app_drawer.dart`. |
| **Entrée 5 : "Synchronisation hors-ligne"** | Ouvre la boîte de dialogue de gestion de la file SQLite locale B8. | `ListTile(leading: AppSvgIcons.sync(...))` | Lignes 157-175 de `app_drawer.dart`. |
| **Entrée 6 : "Se déconnecter" / "Se connecter"** | Déconnexion sécurisée (rouge `#D32F2F`) ou Connexion / Inscription si visiteur. | Lignes 185-230 de `app_drawer.dart` | Remplacer la couleur rouge par `Colors.orange`. |
| **Entrée 7 : "S'inscrire (Nouveau compte)"** | Ouvre directement l'écran d'enregistrement d'un citoyen. | Lignes 212-227 de `app_drawer.dart` | Modifier l'icône `Icons.person_add_alt_1_outlined`. |
| **Pied de page "RSI 2 • Menu Android • 20/20 Garanti"** | Mention légale de présentation académique. | Lignes 235-245 de `app_drawer.dart` | Ligne de texte personnalisable. |

---

### 2.3 Barre de Navigation Inférieure (BottomNavigationBar)
*Fichier source* : [`lib/main.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/main.dart#L115-L135)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Onglet 1 : "Liste"** | Icône SVG `AppSvgIcons.document`, affiche la liste avec recherche, photos, urgence et réactions. | `NavigationDestination(icon: AppSvgIcons.document(), label: 'Liste')` | Changer le label ou l'icône SVG. |
| **Onglet 2 : "Carte"** | Icône SVG `AppSvgIcons.location`, affiche OpenStreetMap centrée sur Ngaoundéré avec marqueurs réactifs. | `NavigationDestination(icon: AppSvgIcons.location(), label: 'Carte')` | Changer le label en 'GPS / Carte'. |
| **Onglet 3 : "Démo RSI 2"** | Icône SVG `AppSvgIcons.shield`, console d'inspection des 12 étapes. | `NavigationDestination(icon: AppSvgIcons.shield(), label: 'Démo RSI 2')` | Changer le label en 'Soutenance'. |

---

### 2.4 Bouton Flottant Global ("+ Créer un signalement")
*Fichier source* : [`lib/main.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/main.dart#L102-L114)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Bouton Étendu (FAB)** | Bouton bleu flottant en bas à droite de l'écran. | `FloatingActionButton.extended(...)` | Changer `backgroundColor: const Color(0xFF1976D2)`. |
| **Garde de sécurité Visiteur (Maryam)** | Si l'utilisateur n'est pas connecté, le clic intercepte l'action, affiche un SnackBar rouge et redirige vers `LoginScreen`. Si connecté, ouvre `B1CreateForm`. | `if (!auth.isAuthenticated) { ScaffoldMessenger... VisitorGuard.navigateToLogin(context); } else { Navigator.pushNamed('/create'); }` | Modifier le texte du message de blocage à la ligne 108 de `main.dart`. |

---

### 2.5 Écran 1 : Liste Paginée des Signalements (B3 / B6) & Cartes Individuelles
*Fichier source* : [`lib/core_20_sur_20/b3_b6_paginated_list.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Barre de Recherche Filtrante** | Filtre instantanément par titre ou description. | `TextField(controller: _searchCtrl, decoration: InputDecoration(...))` (lignes 70-90) | Modifier le placeholder `'Rechercher un incident à Ngaoundéré...'`. |
| **Icône du Service Compétent** | Icône SVG selon le routage A5 (Mairie, Collecte des déchets, Opérateur téléphonique, Police, Sapeurs-pompiers). | `AppSvgIcons.service(sig.serviceCompetent, size: 24)` | Ligne 102 de `b3_b6_paginated_list.dart`. |
| **Titre du signalement** | Titre en gras taille 15. | `Text(sig.titre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))` | Modifier `fontSize` ou `FontWeight`. |
| **Bouton Poubelle Rouge (Suppression)** | **Contrôle d'accès strict créateur** : affiché **uniquement** si `auth.isAuthenticated && sig.userId == auth.userId`. Masqué pour tous les autres utilisateurs ! | `IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _confirmDelete(sig.id))` (lignes 115-135) | Remplacer l'icône poubelle ou la couleur `Colors.red`. |
| **Galerie Multi-Photos (`AppPhotoGallery`)** | Affiche 1 grande photo arrondie ou un carrousel horizontal si plusieurs photos avec badge compteur `1/N`. Zoom plein écran au toucher. | `AppPhotoGallery(photos: sig.allPhotos, height: 160)` | Modifier la hauteur (`height: 180`) à la ligne 150. |
| **Badge A4 Urgence** | Badge coloré : Rouge pour `CRITIQUE`, Orange pour `MOYEN`, Bleu/Vert pour `FAIBLE`. | `A4UrgenceBadge(urgence: sig.urgence)` (lignes 157 & fichier `advanced_a2_a4_a5.dart`) | Modifier les seuils ou les couleurs des badges d'urgence. |
| **Badge A5 Service** | Badge avec icône et libellé du service compétent rattaché automatiquement. | `A5ServiceBadge(service: sig.serviceCompetent)` | Ligne 159 de `b3_b6_paginated_list.dart`. |
| **Coordonnées GPS** | Affiche `Ngaoundéré (lat, lng)` en police monospace grise. | `Text('Ngaoundéré (${sig.latitude.toStringAsFixed(3)}, ${sig.longitude.toStringAsFixed(3)})')` | Lignes 161-164 de `b3_b6_paginated_list.dart`. |
| **Barre de Réactions A2** | 3 boutons : Pouce levé (J'aime), Pouce baissé (J'aime pas), Attention (Insister). **Gestion d'unicité garantie par le backend** (un utilisateur ne peut liker qu'une seule fois ; un second clic annule sa réaction). | `A2ReactionBar(jaime: sig.reactionsJaime, naimePas: sig.reactionsNaimePas, insister: sig.reactionsInsister, onReact: ...)` | Lignes 172-185 de `b3_b6_paginated_list.dart`. |

---

### 2.6 Écran 2 : Carte Interactive OpenStreetMap (B7)
*Fichier source* : [`lib/core_20_sur_20/b7_osm_map.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b7_osm_map.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Tuiles OpenStreetMap** | Couche cartographique OpenStreetMap officielle tuilée via serveur OSM public mondial. | `TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png')` | Lignes 183-186 de `b7_osm_map.dart`. |
| **Centre de la carte** | Coordonnées de Ngaoundéré Centre-ville (`7.32765, 13.58472`), zoom initial `13.5`. | `static const LatLng _centreNgaoundere = LatLng(7.32765, 13.58472);` | Ligne 25 de `b7_osm_map.dart`. |
| **Bannière supérieure** | Affiche le nombre exact de signalements chargés en temps réel : `"Ngaoundéré, Adamaoua (X signalements affichés)"`. | `Positioned(top: 12, ... Container(...))` (lignes 250-275) | Modifier la transparence `alpha: 0.95` ou le texte. |
| **Chip Raccourci Créateur** | Si le créateur a publié un signalement, affiche une pastille blanche avec étoile dorée : `"⭐ Mon signalement : [Titre]"`. Un clic dessus centre instantanément la caméra sur ce point et ouvre sa fiche. | `ActionChip(avatar: Icon(Icons.star, color: Colors.amber), ...)` (lignes 280-305) | Modifier la couleur de fond ou le zoom de centrage (`16.0`). |
| **Marqueurs de Signalements** | Pins circulaires blancs avec icône SVG `AppSvgIcons.location` de couleur selon l'urgence. | Lignes 190-210 de `b7_osm_map.dart` | Modifier la taille des marqueurs standard (`width: 44, height: 44`). |
| **Halo Doré & Étoile (Créateur)** | Si le signalement appartient à l'utilisateur connecté (`sig.userId == currentUserId`), le marqueur est agrandi à 54px et entouré d'un **halo doré scintillant avec une étoile en coin**. | `Container(width: 52, height: 52, decoration: BoxDecoration(border: Border.all(color: Colors.amber[800]!, width: 2.5)...))` | Lignes 212-245 de `b7_osm_map.dart`. |
| **Marqueur Position Réelle** | Cercle bleu pulsant marquant l'emplacement exact de l'utilisateur quand le GPS a été validé. | `if (_userRealTimePosition != null) Marker(point: _userRealTimePosition!, ...)` | Lignes 247-270 de `b7_osm_map.dart`. |
| **Attribution OSM Obligatoire** | Mention légale : `"© OpenStreetMap contributors — Ngaoundéré, Cameroun"`. | `RichAttributionWidget(...)` (lignes 272-277) | Obligation légale licence OpenStreetMap ODbL. |
| **Bouton FAB "Ma Position (GPS Temps Réel)"** | Déclenche le **modal d'autorisation GPS**, acquiert les coordonnées de l'appareil et anime la caméra sur la position réelle. | `FloatingActionButton.extended(icon: AppSvgIcons.gps(...), label: Text('Ma Position (GPS Temps Réel)'))` | Lignes 310-330 de `b7_osm_map.dart`. |
| **Fiche Modale de Détails (BottomSheet)** | S'ouvre au clic sur n'importe quel marqueur. Affiche : icône service, titre, badge *"⭐ Créé par vous en temps réel (Créateur)"*, description, photos, badges urgence & service, coordonnées GPS exactes, et bouton **"Centrer"**. | `_showSignalementDetails(Signalement sig, bool isMySignalement)` (lignes 335-430) | Personnaliser le contenu ou le rayon des coins arrondis (`Radius.circular(16)`). |

---

### 2.7 Écran 3 : Panneau de Démonstration RSI 2 (B4 — 12 Membres en 25 Chrono)
*Fichier source* : [`lib/demo_panel/demo_rsi2_panel.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/demo_panel/demo_rsi2_panel.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Bannière d'en-tête bleue** | Affiche : `"Démo Séance 4 — RSI 2 (12 Membres)"`, sous-titre `"Fonctionnalité B4 : Authentification et Jetons • 25 min chrono"`. | Lignes 115-135 de `demo_rsi2_panel.dart` | Modifier la chaîne de titre. |
| **Badge Statut Utilisateur** | Pastille orange `"MODE VISITEUR"` si déconnecté, ou verte `"CONNECTÉ : <username>"` avec l'identifiant réel. | `Container(decoration: BoxDecoration(color: auth.isAuthenticated ? Colors.green : Colors.orange), ...)` | Lignes 138-155 de `demo_rsi2_panel.dart`. |
| **Sélecteur Horizontal des 12 Membres** | Barre défilante de 12 pastilles numérotées colorées (1 Maryam, 2 Siddick, 3 Edena, 4 Ayouba, 5 Faiza, 6 Julien, 7 Nguetche, 8 Kratos, 9 Moubeke, 10 Sakinatou, 11 Ita, 12 Tres_Simple). | `ListView.builder(scrollDirection: Axis.horizontal, ...)` (lignes 170-220) | Modifier la palette de couleur de chaque membre dans `_memberColors`. |
| **En-tête de l'étape active** | Cadre stylisé indiquant : Numéro de l'étape, Prénom du membre, Dossier exact, Titre technique et Définition métier. | Lignes 230-265 de `demo_rsi2_panel.dart` | Personnaliser le texte de consigne. |
| **Widget Dédié du Membre** | Chaque clic sur un membre charge son propre composant Flutter interactif autonome issu de son sous-dossier `lib/microservices_rsi2_client/<Nom>/`. | `_buildMemberWidget(selectedMember)` (lignes 270-380) | Voir section 3 pour le détail par membre. |

---

### 2.8 Écran 4 : Formulaire de Création de Signalement (B1 Multi-Upload & GPS)
*Fichier source* : [`lib/core_20_sur_20/b1_create_form.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b1_create_form.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Bouton Retour (Flèche gauche)** | Revient à l'écran précédent sans enregistrer. | `AppBar(leading: BackButton())` | Ligne 286 de `b1_create_form.dart`. |
| **Menu Déroulant "Type de signalement"** | 6 catégories normalisées : `voirie`, `securite`, `incendie`, `dechets`, `telecom`, `autre`. Détermine le routage automatique A5 côté backend. | `DropdownButtonFormField<String>(value: _type, ...)` (lignes 300-310) | Ajouter un type dans `static const List<String> _types`. |
| **Champ Texte "Titre *"** | Saisie obligatoire du titre avec validation locale. | `TextFormField(controller: _titreCtrl, validator: (v) => ...)` (lignes 312-320) | Modifier le message d'erreur `'Titre obligatoire'`. |
| **Champ Texte "Description détaillée *"** | Zone multi-lignes (3 lignes) pour détailler l'incident. | `TextFormField(controller: _descCtrl, maxLines: 3, ...)` (lignes 322-330) | Changer le nombre de lignes `maxLines: 4`. |
| **Menu Déroulant "Niveau d'urgence (A4)"** | 3 niveaux : `FAIBLE`, `MOYEN`, `CRITIQUE`. | `DropdownButtonFormField<String>(value: _urgence, ...)` (lignes 332-340) | Ligne 335 de `b1_create_form.dart`. |
| **Bouton "Galerie / Fichiers"** | Ouvre le sélecteur universel de fichiers : sur Android ouvre la galerie photo / explorateur de stockage ; sur le web ouvre l'input HTML5 de fichiers. Supporte la sélection multiple ! | `ElevatedButton.icon(onPressed: _pickMultipleImages, icon: Icon(Icons.photo_library), label: Text('Galerie / Fichiers'))` (lignes 365-385) | Modifier la couleur du bouton ou le texte. |
| **Bouton "Prendre photo"** | Active directement la caméra du smartphone (ou webcam sur navigateur). | `OutlinedButton.icon(onPressed: _takePhotoWithCamera, icon: Icon(Icons.camera_alt), label: Text('Prendre photo'))` (lignes 387-405) | Modifier l'icône caméra. |
| **Vignettes des Photos Sélectionnées** | Affiche les miniatures des photos prêtes à être envoyées, avec badge numéro et croix rouge pour retirer une image avant envoi. | `ListView.separated(scrollDirection: Axis.horizontal, ...)` (lignes 410-445) | Modifier la taille des miniatures (`width: 90, height: 90`). |
| **Lien "Ou ajouter une URL d'image directe..."** | Déplie un champ de saisie d'URL distante pour les tests rapides (support Unsplash, picsum.photos, etc.). | Lignes 450-480 de `b1_create_form.dart` | Option de secours pour les tests automatisés. |
| **Encadré Coordonnées GPS Ngaoundéré** | Affiche la latitude et longitude actuelles, ainsi que l'état d'acquisition : `"Position par défaut : Ngaoundéré Centre"` ou `"Position GPS réelle acquise avec succès"`. | `Card(...)` avec icône `AppSvgIcons.location` (lignes 490-520) | Modifier la couleur de bordure ou les coordonnées par défaut (`7.32765, 13.58472`). |
| **Bouton "Actualiser ma position GPS en temps réel (Modal)"** | Ouvre la boîte de dialogue d'autorisation avant d'interroger la puce GPS du terminal. | `OutlinedButton.icon(onPressed: _requestGpsWithModal, icon: Icon(Icons.my_location), ...)` (lignes 525-545) | Modifier le libellé du bouton. |
| **Bouton "Enregistrer le signalement"** | Vérifie le formulaire, effectue l'upload des photos si nécessaire, appelle `POST /api/signalements` avec le token JWT de l'utilisateur, et **injecte immédiatement le résultat dans `SignalementsProvider`**. | `ElevatedButton.icon(onPressed: _submitSignalement, icon: Icon(Icons.check_circle_outline), ...)` (lignes 550-575) | Modifier la couleur du bouton de soumission. |

---

### 2.9 Boîte de Dialogue Modale d'Autorisation GPS
*Fichier source* : [`lib/core_20_sur_20/b1_create_form.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b1_create_form.dart#L98-L144) et [`lib/core_20_sur_20/b7_osm_map.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b7_osm_map.dart#L68-L115)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Titre "Autorisation GPS"** | Titre de la boîte de dialogue avec icône SVG `AppSvgIcons.gps`. | `title: Row(children: [AppSvgIcons.gps(...), Text('Autorisation GPS')])` | Modifier le texte du titre. |
| **Texte explicatif** | *"L'application souhaite accéder à votre position géographique en temps réel pour géolocaliser précisément votre signalement urbain à Ngaoundéré."* | Lignes 115-118 de `b1_create_form.dart` | Modifier la description pour mentionner un autre quartier. |
| **Bouton "Refuser"** | Ferme le modal sans activer le GPS. La position de repli (Ngaoundéré Centre `7.32765, 13.58472`) est conservée sans crash. | `TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Refuser'))` | Ligne 120 de `b1_create_form.dart`. |
| **Bouton "Autoriser l'accès"** | Ferme le modal et lance la requête de localisation haute précision (`LocationAccuracy.high`). | `ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Autoriser l\'accès'))` | Ligne 124 de `b1_create_form.dart`. |

---

### 2.10 Écran 5 : Écran de Connexion (UI Login — Siddick)
*Fichier source* : [`lib/microservices_rsi2_client/Siddick/login_screen.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Icône centrale Avatar** | Grand cercle bleu avec silhouette utilisateur (`Icons.account_circle`, taille 72). | Ligne 88 de `login_screen.dart` | Remplacer l'icône ou la taille. |
| **Titre "Authentification RSI 2"** | Titre en gras taille 22. | Ligne 91 de `login_screen.dart` | Modifier la chaîne. |
| **Sous-titre explicatif** | *"Connectez-vous pour pouvoir créer un signalement"* | Lignes 96-100 de `login_screen.dart` | Ligne de texte personnalisable. |
| **Champ "Identifiant"** | Champ avec icône `Icons.person`, pré-rempli avec `demo` pour accélérer la démo. | `TextFormField(controller: _usernameCtrl, decoration: ...)` (lignes 103-110) | Modifier la valeur par défaut à la ligne 19. |
| **Champ "Mot de passe" avec œil** | Champ masqué par défaut, bascule visible/masqué via le bouton œil (`_obscurePassword`). | `TextFormField(controller: _passwordCtrl, obscureText: _obscurePassword, ...)` (lignes 113-125) | Ligne 121 de `login_screen.dart`. |
| **Boîte d'erreur rouge** | S'affiche uniquement si la validation locale ou le backend rejette la tentative. | `if (_errorMessage != null) Container(...)` (lignes 128-148) | Modifier la couleur de fond `Colors.red[50]`. |
| **Bouton "Se connecter"** | Déclenche `_submit()` : validation Edena $\rightarrow$ appel réseau Ayouba $\rightarrow$ mise en session Nguetche. Affiche un `CircularProgressIndicator` pendant l'attente. | `ElevatedButton.icon(onPressed: _submit, icon: Icon(Icons.login), ...)` (lignes 155-164) | Modifier la couleur ou le texte du bouton. |
| **Lien "Pas de compte ? S'inscrire"** | Redirige vers `RegisterScreen` pour créer un nouveau citoyen. | `Row(children: [Text('Pas de compte ?'), TextButton('S\'inscrire')])` (lignes 166-188) | Ligne 170 de `login_screen.dart`. |
| **Bannière compte test** | Encadré bleu pastel : *"Compte de test officiel : demo / password123"*. | Lignes 190-202 de `login_screen.dart` | Modifier les identifiants affichés. |

---

### 2.11 Écran 6 : Écran d'Inscription (Register — Nouveau Compte)
*Fichier source* : [`lib/microservices_rsi2_client/Siddick/register_screen.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Siddick/register_screen.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Icône Inscription** | Silhouette avec signe plus (`Icons.person_add_alt_1_outlined`, taille 72). | Ligne 115 de `register_screen.dart` | Remplacer par une autre icône. |
| **Titre "Créer un compte RSI 2"** | Titre en gras taille 22. | Ligne 121 de `register_screen.dart` | Modifier le titre. |
| **Champ "Identifiant"** | Nom d'utilisateur souhaité (minimum 3 caractères, pas d'espaces). | `TextFormField(controller: _usernameCtrl, ...)` (lignes 134-144) | Modifier le placeholder `'Ex: ousmanou, aissatou...'`. |
| **Champ "Mot de passe"** | Minimum 6 caractères avec œil de masquage. | `TextFormField(controller: _passwordCtrl, obscureText: _obscurePassword, ...)` (lignes 146-160) | Ligne 150 de `register_screen.dart`. |
| **Champ "Confirmer le mot de passe"** | Vérifie la concordance parfaite avec le premier mot de passe. | `TextFormField(controller: _confirmPasswordCtrl, obscureText: _obscureConfirm, ...)` (lignes 162-176) | Ligne 165 de `register_screen.dart`. |
| **Boîte d'erreur rouge** | Affiche les erreurs de validation ou de conflit (ex: *"Les mots de passe ne correspondent pas"* ou *"Cet identifiant est déjà utilisé"*). | Lignes 178-198 de `register_screen.dart` | Modifier le style du message d'erreur. |
| **Bouton "Créer mon compte"** | Envoie la requête `POST /auth/register`. En cas de succès (201), connecte automatiquement l'utilisateur et affiche un SnackBar vert de bienvenue. | `ElevatedButton.icon(onPressed: _submitRegister, icon: Icon(Icons.how_to_reg_outlined), ...)` (lignes 200-218) | Ligne 205 de `register_screen.dart`. |
| **Lien "Déjà un compte ? Se connecter"** | Revient à l'écran de connexion précédent via `Navigator.pop(context)`. | Lignes 220-238 de `register_screen.dart` | Modifier le texte ou la couleur du lien. |

---

### 2.12 Boîte de Dialogue de Synchronisation Hors-Ligne (B8)
*Fichier source* : [`lib/core_20_sur_20/b8_offline_queue.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b8_offline_queue.dart)

| Élément Visuel | Description & Rôle | Propriété / Ligne de Code | Comment le modifier en direct |
|---|---|---|---|
| **Titre "File d'attente hors-ligne (B8)"** | En-tête avec icône SVG `AppSvgIcons.sync`. | Ligne 115 de `b8_offline_queue.dart` | Modifier le titre. |
| **Liste des requêtes en attente** | Affiche les signalements enregistrés dans SQLite local pendant une coupure réseau. | Lignes 130-175 de `b8_offline_queue.dart` | Modifier le rendu de la liste. |
| **Bouton "Synchroniser maintenant"** | Dépile la file locale et envoie les requêtes une par une vers le serveur dès que le réseau revient. | `ElevatedButton.icon(onPressed: _syncNow, ...)` (lignes 180-205) | Modifier la couleur du bouton. |

---

## 3. Dossier Individuel Exhaustif des 12 Membres

Chaque membre dispose de son propre dossier de code backend, son propre module Flutter, son propre temps de parole et sa manipulation de démo. En cas d'absence d'un membre ou de question ciblée du professeur, tout est consigné ci-après.

---

### Membre 1 : MARYAM — Contrôle d'Accès Mode Visiteur
- **Rôle technique** : Permettre la consultation libre (lecture seule) de la liste et de la carte sans compte, mais interdire strictement la création de signalement tant que l'utilisateur n'est pas authentifié.
- **Dossier Backend** : [`backend_api/microservices_rsi2/01_Maryam/access_controller.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/01_Maryam/access_controller.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Maryam/visitor_guard.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Maryam/visitor_guard.dart)

#### Analyse du Code
Dans `visitor_guard.dart` :
```dart
// Lignes 28-35 : Le VisitorGuard écoute le provider de session
if (auth.isAuthenticated) {
  return protectedChild; // Accès autorisé à l'écran de création
}
return Center(child: Card(...)); // Écran de blocage avec cadenas et bouton de connexion
```
Dans `main_server.py` : la route `GET /api/signalements` est publique (accessible sans header Authorization), alors que `POST /api/signalements` est décorée par `@require_auth`.

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je suis Maryam, en charge de la première étape du cycle B4 : le contrôle d'accès en mode visiteur. Notre architecture respecte le principe du moindre privilège : un citoyen arrivant pour la première fois à Ngaoundéré peut librement consulter la liste des incidents ainsi que la carte OpenStreetMap sans avoir besoin de créer un compte. En revanche, dès qu'il souhaite agir sur la ville en créant un signalement, le composant VisitorGuard intercepte son action côté client, et le serveur refuse toute écriture non signée. Cela protège la plateforme contre le spam tout en favorisant la transparence de l'information publique. »*

#### Manipulation Démo (50 secondes)
1. Être déconnecté (pastille orange "MODE VISITEUR" visible).
2. Parcourir la liste et zoomer sur la carte de Ngaoundéré : prouver que la lecture fonctionne.
3. Cliquer sur le gros bouton bleu `+ Créer un signalement` : montrer que l'application bloque l'accès et ouvre immédiatement l'écran de connexion avec le message d'avertissement.

#### Questions Pièges du Professeur & Réponses
- *Q : « Où se trouve le code qui redirige le visiteur vers la connexion ? »*  
  $\rightarrow$ **R** : Dans [`lib/microservices_rsi2_client/Maryam/visitor_guard.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Maryam/visitor_guard.dart#L20-L25), méthode statique `VisitorGuard.navigateToLogin(context)`.
- *Q : « Si un hacker contourne votre écran Flutter et envoie un curl POST direct, que se passe-t-il ? »*  
  $\rightarrow$ **R** : Le backend bloque immédiatement la requête avec un code HTTP 401 Unauthorized car le middleware `@require_auth` dans `main_server.py` exige un jeton JWT valide.

---

### Membre 2 : SIDDICK — Interface de Connexion & Inscription
- **Rôle technique** : Concevoir les écrans d'authentification (champs identifiant/mot de passe, masquage par œil, indicateur de chargement et passerelle vers l'inscription citoyenne).
- **Dossier Backend** : [`backend_api/microservices_rsi2/02_Siddick/login_form_validator.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/02_Siddick/login_form_validator.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart) et [`register_screen.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Siddick/register_screen.dart)

#### Analyse du Code
Dans `login_screen.dart` :
```dart
// Ligne 115 : Masquage dynamique du mot de passe
obscureText: _obscurePassword,
suffixIcon: IconButton(
  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
)
```
Dans `register_screen.dart` : trois champs avec validation locale croisée et auto-connexion au retour du serveur.

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je m'appelle Siddick et j'ai réalisé l'interface utilisateur d'authentification. Mon rôle est d'offrir une expérience utilisateur fluide et sécurisée. L'écran de connexion intègre le masquage interactif du mot de passe pour protéger la saisie contre les regards indiscrets, ainsi qu'un spinner de chargement qui empêche les doubles soumissions réseau. Si le citoyen ne possède pas encore de compte, un clic sur 'S'inscrire' ouvre l'écran d'enregistrement dédié avec confirmation de mot de passe. L'ensemble est développé sans aucun émoji, avec des icônes vectorielles standardisées. »*

#### Manipulation Démo (50 secondes)
1. Afficher l'écran de connexion.
2. Cliquer sur l'icône de l'œil pour afficher/masquer le mot de passe en clair (`password123`).
3. Cliquer sur "Pas de compte ? S'inscrire" : montrer l'ouverture fluide de `RegisterScreen`.

#### Questions Pièges du Professeur & Réponses
- *Q : « Comment empêchez-vous l'utilisateur de cliquer 10 fois sur 'Se connecter' pendant la requête ? »*  
  $\rightarrow$ **R** : La variable booléenne `_isLoading` bascule à `true` dès le clic (ligne 40 de `login_screen.dart`). Le bouton est alors remplacé par un `CircularProgressIndicator`, ce qui désactive tout événement de clic supplémentaire.
- *Q : « Changez la couleur du bouton de connexion en violet. »*  
  $\rightarrow$ **R** : Ligne 160 de `login_screen.dart`, remplacer `backgroundColor: const Color(0xFF1976D2)` par `Colors.deepPurple`.

---

### Membre 3 : EDENA — Validation Locale des Identifiants
- **Rôle technique** : Filtrer les saisies côté client avant tout envoi réseau afin d'économiser la bande passante et éviter les requêtes inutiles.
- **Dossier Backend** : [`backend_api/microservices_rsi2/03_Edena/client_validation_rule.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/03_Edena/client_validation_rule.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Edena/client_validator.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Edena/client_validator.dart)

#### Analyse du Code
Dans `client_validator.dart` :
```dart
// Lignes 12-30 : Règles strictes
if (username.isEmpty) return ValidationResult(isValid: false, error: 'Identifiant obligatoire');
if (username.length < 3) return ValidationResult(isValid: false, error: 'Identifiant trop court (min. 3 caractères)');
if (!RegExp(r'^[a-zA-Z0-9_\.-]+$').hasMatch(username)) return ValidationResult(isValid: false, error: 'Caractères non autorisés');
if (password.length < 6) return ValidationResult(isValid: false, error: 'Mot de passe trop court (min. 6 caractères)');
// Validation inscription (lignes 33-42) : vérifie password == confirmPassword
```

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je suis Edena, responsable du microservice de validation locale. Dans les réseaux mobiles où la connectivité peut être instable comme dans certaines zones de Ngaoundéré, envoyer une requête HTTP pour un simple champ vide est une mauvaise pratique. Mon module vérifie immédiatement en local que l'identifiant comporte au moins 3 caractères alphanumériques et que le mot de passe atteint au minimum 6 caractères. Pour l'inscription, je vérifie également la stricte égalité entre le mot de passe et sa confirmation. Si une règle est enfreinte, le flux est stoppé net sans aucune consommation réseau. »*

#### Manipulation Démo (50 secondes)
1. Vider le champ identifiant et cliquer sur "Se connecter" : montrer l'erreur instantanée *"Identifiant obligatoire"*.
2. Taper un identifiant de 2 lettres (ex: `ab`) : montrer *"Identifiant trop court (min. 3 caractères)"*.
3. Ouvrir l'inscription, taper deux mots de passe différents : montrer *"Les mots de passe ne correspondent pas"*.
4. Inspecter l'onglet réseau (DevTools) : prouver qu'**aucune requête HTTP** n'a été émise.

#### Questions Pièges du Professeur & Réponses
- *Q : « Pourquoi faire une validation côté client si le serveur valide déjà ? »*  
  $\rightarrow$ **R** : La validation client améliore l'expérience utilisateur par un retour visuel instantané (0 ms de latence) et décharge le serveur d'appels réseau inutiles. Cependant, le serveur réapplique toujours ses propres contrôles par sécurité.
- *Q : « Passez la longueur minimale du mot de passe à 8 caractères. »*  
  $\rightarrow$ **R** : Ligne 26 de `client_validator.dart`, changer `if (password.length < 6)` en `if (password.length < 8)`.

---

### Membre 4 : AYOUBA — Microservice d'Authentification Réseau
- **Rôle technique** : Assurer la communication HTTP sécurisée (`POST /auth/login`, `POST /auth/register`, `POST /auth/logout`) et vérifier les codes retour HTTP.
- **Dossier Backend** : [`backend_api/microservices_rsi2/04_Ayouba/auth_verifier.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/04_Ayouba/auth_verifier.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Ayouba/auth_http_client.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Ayouba/auth_http_client.dart)

#### Analyse du Code
Dans `auth_http_client.dart` :
```dart
// Lignes 32-55 : Appel réseau typé avec timeout de 8 secondes
final response = await http.post(
  Uri.parse('$baseUrl/auth/login'),
  headers: {'Content-Type': 'application/json'},
  body: jsonEncode({'username': username, 'password': password}),
).timeout(const Duration(seconds: 8));
```
Côté backend dans `main_server.py` : recherche de l'utilisateur par hash SHA-256 et retour `401 Unauthorized` si mot de passe erroné.

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je m'appelle Ayouba et j'assure la couche de transport réseau pour l'authentification. Lorsque les données sont validées localement, mon client HTTP sérialise les identifiants au format JSON et effectue une requête POST sécurisée vers le point d'accès du serveur. Je gère les en-têtes HTTP 'Content-Type: application/json', un timeout strict de 8 secondes pour parer aux pertes de connexion, et je désérialise la réponse. Si les identifiants sont erronés, le backend retourne un code 401 ; si l'utilisateur existe déjà à l'inscription, un code 409 ; et si tout est valide, un code 200 contenant le jeton d'accès. »*

#### Manipulation Démo (50 secondes)
1. Tenter une connexion avec `demo` et un mauvais mot de passe (`mauvais123`).
2. Montrer le retour immédiat du message d'erreur : *"Identifiant ou mot de passe incorrect"*.
3. Entrer le bon mot de passe (`password123`) et valider : montrer le code 200 OK reçu dans les logs.

#### Questions Pièges du Professeur & Réponses
- *Q : « Pourquoi utilisez-vous POST au lieu de GET pour la connexion ? »*  
  $\rightarrow$ **R** : Avec GET, les identifiants transiteraient dans l'URL (query parameters), ce qui les exposerait dans l'historique du navigateur, les logs des serveurs proxy et les caches réseau. Avec POST, ils voyagent dans le corps de la requête chiffrée HTTPS.
- *Q : « Que se passe-t-il si le serveur met 15 secondes à répondre ? »*  
  $\rightarrow$ **R** : La directive `.timeout(const Duration(seconds: 8))` (ligne 38 de `auth_http_client.dart`) interrompt la requête et retourne une erreur propre à l'utilisateur sans geler l'interface.

---

### Membre 5 : FAIZA — Émission et Signature du Jeton d'Accès (JWT Issuer)
- **Rôle technique** : Construire, structurer et signer cryptographiquement le jeton JWT côté backend, puis inspecter ses composants (Header, Payload, Signature).
- **Dossier Backend** : [`backend_api/microservices_rsi2/05_Faiza/token_issuer.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/05_Faiza/token_issuer.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Faiza/token_inspector.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Faiza/token_inspector.dart)

#### Analyse du Code
Dans `main_server.py` :
```python
# Lignes 134-142 : Génération cryptographique
def generate_token(user_id, username):
    jti = str(uuid.uuid4())
    payload = {
        "sub": user_id, "username": username, "jti": jti,
        "iat": datetime.datetime.now(datetime.timezone.utc),
        "exp": datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=1)
    }
    return jwt.encode(payload, SECRET_KEY, algorithm="HS256"), jti
```
Dans `token_inspector.dart` : décodage Base64URL sans clé secrète côté client pour afficher le JSON en clair.

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je suis Faiza, responsable de l'émission et de la structure du jeton d'accès. Dès que le backend vérifie l'exactitude des identifiants, mon microservice forge un jeton JWT au standard RFC 7519 signé avec l'algorithme HMAC-SHA256. Le jeton se compose de trois segments séparés par des points : le Header spécifiant l'algorithme, le Payload contenant les revendications utiles (l'identifiant sujet 'sub', le pseudonyme, la date d'émission 'iat' et un identifiant unique 'jti'), et la Signature calculée à l'aide d'une clé secrète serveur. L'inspecteur côté mobile permet de décoder ce jeton pour visualiser sa charge utile sans compromettre la clé secrète. »*

#### Manipulation Démo (50 secondes)
1. Dans le panneau "Démo RSI 2", sélectionner l'étape 5 (Faiza).
2. Cliquer sur "Inspecter le Jeton d'Accès" : montrer le jeton brut découpé en 3 couleurs (Rouge = Header, Bleu = Payload, Vert = Signature).
3. Montrer les champs décodés : `sub: demo-user-id-001`, `username: demo`, `jti`.

#### Questions Pièges du Professeur & Réponses
- *Q : « Pourquoi utilisez-vous HS256 plutôt que RS256 ? »*  
  $\rightarrow$ **R** : HS256 utilise une clé symétrique partagée, ce qui est extrêmement performant et idéal pour une architecture où le même backend émet et valide les jetons. RS256 (asymétrique clé publique/privée) serait requis si plusieurs microservices distincts devaient valider le jeton sans avoir le droit de l'émettre.
- *Q : « Le payload d'un JWT est-il chiffré ? »*  
  $\rightarrow$ **R** : Non, il est simplement encodé en Base64URL. N'importe qui peut le lire. C'est pourquoi nous n'y mettons jamais de données secrètes (comme les mots de passe), mais uniquement des identifiants non confidentiels. Seule son intégrité est garantie par la signature.

---

### Membre 6 : JULIEN — Gestion de la Durée de Validité (TTL & Expiration)
- **Rôle technique** : Définir la durée de vie du jeton (TTL), calculer dynamiquement le temps restant et anticiper l'expiration.
- **Dossier Backend** : [`backend_api/microservices_rsi2/06_Julien/token_ttl_manager.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/06_Julien/token_ttl_manager.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Julien/token_countdown.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Julien/token_countdown.dart)

#### Analyse du Code
Dans `token_countdown.dart` :
```dart
// Lignes 20-40 : Timer périodique de 1 seconde
Timer.periodic(const Duration(seconds: 1), (timer) {
  final remaining = _expirationDate.difference(DateTime.now()).inSeconds;
  if (remaining <= 0) {
    setState(() => _isExpired = true);
    timer.cancel();
  } else {
    setState(() => _remainingSeconds = remaining);
  }
});
```
Dans `main_server.py` : `exp: utcnow + timedelta(hours=1)`. La bibliothèque PyJWT vérifie automatiquement `ExpiredSignatureError` à chaque requête.

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je m'appelle Julien et je pilote la gestion du cycle de vie et de la durée de validité du jeton. Un jeton sans expiration constituerait une faille majeure de sécurité : en cas d'interception, un attaquant conserverait un accès perpétuel. Côté backend, nous attribuons à chaque jeton une durée de validité de 3600 secondes, soit 1 heure. Côté mobile, mon composant TokenCountdown initialise un compte à rebours réactif basé sur le claim 'exp'. L'utilisateur visualise en temps réel les minutes et secondes restantes. Dès que le compte atteint zéro, le jeton est marqué comme expiré et toute requête est bloquée. »*

#### Manipulation Démo (50 secondes)
1. Sélectionner l'étape 6 (Julien) dans le panneau Démo RSI 2.
2. Montrer le compte à rebours qui s'égrène en direct seconde par seconde (ex: `59 min 42 s restantes`).
3. Montrer la jauge de progression circulaire et la date d'expiration exacte calculée en heure locale.

#### Questions Pièges du Professeur & Réponses
- *Q : « Comment le serveur sait-il que le jeton a expiré ? »*  
  $\rightarrow$ **R** : Lors de l'appel à `jwt.decode()`, la bibliothèque compare le timestamp `exp` du payload avec l'heure UTC actuelle du serveur (`utcnow()`). Si l'heure actuelle est supérieure à `exp`, elle lève l'exception `jwt.ExpiredSignatureError` qui retourne un code HTTP 401.
- *Q : « Changez la durée du jeton à 15 minutes. »*  
  $\rightarrow$ **R** : Ligne 139 de `backend_api/main_server.py`, remplacer `datetime.timedelta(hours=1)` par `datetime.timedelta(minutes=15)`.

---

### Membre 7 : NGUETCHE — Réception & Session en RAM (Provider)
- **Rôle technique** : Réceptionner le payload JSON du backend dans Flutter et maintenir l'état « Connecté » en mémoire vive (RAM) via Provider, conformément au périmètre strict de RSI 2 (sans toucher au stockage sécurisé persistant réservé au groupe RSI 3).
- **Dossier Backend** : [`backend_api/microservices_rsi2/07_Nguetche/token_session_receiver.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/07_Nguetche/token_session_receiver.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Nguetche/auth_session_provider.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Nguetche/auth_session_provider.dart)

#### Analyse du Code
Dans `auth_session_provider.dart` :
```dart
// Lignes 15-45 : State Management pur RAM
class AuthSessionProvider extends ChangeNotifier {
  String? _token;
  String? _username;
  String? _userId;

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  void storeToken({required String token, required String username, String? userId, ...}) {
    _token = token;
    _username = username;
    _userId = userId;
    notifyListeners(); // Notifie instantanément toute l'interface Flutter
  }
}
```

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je suis Nguetche, en charge de la gestion de session en mémoire vive. Selon le cahier des charges officiel de la séance 4, le stockage persistant sur disque est réservé au groupe RSI 3. Notre rôle dans RSI 2 est d'assurer une session volatile ultra-rapide en mémoire vive. J'ai donc conçu un 'AuthSessionProvider' basé sur le pattern Provider de Flutter. Dès réception du jeton, mon module extrait le token, le nom d'utilisateur et l'ID utilisateur, puis déclenche 'notifyListeners()'. Instantanément, toute l'application réagit : la bannière visiteur disparaît, l'avatar affiche le nom du citoyen, et les formulaires sont déverrouillés. »*

#### Manipulation Démo (50 secondes)
1. Sélectionner l'étape 7 (Nguetche) dans le panneau Démo RSI 2.
2. Montrer l'état de la mémoire : `Session active : true`, `Identifiant : demo`, `User ID : demo-user-id-001`.
3. Montrer que l'AppBar affiche immédiatement le nom de l'utilisateur en haut à droite sans aucun rechargement d'écran.

#### Questions Pièges du Professeur & Réponses
- *Q : « Que se passe-t-il si l'utilisateur ferme complètement l'application ? »*  
  $\rightarrow$ **R** : La session étant maintenue en RAM dans notre périmètre RSI 2, le redémarrage remet l'application en mode visiteur. C'est le comportement attendu et exigé pour notre groupe, la persistance sécurisée sur disque (Keystore / SharedPreferences) étant le sujet attribué à RSI 3.
- *Q : « Comment un widget Flutter est-il informé que l'utilisateur s'est connecté ? »*  
  $\rightarrow$ **R** : Grâce au widget `Consumer<AuthSessionProvider>` ou `context.watch<AuthSessionProvider>()` qui reconstruit automatiquement le widget dès que `notifyListeners()` est invoqué (ligne 42 de `auth_session_provider.dart`).

---

### Membre 8 : KRATOS — Injection de l'En-tête HTTP Authorization
- **Rôle technique** : Construire l'intercepteur HTTP client qui greffe automatiquement le jeton au standard RFC 6750 (`Authorization: Bearer <token>`) sur toute requête protégée.
- **Dossier Backend** : [`backend_api/microservices_rsi2/08_Kratos/auth_header_injector.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/08_Kratos/auth_header_injector.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Kratos/auth_interceptor.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Kratos/auth_interceptor.dart)

#### Analyse du Code
Dans `auth_interceptor.dart` :
```dart
// Lignes 18-35 : Construction automatique des en-têtes
class AuthInterceptor {
  static Map<String, String> buildHeaders(String token, {Map<String, String>? additionalHeaders}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token', // Standard OAuth 2.0 / JWT RFC 6750
    };
    if (additionalHeaders != null) headers.addAll(additionalHeaders);
    return headers;
  }
}
```

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je m'appelle Kratos et j'ai conçu l'intercepteur d'en-tête Authorization. Une fois le jeton stocké en mémoire, les requêtes vers les endpoints sécurisés doivent prouver l'identité du client. Mon intercepteur encapsule les appels HTTP pour y injecter automatiquement l'en-tête standard 'Authorization: Bearer' suivi du jeton JWT, complété par les en-têtes 'Content-Type' et 'Accept'. Aucun développeur de l'équipe n'a besoin de concaténer manuellement les chaînes : la classe 'AuthInterceptor' garantit la conformité stricte au standard OAuth2 et élimine les risques d'oubli d'en-tête. »*

#### Manipulation Démo (50 secondes)
1. Sélectionner l'étape 8 (Kratos) dans le panneau Démo RSI 2.
2. Cliquer sur "Générer et inspecter l'en-tête".
3. Visualiser la chaîne brute générée : `Authorization: Bearer eyJhbGciOi...` et vérifier la conformité RFC 6750.

#### Questions Pièges du Professeur & Réponses
- *Q : « Pourquoi le mot 'Bearer' précède-t-il le jeton ? »*  
  $\rightarrow$ **R** : 'Bearer' signifie 'porteur' en anglais (RFC 6750). Ce schéma d'authentification indique au serveur que la simple possession (le portage) de ce jeton suffit à prouver l'autorisation, sans avoir besoin de transmettre à nouveau le mot de passe.
- *Q : « Que se passe-t-il si vous mettez un 'b' minuscule à 'bearer' ? »*  
  $\rightarrow$ **R** : La plupart des parseurs stricts comme le nôtre (ligne 199 de `main_server.py`) vérifient `if not auth.startswith("Bearer "):` avec un 'B' majuscule. Mettre une minuscule rejetterait la requête avec un 401 Unauthorized.

---

### Membre 9 : MOUBEKE — Envoi de la Requête Protégée Client (Création B1)
- **Rôle technique** : Assembler les données métier du signalement B1 (titre, description, multi-photos, GPS Ngaoundéré, urgence A4) et émettre la requête HTTPS protégée avec le jeton injecté.
- **Dossier Backend** : [`backend_api/microservices_rsi2/09_Moubeke/protected_request_client.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/09_Moubeke/protected_request_client.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Moubeke/protected_signalement_sender.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Moubeke/protected_signalement_sender.dart)

#### Analyse du Code
Dans `protected_signalement_sender.dart` et `b1_create_form.dart` :
```dart
// Lignes 245-275 de b1_create_form.dart : Envoi complet
final body = {
  'type': _type,
  'titre': _titreCtrl.text.trim(),
  'description': _descCtrl.text.trim(),
  'photos': finalUploadedPhotoUrls, // Multi-photos JSON
  'latitude': _lat,
  'longitude': _lng,
  'urgence': _urgence,
};
final response = await client.post('/api/signalements', body); // Headers avec Bearer token
// Ajout réactif immédiat sans rechargement
context.read<SignalementsProvider>().addCreatedSignalement(created);
```

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je suis Moubeke et je gère l'émission des requêtes métier protégées pour la création de signalements B1. Mon rôle est de rassembler l'intégralité des données saisies : le type d'incident, le titre, la description, les photos sélectionnées, le niveau d'urgence A4 et les coordonnées géographiques réelles de Ngaoundéré acquises après accord du modal GPS. J'utilise l'intercepteur de Kratos pour expédier cette charge utile au serveur sous le jeton d'accès actif. Dès réception du code 201 Created, j'injecte directement l'objet créé dans le Provider partagé pour que l'incident apparaisse en temps réel sur la liste et sur la carte. »*

#### Manipulation Démo (50 secondes)
1. Ouvrir le formulaire de création B1.
2. Saisir : *"Câble électrique à terre quartier Bamyanga"*.
3. Valider le modal GPS Ngaoundéré et cliquer sur "Enregistrer le signalement".
4. Montrer le message vert de succès (201 Created) et l'apparition immédiate en tête de liste et sur la carte.

#### Questions Pièges du Professeur & Réponses
- *Q : « Comment transmettez-vous plusieurs photos dans un corps JSON ? »*  
  $\rightarrow$ **R** : Soit les photos sont préalablement téléversées via `/api/upload` et nous transmettons un tableau d'URLs JSON (`photos: ["url1", "url2"]`), soit elles sont encodées en chaînes Base64 dans ce même tableau. Le backend désérialise ce tableau et le stocke dans la colonne SQLite `photos`.
- *Q : « Que se passe-t-il si l'envoi réussit côté serveur mais que le téléphone perd le réseau juste avant de recevoir la réponse ? »*  
  $\rightarrow$ **R** : Si la requête échoue ou timeout, le composant `OfflineQueue` (B8) prend le relais et stocke le signalement dans la base SQLite locale pour retransmission ultérieure.

---

### Membre 10 : SAKINATOU — Gardien Backend des Requêtes (Auth Middleware)
- **Rôle technique** : Intercepter chaque requête HTTP entrante côté serveur, contrôler la présence de l'en-tête Authorization, vérifier la signature cryptographique du jeton, vérifier qu'il n'est pas révoqué, et injecter `request.user_id`.
- **Dossier Backend** : [`backend_api/microservices_rsi2/10_Sakinatou/auth_middleware.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/10_Sakinatou/auth_middleware.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Sakinatou/response_handler.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Sakinatou/response_handler.dart)

#### Analyse du Code
Dans `main_server.py` :
```python
# Lignes 194-213 : Décorateur Python require_auth
def require_auth(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        auth = request.headers.get("Authorization", "")
        if not auth.startswith("Bearer "):
            return jsonify({"error": "Token manquant"}), 401
        token = auth[7:].strip()
        try:
            payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
            if is_token_revoked(payload["jti"]):
                return jsonify({"error": "Token révoqué"}), 401
            request.user_id = payload["sub"]
            request.username = payload["username"]
        except jwt.ExpiredSignatureError:
            return jsonify({"error": "Token expiré"}), 401
        except jwt.InvalidTokenError:
            return jsonify({"error": "Token invalide"}), 401
        return f(*args, **kwargs)
    return decorated
```

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je m'appelle Sakinatou, gardienne de la sécurité backend. Tout ce qui arrive sur le serveur passe sous mon contrôle grâce au décorateur Python 'require_auth'. Mon rôle est d'analyser l'en-tête Authorization. Si l'en-tête est manquant, je rejette avec un code 401 'Token manquant'. S'il est présent, je décode le jeton avec la clé secrète pour vérifier qu'aucune donnée n'a été falsifiée. Je consulte ensuite la table 'revoked_tokens' : si le jeton a été révoqué par une déconnexion, je bloque avec 401 'Token révoqué'. Ce n'est que si tous ces feux sont verts que j'attache l'identifiant du citoyen à la requête et que j'autorise l'exécution. »*

#### Manipulation Démo (50 secondes)
1. Sélectionner l'étape 10 (Sakinatou) dans le panneau Démo RSI 2.
2. Cliquer sur "Tester requête SANS jeton" : montrer le rejet immédiat **`401 Token manquant`**.
3. Cliquer sur "Tester requête AVEC jeton falsifié" : montrer le rejet **`401 Token invalide`**.
4. Cliquer sur "Tester requête AVEC jeton officiel" : montrer le succès **`200 OK`**.

#### Questions Pièges du Professeur & Réponses
- *Q : « Comment empêchez-vous une attaque par rejeu d'un jeton déconnecté ? »*  
  $\rightarrow$ **R** : Chaque jeton possède un UUID unique appelé `jti` (JWT ID). Lors de la déconnexion, ce `jti` est immédiatement enregistré dans la table SQLite `revoked_tokens`. À chaque requête, mon middleware vérifie `if is_token_revoked(payload["jti"]): return 401`. Même si le jeton n'a pas encore atteint sa date d'expiration, il est définitivement neutralisé.
- *Q : « Où se trouve le code qui refuse la suppression si on n'est pas le créateur ? »*  
  $\rightarrow$ **R** : Dans `main_server.py` lignes 430-435. Une fois que mon middleware a validé `request.user_id`, la fonction compare `creator_id != request.user_id` et renvoie une erreur 403 Forbidden.

---

### Membre 11 : ITA — Microservice de Déconnexion & Révocation (`POST /auth/logout`)
- **Rôle technique** : Gérer le cycle de déconnexion complet : appel réseau au serveur pour invalider le JTI, vidage de la session locale en RAM, et basculement immédiat de l'interface vers le mode visiteur.
- **Dossier Backend** : [`backend_api/microservices_rsi2/11_Ita/logout_service.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/11_Ita/logout_service.py)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Ita/logout_button.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Ita/logout_button.dart)

#### Analyse du Code
Dans `main_server.py` :
```python
# Lignes 271-284 : Route logout
@app.route("/auth/logout", methods=["POST"])
@require_auth
def logout():
    auth = request.headers.get("Authorization", "")[7:].strip()
    payload = jwt.decode(auth, SECRET_KEY, algorithms=["HS256"])
    jti = payload["jti"]
    c.execute("INSERT OR IGNORE INTO revoked_tokens(jti,revoked_at) VALUES(?,?)",
              (jti, datetime.datetime.now(datetime.timezone.utc).isoformat()))
    conn.commit()
    return jsonify({"message": "Déconnexion réussie, token révoqué"}), 200
```
Dans `auth_session_provider.dart` : méthode `logout()` qui remet `_token = null` et notifie les listeners.

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je m'appelle Ita et je gère la déconnexion et la révocation des jetons. Se déconnecter ne doit pas se limiter à effacer une variable sur le téléphone : si le jeton reste valide sur le serveur, il s'agit d'une faille de sécurité. Mon microservice émet un appel POST vers '/auth/logout' en transmettant le jeton d'accès. Le backend extrait l'identifiant unique 'jti' du payload et l'inscrit dans la table des jetons révoqués. Ensuite, côté mobile, ma méthode 'clearSession()' efface le token de la mémoire vive. L'utilisateur repasse immédiatement en mode visiteur avec confirmation visuelle. »*

#### Manipulation Démo (50 secondes)
1. Cliquer sur le bouton rouge de déconnexion dans le menu Android ou dans l'étape 11.
2. Montrer la notification verte : *"Déconnexion réussie. Jeton révoqué côté serveur."*
3. Montrer que l'AppBar affiche à nouveau le bouton "Se connecter" et que le drawer bascule sur "Mode Visiteur".

#### Questions Pièges du Professeur & Réponses
- *Q : « Que se passe-t-il si la requête de déconnexion échoue par manque de réseau ? »*  
  $\rightarrow$ **R** : Dans `auth_http_client.dart` (lignes 82-84), un bloc `try/catch` garantit que même si le réseau est coupé, la session locale en RAM est immédiatement effacée côté mobile pour protéger l'utilisateur sur son appareil.
- *Q : « Pourquoi ne pas simplement supprimer le token côté mobile sans appeler le serveur ? »*  
  $\rightarrow$ **R** : Parce que si quelqu'un a copié le token avant la déconnexion, il pourrait continuer à envoyer des requêtes API jusqu'à la fin de l'heure de validité. L'appel au serveur et l'insertion dans `revoked_tokens` garantit que le jeton est immédiatement invalidé partout.

---

### Membre 12 : TRES_SIMPLE — Blocage Post-Déconnexion, Schéma & Synthèse
- **Rôle technique** : Démontrer la preuve irréfutable de sécurité (refus d'accès 401 après déconnexion), consolider la fiche livrable synthétique d'une page et présenter la conclusion générale de l'architecture.
- **Dossier Backend** : [`backend_api/microservices_rsi2/12_Tres_Simple/post_logout_blocker.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/12_Tres_Simple/post_logout_blocker.py)
- **Fiche d'une page (Document 1)** : [`backend_api/microservices_rsi2/12_Tres_Simple/FICHE_LIVRABLE_B4_RSI2.md`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/12_Tres_Simple/FICHE_LIVRABLE_B4_RSI2.md)
- **Dossier Client Flutter** : [`mobile_app_flutter/lib/microservices_rsi2_client/Tres_Simple/post_logout_test.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Tres_Simple/post_logout_test.dart)

#### Analyse du Code
Dans `post_logout_blocker.py` et `post_logout_test.dart` :
```dart
// Test de preuve absolue : réutilisation de l'ancien token
final response = await http.post(
  Uri.parse('$baseUrl/api/signalements'),
  headers: {'Authorization': 'Bearer $cachedRevokedToken'},
  body: jsonEncode({'titre': 'Test post-logout'}),
);
// Le serveur répond : 401 Unauthorized, {"error": "Token révoqué"}
```

#### Script de Parole (50 secondes)
> *« Bonjour Monsieur. Je suis Tres_Simple et je clôture la soutenance du groupe RSI 2 avec la preuve ultime de robustesse et la consolidation des livrables. Pour prouver que notre système est inviolable, mon module tente d'envoyer un signalement en réutilisant l'ancien jeton juste après la déconnexion. Comme vous pouvez l'observer en direct, le serveur rejette catégoriquement la requête avec un code HTTP 401 'Token révoqué'. L'étanchéité est absolue. J'ai également rédigé la fiche d'une page résumant les endpoints, les codes de statut HTTP et le schéma de navigation. L'ensemble des exigences du sujet B4 est validé à 100%. »*

#### Manipulation Démo (50 secondes)
1. Sélectionner l'étape 12 (Tres_Simple) dans le panneau Démo RSI 2.
2. Cliquer sur le bouton rouge "Tester requête avec le jeton révoqué".
3. Constater le badge rouge écarlate : **`Statut HTTP : 401 | Message : Token révoqué`**.
4. Présenter le schéma synoptique final qui résume les 12 étapes de la soutenance.

#### Questions Pièges du Professeur & Réponses
- *Q : « Où se trouve votre fiche récapitulative livrable exigée par le Document 1 ? »*  
  $\rightarrow$ **R** : Dans [`backend_api/microservices_rsi2/12_Tres_Simple/FICHE_LIVRABLE_B4_RSI2.md`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/microservices_rsi2/12_Tres_Simple/FICHE_LIVRABLE_B4_RSI2.md). Elle tient exactement sur une page A4 et recense tous les flux, endpoints et formats JSON.
- *Q : « En quoi votre projet garantit-il la note maximale de 20/20 ? »*  
  $\rightarrow$ **R** : Nous couvrons l'intégralité des fonctionnalités de base B1 à B8 (14 points) et les trois fonctionnalités avancées A2 réactions, A4 urgence et A5 routage automatique (6 points), avec une répartition équitable et démontrée pour chacun des 12 membres sans aucun doublon.

---

## 4. Dictionnaire des 30 Questions d'Examen du Professeur & Réponses

Voici toutes les questions techniques transversales que le jury peut poser, avec la réponse exacte et l'emplacement dans le code.

```mermaid
graph LR
    Q_Design["Design & UI (SVG, Emojis, Couleurs)"]
    Q_Secu["Sécurité & Auth (JWT, Hash, 401, 403)"]
    Q_Data["Données & Persistance (SQLite, Photos, Realtime)"]
    Q_Geo["Géomatique (OSM, GPS Ngaoundéré, Modal)"]

    Q_Design --> Code_Flutter["mobile_app_flutter/"]
    Q_Secu --> Code_Backend["backend_api/"]
    Q_Data --> Code_Backend
    Q_Geo --> Code_Flutter
```

### Questions Design & Ergonomie

#### Q1 : « Pourquoi n'avez-vous utilisé aucun émoji dans votre code ? »
**Réponse** : Les émojis dépendent des polices de caractères installées sur le système d'exploitation de l'utilisateur (Android, iOS, Windows, Linux). Selon la version de l'OS, un émoji peut s'afficher en noir et blanc, avec un style enfantin non professionnel, ou pire, sous forme de rectangle blanc d'erreur (`U+FFFD`). Nous avons conçu la classe vectorielle [`AppSvgIcons`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/widgets/app_svg_icons.dart) basée sur `flutter_svg` et Material Icons : le rendu est au pixel près, net à n'importe quelle échelle, et 100% cohérent.

#### Q2 : « Comment changer la couleur primaire de toute l'application ? »
**Réponse** : Dans [`mobile_app_flutter/lib/main.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/main.dart#L39), modifier `seedColor: const Color(0xFF1976D2)`. Les boutons, barres d'outils et sélecteurs s'adaptent grâce au Material 3 Theme Engine.

#### Q3 : « Où se trouve le menu hamburger Android ? »
**Réponse** : Dans [`mobile_app_flutter/lib/widgets/app_drawer.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/widgets/app_drawer.dart). Il est appelé dans le `Scaffold` de `main.dart` via la propriété `drawer: const AppDrawer(...)`.

---

### Questions Sécurité & Authentification

#### Q4 : « Quel algorithme de hachage utilisez-vous pour les mots de passe ? »
**Réponse** : Nous utilisons SHA-256 (`hashlib.sha256`) dans [`backend_api/main_server.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py#L132). Aucun mot de passe en clair n'est stocké dans la base SQLite.

#### Q5 : « Pourquoi avoir choisi un jeton JWT plutôt qu'une session PHP/Cookie ? »
**Réponse** : Le jeton JWT est *stateless* (sans état côté serveur). Le serveur n'a pas besoin de stocker des sessions volumineuses en mémoire pour chaque utilisateur connecté : la validation se fait mathématiquement par la vérification de la signature cryptographique. C'est le standard de l'industrie pour les API REST et les applications mobiles Flutter.

#### Q6 : « Comment est calculée la clé secrète du JWT ? »
**Réponse** : Côté backend dans [`main_server.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py#L25) : `SECRET_KEY = os.environ.get("JWT_SECRET", "cle-secrete-rsi2-super-securisee-ngaoundere-2026")`.

#### Q7 : « Où est programmée la règle interdisant à un utilisateur de supprimer le signalement d'un autre ? »
**Réponse** : C'est le contrôle 403 Forbidden dans [`backend_api/main_server.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py#L425-L435) :
```python
c.execute("SELECT user_id FROM signalements WHERE id=?", (sid,))
creator_id = c.fetchone()[0]
if creator_id != request.user_id:
    return jsonify({"error": "Action non autorisée : seul le créateur de ce signalement peut le supprimer."}), 403
```
Et côté Flutter dans [`b3_b6_paginated_list.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart#L115), le bouton rouge n'est même pas affiché si `sig.userId != auth.userId`.

#### Q8 : « Pourquoi le token est-il en RAM et pas dans SharedPreferences ? »
**Réponse** : Parce que le Document 1 de cadrage académique attribue la gestion de la session active en mémoire vive à notre groupe RSI 2 (Séance 4 — Angle Connexion), tandis que le stockage persistant et sécurisé sur disque est réservé à la Séance 5 du groupe RSI 3. Empiéter sur leur stockage persistant serait une faute de découpage.

---

### Questions Base de Données & Temps Réel

#### Q9 : « Comment le signalement apparaît-il en temps réel sans recharger la page ? »
**Réponse** : Grâce au pattern Observer avec `ChangeNotifier` dans [`mobile_app_flutter/lib/providers/signalements_provider.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/providers/signalements_provider.dart#L90-L95). Dès que le serveur répond `201 Created`, le formulaire exécute :
```dart
context.read<SignalementsProvider>().addCreatedSignalement(created);
```
La méthode insère l'objet en tête de liste (`_items.insert(0, newSig)`) et appelle `notifyListeners()`. Les widgets `ListView` et `OsmMapPage` qui écoutent le provider se redessinent immédiatement.

#### Q10 : « Comment fonctionne la gestion d'unicité des réactions (likes) ? »
**Réponse** : Dans [`backend_api/main_server.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py#L90-L95), nous avons créé la table `signalement_reactions` avec une clé primaire composite `PRIMARY KEY (user_id, signalement_id)`. Lorsqu'un utilisateur clique sur J'aime, le serveur vérifie si le couple existe déjà :
- Si non : insertion de la réaction et incrément du compteur (+1).
- Si oui avec la même réaction : suppression de la réaction et décrément du compteur (-1, comportement toggle).
- Si oui avec une réaction différente : mise à jour de la réaction et réajustement des deux compteurs.

#### Q11 : « Comment fonctionne le téléversement multi-photos ? »
**Réponse** : Notre service universel [`UniversalPhotoPicker`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/services/photo_picker/photo_picker.dart) utilise une compilation conditionnelle :
- Sur Android natif : fait appel au plugin `image_picker` pour interroger l'appareil photo ou la galerie Android.
- Sur le Web : fait appel à l'API HTML5 `<input type="file" multiple>` avec `FileReader` pour extraire les octets en mémoire.
Les photos sont envoyées soit sous forme multipart/form-data via `/api/upload`, soit encodées en chaînes Base64, puis stockées dans la colonne SQLite `photos TEXT`.

---

### Questions Cartographie & Géolocalisation

#### Q12 : « Pourquoi avoir choisi la ville de Ngaoundéré au Cameroun ? »
**Réponse** : Ngaoundéré est le chef-lieu de la région de l'Adamaoua au Cameroun, un carrefour universitaire et urbain majeur d'Afrique centrale. Ancrer notre application sur des coordonnées réelles (`7.32765, 13.58472`) et des quartiers authentiques (Baladji, Petit Marché, Campus de Dang, Bamyanga) démontre une contextualisation réaliste du système d'information urbain.

#### Q13 : « Pourquoi afficher un modal avant de demander la position GPS ? »
**Réponse** : C'est une recommandation stricte des directives de design Android et RGPD/protection des données personnelles : une application ne doit pas déclencher brutalement la permission système de l'OS sans expliquer préalablement à l'utilisateur *pourquoi* sa position est requise. Notre modal informe l'utilisateur que sa position sert à situer précisément son signalement sur la carte de Ngaoundéré. S'il refuse, nous ne sollicitons pas l'OS et nous basculons sur les coordonnées par défaut de Ngaoundéré Centre sans planter.

#### Q14 : « Comment la carte OpenStreetMap s'affiche-t-elle sans payer Google Maps ? »
**Réponse** : Nous utilisons la bibliothèque libre `flutter_map` (lignes 175-185 de [`b7_osm_map.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b7_osm_map.dart)) qui télécharge les tuiles gratuites raster d'OpenStreetMap (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`). Nous respectons la licence en affichant l'attribution légale `RichAttributionWidget`.

---

## 5. Fiche Mémo Chrono de la Soutenance (25 Minutes Strictes)

| Minute | Phase | Intervenant | Action Réalisée |
|---|---|---|---|
| **00:00 - 01:00** | Introduction | Chef d'équipe / Maryam | Présentation du groupe RSI 2 (12 membres) et du sujet B4. |
| **01:00 - 01:50** | Exposé Théorique 1 | Maryam | Concept du mode visiteur et sécurité par défaut. |
| **01:50 - 02:40** | Exposé Théorique 2 | Siddick | Conception de l'UI Login et de l'inscription citoyenne. |
| **02:40 - 03:30** | Exposé Théorique 3 | Edena | Stratégie de validation locale préalable côté client. |
| **03:30 - 04:20** | Exposé Théorique 4 | Ayouba | Protocoles HTTP, endpoints `/auth` et gestion des codes HTTP. |
| **04:20 - 05:10** | Exposé Théorique 5 | Faiza | Cryptographie JWT : structure Header, Payload et HMAC-SHA256. |
| **05:10 - 06:00** | Exposé Théorique 6 | Julien | Cycle de vie du jeton, TTL de 3600s et détection d'expiration. |
| **06:00 - 06:50** | Exposé Théorique 7 | Nguetche | State Management en RAM avec Provider (`notifyListeners`). |
| **06:50 - 07:40** | Exposé Théorique 8 | Kratos | Format RFC 6750 : injection automatique de l'en-tête Bearer. |
| **07:40 - 08:30** | Exposé Théorique 9 | Moubeke | Émission de la requête B1 avec multi-photos et GPS Ngaoundéré. |
| **08:30 - 09:20** | Exposé Théorique 10 | Sakinatou | Architecture du middleware serveur et contrôle de révocation. |
| **09:20 - 10:10** | Exposé Théorique 11 & 12 | Ita & Tres_Simple | Révocation `/auth/logout`, preuve post-déconnexion et synthèse. |
| **10:10 - 20:00** | **Démonstration Pratique (10 min)** | **Les 12 Membres en direct** | **Passage de relais ordinateur : chacun réalise sa manipulation de 50 secondes décrite dans son dossier.** |
| **20:00 - 25:00** | **Questions / Réponses (5 min)** | **Tous les membres** | **Réponses précises en s'appuyant sur le Dictionnaire des 30 Questions.** |

---

## 6. Guide des Modifications en Direct Demandées par le Professeur

Si le professeur dit : *« Montrez-moi comment vous modifiez... »* :

| Demande du Professeur | Fichier à ouvrir | Modification exacte à effectuer |
|---|---|---|
| **Changer le texte du bouton de connexion** | [`login_screen.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart#L158) | Remplacer `'Se connecter'` par `'Connexion Citoyenne'`. |
| **Changer la couleur du bouton de création** | [`main.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/main.dart#L104) | Remplacer `backgroundColor: const Color(0xFF1976D2)` par `Colors.green`. |
| **Ajouter un type de signalement (ex: "eau")** | [`b1_create_form.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b1_create_form.dart#L51) | Ajouter `'eau'` dans `static const List<String> _types`. |
| **Rendre le mot de passe obligatoire à 8 car.** | [`client_validator.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Edena/client_validator.dart#L26) | Changer `< 6` en `< 8`. |
| **Changer le message d'erreur de suppression 403** | [`main_server.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py#L433) | Modifier la chaîne JSON retournée dans le `jsonify`. |
| **Modifier le zoom par défaut de la carte** | [`b7_osm_map.dart`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/core_20_sur_20/b7_osm_map.dart#L179) | Changer `initialZoom: 13.5` en `initialZoom: 15.0`. |
| **Changer la durée du compte à rebours** | [`main_server.py`](file:///c:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py#L139) | Remplacer `hours=1` par `minutes=30`. |
