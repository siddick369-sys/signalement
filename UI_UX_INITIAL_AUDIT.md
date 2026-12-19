# AUDIT INITIAL UI/UX — SIGNALEMENT URBAIN

**Date :** 18 décembre 2026  
**Commit de référence :** `42cad83` (`main`)  
**Périmètre :** Application Flutter (`mobile_app_flutter/lib/`)

---

## 1. Constats transversaux

- **Absence de Design System centralisé :** `main.dart` repose sur un `ColorScheme.fromSeed` minimal sans thème sombre, sans échelle typographique personnalisée, sans tokens de couleurs/rayons/espacements ni composants réutilisables.
- **Libellés universitaires exposés à l'utilisateur :** présence de textes tels que *« RSI 2 »*, *« 20/20 Garanti »*, *« B3 + B6 »*, *« Étape 2 (Siddick) »*, *« Étape 11 (Ita) »* ou *« File d'attente hors-ligne (B8) »* dans l'interface publique.
- **Manque de hiérarchie produit :** pas de bandeau d'accueil/dashboard synthétique avec données réelles, pas de filtres par catégorie sur la liste, pas d'écran dédié de **détails d'un signalement**, et pas d'écran **Profil**.
- **Alertes de dépréciation UI :** `withOpacity()` dans `advanced_a2_a4_a5.dart` et `value:` dans `DropdownButtonFormField` (`b1_create_form.dart`).

---

## 2. Audit écran par écran

| Écran / Composant | Rôle actuel | État visuel | Problèmes UX | Améliorations prévues | Risque de régression |
|---|---|---|---|---|---|
| `main.dart` (`MainScaffold`) | Coque de navigation (AppBar, Drawer, 2 onglets `Liste` / `Carte`, FAB) | Basique Flutter par défaut | Titre « RSI 2 », pas de thème sombre, pas d'accès Profil | `AppTheme` clair/sombre, titres produit, accès Profil & indicateur réseau | Faible |
| `widgets/app_drawer.dart` | Menu latéral | Chargé & académique | Libellés « Étape X », « 20/20 Garanti », couleurs hétérogènes | Refonte épurée orientée produit + lien Profil | Faible |
| `b3_b6_paginated_list.dart` | Liste paginée + réactions + galerie | Correct mais répétitif | Aucun en-tête d'accueil, aucun filtre catégorie, pas de skeleton loading, pas de vue Détails | Hero d'accueil avec compteurs réels, chips filtres, skeleton cards, cartes modernes cliquables vers Détails | Modéré |
| *(Absent)* `SignalementDetailScreen` | Consultation détaillée | Absent | Impossible d'ouvrir un signalement en vue dédiée | Création de l'écran de détails (photos, description, date, GPS, urgence, service, réactions, suppression créateur) | Faible |
| `advanced_a2_a4_a5.dart` | Badges urgence, service & barre réactions | Acceptable | `withOpacity` déprécié, faible compatibilité dark mode | Pills modernes compatibles thème clair/sombre | Faible |
| `b1_create_form.dart` | Création de signalement | Dense | `DropdownButtonFormField` déprécié (`value:`), hiérarchie perfectible | Sections visuelles claires, sélecteur d'urgence en chips, feedback clair | Modéré |
| `login_screen.dart` / `register_screen.dart` | Authentification B4 | Fonctionnel mais académique | Design formulaire brut | En-tête de marque moderne, champs harmonisés, messages clairs | Faible |
| *(Absent)* `ProfileScreen` | Profil & session | Absent | Aucun espace compte dédié | Création d'un écran Profil (état session, publications chargées, raccourcis hors-ligne & déconnexion) | Faible |
| `b7_osm_map.dart` | Carte OpenStreetMap | Correct | Commandes visuellement simples | Conservation carte/GPS + harmonisation thème et badge attribution | Faible |
| `b8_offline_queue_page.dart` | File hors ligne & synchro | Fonctionnel mais technique | Titre « (B8) », états visuels basiques | Refonte claire avec carte de statut, résumé synchro et retry propre | Faible |
| `connectivity_info_dialog.dart` | Fenêtre connexion / réveil Render | Bon fond UX | Couleurs en dur non alignées au thème | Harmonisation `AppTheme` (conservation stricte des 4 états) | Faible |

---

## 3. Contraintes préservées
- Aucune modification backend, Supabase, Render, secrets ou contrats API.
- Conservation intégrale de B1–B8, A2/A4/A5, `SecureSessionStorage`, `ConnectivityService` (timeouts Render & absence de pings périodiques), et des 2 onglets principaux `Liste` / `Carte`.
