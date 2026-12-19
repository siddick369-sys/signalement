# Rapport d'implémentation UI/UX — Signalement Urbain

**Date :** 18 décembre 2026  
**Périmètre :** Refonte visuelle et ergonomique de l'application Flutter (`mobile_app_flutter/`)  
**Objectif :** Transformer l'interface universitaire en un produit citoyen moderne, cohérent (thèmes clair et sombre), sans aucune régression fonctionnelle ni modification du backend.

---

## 1. Design System créé

| Fichier | Rôle |
|---|---|
| `mobile_app_flutter/lib/theme/app_theme.dart` | Définition centralisée `AppColors` (marque Navy `#0D2B52`, Primary `#1565C0`, Teal `#00897B`, sémantique, surfaces claires/sombres, helpers `urgenceColor` et `serviceColor`), `AppSpacing`, `AppRadius`, `AppTheme.light` et `AppTheme.dark` (Material 3). |
| `mobile_app_flutter/lib/widgets/ui_components.dart` | Composants réutilisables : `AppSurfaceCard`, `StatusPill`, `EmptyStateView`, `AppSkeletonCard`, `SectionHeader`. |

## 2. Nouveaux écrans ajoutés

| Fichier | Rôle |
|---|---|
| `mobile_app_flutter/lib/screens/signalement_detail_screen.dart` | Vue détaillée complète d'un signalement accessible au tap depuis la liste : badges urgence/service, titre, date, galerie photo `AppPhotoGallery`, description, coordonnées GPS, catégorie, barre de réactions `A2ReactionBar`, suppression réservée au créateur avec confirmation. |
| `mobile_app_flutter/lib/screens/profile_screen.dart` | Écran `Mon compte` (`/profile`) distinguant mode authentifié et mode visiteur, affichant le nombre réel de signalements chargés de l'utilisateur, le mode réseau actif (HTTPS/HTTP), les raccourcis (Créer, File hors ligne) et les actions de session (Connexion, Inscription, Déconnexion). |

## 3. Écrans et widgets modernisés

| Fichier | Améliorations UI/UX | Fonctionnalités préservées |
|---|---|---|
| `lib/main.dart` | Connexion de `AppTheme.light`, `AppTheme.dark` et `ThemeMode.system` ; titre `Signalement Urbain` ; AppBar épurée (`Icons.location_city_rounded`, icône connectivité, icône profil/connexion) ; route `/profile`. | Navigation basse `Liste` / `Carte`, bouton `Créer un signalement`, vérification connectivité au démarrage, `MultiProvider`. |
| `lib/widgets/app_drawer.dart` | Suppression des mentions académiques (`RSI 2`, `20/20 Garanti`, `Étape X`) ; ajout de `Mon compte` (`/profile`) ; hiérarchie claire des entrées. | Accès `Signalements`, `Carte interactive`, `Nouveau signalement`, `Synchronisation hors ligne`, config serveur (`HTTPS`/`IP locale`), connexion/inscription/déconnexion. |
| `lib/core_20_sur_20/advanced_a2_a4_a5.dart` | Remplacement des appels dépréciés `.withOpacity()` par `.withValues(alpha: ...)` ; migration vers `AppColors`/`AppRadius` ; compatibilité clair/sombre ; disposition `Wrap` pour `A2ReactionBar`. | Badges urgence (A4), service compétent (A5) et réactions citoyennes (A2). |
| `lib/core_20_sur_20/b3_b6_paginated_list.dart` | En-tête d'accueil citoyen (adapté connecté/visiteur) avec compteur réel ; filtres locaux par catégorie (`Tous`, `Voirie`, `Déchets`, `Sécurité`, `Incendie`, `Télécom`, `Autre`) ; squelettes de chargement `AppSkeletonCard` ; `EmptyStateView` ; cartes `AppSurfaceCard` cliquables vers `SignalementDetailScreen` ; correction du `BuildContext` asynchrone dans `_confirmDelete`. | Pagination infinie B3, galerie photo asynchrone B6, réactions A2 (avec garde visiteur), suppression créateur uniquement, pull-to-refresh. |
| `lib/core_20_sur_20/b1_create_form.dart` | Regroupement en 3 cartes (`Informations du signalement`, `Photos`, `Localisation GPS`) avec `SectionHeader` ; remplacement de `value:` déprécié par `initialValue:` sur les `DropdownButtonFormField` ; suppression des suffixes `(A4)` et `(Modal)`. | Multi-upload photo (galerie/caméra/URL manuelle), GPS temps réel, ajout instantané à la liste et cache SQLite B2, file hors ligne B8. |
| `lib/microservices_rsi2_client/Siddick/login_screen.dart` | Carte centrée `AppSurfaceCard`, identité visuelle sobre, suppression de `Authentification RSI 2`, compatibilité clair/sombre, soumission clavier. | `ClientValidator`, `AuthHttpClient.login`, `AuthSessionProvider.storeToken` (`flutter_secure_storage`), lien vers `RegisterScreen`. |
| `lib/microservices_rsi2_client/Siddick/register_screen.dart` | Carte centrée `AppSurfaceCard`, suppression de `Créer un compte RSI 2`, compatibilité clair/sombre, soumission clavier. | `ClientValidator.validateRegister`, `AuthHttpClient.register`, `AuthSessionProvider.storeToken`. |
| `lib/core_20_sur_20/b8_offline_queue_page.dart` | Titre épuré `Synchronisation hors ligne`, en-tête `AppSurfaceCard` avec `StatusPill`, état vide `EmptyStateView`, cartes lisibles clair/sombre. | Lecture `B2SqliteDb.getPendingSync()`, synchronisation `B8OfflineQueue.syncPending()`, rafraîchissement et retry par élément. |
| `lib/widgets/connectivity_info_dialog.dart` | Harmonisation des couleurs avec `AppColors` et `AppRadius`, compatibilité clair/sombre, retrait de la mention `(B8)`. | 4 états (`noInternet`, `serverWakingUp`, `serverUnavailable`, `connected`), retry avec timeout 20 s, libellé `Continuer en mode hors ligne`. |

## 4. Respect des contraintes

- Aucun APK compilé.
- Aucun `git commit` ni `git push`.
- Aucune modification backend, Render, Supabase ou migration BDD.
- Aucune fausse statistique ni requête keep-alive périodique ajoutée.
- Filtrage par catégorie exécuté **100 % localement** sur les éléments déjà chargés (zéro appel API supplémentaire).
