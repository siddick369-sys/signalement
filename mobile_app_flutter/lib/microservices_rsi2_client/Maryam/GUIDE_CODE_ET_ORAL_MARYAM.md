# Guide Code & Oral Complet — Maryam (Étape 01 RSI 2 + Carte OSM B7)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 01) :** Contrôle d'accès **Mode Visiteur vs Mode Connecté** (`VisitorGuard` + `/maryam/check-access`).
* **Module Socle Commun :** **Carte Interactive OpenStreetMap (B7)** (`OsmMapPage`) + gestion des droits visiteur dans l'interface.

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Maryam**.  
> Mon code gère deux choses essentielles : le **contrôle d'accès visiteur** et la **carte interactive OpenStreetMap (B7)**.  
>  
> Côté sécurité, un visiteur sans compte peut consulter librement la liste et la carte. Mais dès qu'il clique sur **"+ Créer un signalement"** ou tente de réagir (**A2**), `main.dart` et `b3_b6_paginated_list.dart` vérifient `auth.isAuthenticated`. Comme il est faux, mon composant `VisitorGuard` l'intercepte et le redirige vers `LoginScreen`. Côté backend (`01_Maryam/access_control.py`), `/maryam/check-access?action=create` retourne un **403 Forbidden**.  
>  
> Côté carte (`b7_osm_map.dart`), j'utilise `flutter_map` centré sur **Ngaoundéré (`7.32765, 13.58472`)**, connecté en temps réel à `SignalementsProvider`. J'affiche les marqueurs colorés par urgence, le badge étoile pour les signalements de l'utilisateur connecté, le bouton **"Ma position"** avec demande de permission GPS explicite, et la mention légale `© OpenStreetMap contributors`. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Widget Garde Visiteur | `mobile_app_flutter/lib/microservices_rsi2_client/Maryam/visitor_guard.dart` | `VisitorGuard` (L.10-84), `navigateToLogin()` (L.20-25), `Consumer<AuthSessionProvider>` (L.29-33) |
| Blocage du bouton `+ Créer` | `mobile_app_flutter/lib/main.dart` | `FloatingActionButton.extended` (L.148-163) |
| Blocage visiteur dans le Drawer | `mobile_app_flutter/lib/widgets/app_drawer.dart` | `ListTile('Créer un signalement')` (L.112-132) |
| Blocage visiteur sur les votes A2 | `mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart` | `onReact` -> `if (!auth.isAuthenticated)` (L.257-269) |
| Backend contrôle visiteur | `backend_api/microservices_rsi2/01_Maryam/access_control.py` | `is_authenticated()` (L.15-24), `check_access()` (L.26-52), `show_routes()` (L.54-60) |
| Carte OSM complète (B7) | `mobile_app_flutter/lib/core_20_sur_20/b7_osm_map.dart` | `OsmMapPage` (L.20-495), `_centreNgaoundere` (L.31), `_requestGpsPermissionAndCenter()` (L.49-135), `MarkerLayer` (L.205-291), `RichAttributionWidget` (L.294-298) |
| Onglet Carte dans NavigationBar | `mobile_app_flutter/lib/main.dart` | `_pages` (L.67-70), `NavigationBar` (`Liste`=0, `Carte`=1, L.139-146) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Quelle différence entre 401 et 403 dans votre microservice ? »**  
   *Réponse :* `401` (géré par Sakinatou) = jeton absent, invalide ou révoqué. `403 Forbidden` (`01_Maryam/access_control.py` L.52) = l'action d'écriture est interdite en mode visiteur ; une authentification est exigée.
2. **« Pourquoi `is_authenticated()` dans `access_control.py` ne vérifie-t-elle pas `revoked_tokens` ? »**  
   *Réponse :* Par séparation des responsabilités (SRP) : Maryam contrôle uniquement la présence/format JWT au niveau visiteur ; la vérification blacklist SQLite est assurée par `10_Sakinatou` et `@require_auth` (`main_server.py`).
3. **« Comment la carte se met-elle à jour quand un signalement est créé ? »**  
   *Réponse :* Dans `b7_osm_map.dart`, `build()` utilise `context.watch<SignalementsProvider>()` : dès que B1 ajoute un signalement dans `SignalementsProvider`, `OsmMapPage` reconstruit son `MarkerLayer` en temps réel.
4. **« Que se passe-t-il si l'utilisateur refuse le GPS sur la carte ? »**  
   *Réponse :* `_requestGpsPermissionAndCenter()` (`b7_osm_map.dart` L.87-115) affiche un `SnackBar` explicite et maintient la carte centrée sur Ngaoundéré sans planter.
5. **« Où est la mention d'attribution OpenStreetMap exigée par la licence ? »**  
   *Réponse :* `b7_osm_map.dart` L.294-298 (`RichAttributionWidget` avec `'© OpenStreetMap contributors — Ngaoundéré, Cameroun'`).
6. **« Pourquoi les tuiles de la carte sont-elles grises sans Internet ? »**  
   *Réponse :* `TileLayer` télécharge les tuiles raster depuis `https://tile.openstreetmap.org/{z}/{x}/{y}.png`. En Wi-Fi local sans accès Internet, les marqueurs SQLite du backend s'affichent, mais les tuiles nécessitent Internet.
