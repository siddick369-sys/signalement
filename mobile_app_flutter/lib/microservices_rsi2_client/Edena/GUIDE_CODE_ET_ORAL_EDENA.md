# Guide Code & Oral Complet — Edena (Étape 03 RSI 2 + Pagination B3)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 03) :** Validation syntaxique locale des identifiants côté client (`ClientValidator`) et endpoint `/edena/validate`.
* **Module Socle Commun :** **Pagination incrémentale B3** (`SignalementsProvider` + `ScrollController` dans `SignalementsListPage`) et gestion des erreurs de chargement.

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Edena**.  
> Je travaille sur deux volets de performance et de propreté des données :  
>  
> 1. **La validation locale (`client_validator.dart`) :** Avant tout appel réseau dans `LoginScreen` et `RegisterScreen`, `ClientValidator.validate()` vérifie avec une expression régulière (`^[a-zA-Z0-9_.-]+$`) que l'identifiant fait au moins 3 caractères sans caractères illégaux, et que le mot de passe fait au moins 6 caractères (`validateRegister()` vérifie aussi la confirmation). Cela évite des requêtes HTTP inutiles.  
> 2. **La pagination progressive B3 (`signalements_provider.dart` et `b3_b6_paginated_list.dart`) :** Au lieu de charger toute la base d'un coup, `fetchSignalements()` charge la page 1 par tranches de `pageSize = 10`. Un `ScrollController` écoute la position de défilement et appelle `loadMore()` à 200 px du bas, avec déduplication par `id` et verrou `_isLoadingMore`. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Validateur client Dart | `mobile_app_flutter/lib/microservices_rsi2_client/Edena/client_validator.dart` | `ValidationResult` (L.5-9), `ClientValidator.validate()` (L.12-30), `validateRegister()` (L.33-43) |
| Appel du validateur dans Login/Register | `mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart` & `register_screen.dart` | `ClientValidator.validate(...)` (L.35) et `ClientValidator.validateRegister(...)` (L.52) |
| Validateur Python Backend | `backend_api/microservices_rsi2/03_Edena/client_validator.py` | `validate_credentials()` (L.11-28), `@bp.route("/validate")` (L.30-43) |
| Pagination incrémentale B3 (Provider) | `mobile_app_flutter/lib/providers/signalements_provider.dart` | `pageSize = 10` (L.13), `fetchSignalements()` (L.32-89), `loadMore()` (L.92-137) |
| ScrollController & UI Liste B3 | `mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart` | `_scrollController` (L.25), `_onScroll()` (L.38-45), `RefreshIndicator` (L.94), bannière `Réessayer` (L.103-130) |
| Endpoint paginé Backend | `backend_api/main_server.py` | `list_signalements()` (`LIMIT ? OFFSET ?`, L.364-420) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Comment empêchez-vous d'envoyer 2 fois la requête de page 2 quand on scrolle vite ? »**  
   *Réponse :* Montrer `loadMore()` (`signalements_provider.dart` L.93) : la garde `if (_isLoading || _isLoadingMore || !_hasMore || _isOfflineMode) return;` bloque tout appel concurrent.
2. **« Comment évitez-vous les doublons si un nouveau signalement vient d'être créé ? »**  
   *Réponse :* Montrer `loadMore()` L.112 (`final existingIds = _items.map((e) => e.id).toSet();`) et `addCreatedSignalement()` L.141 (`_items.removeWhere((e) => e.id == newSig.id)`).
3. **« Que fait `RefreshIndicator` (Pull-to-Refresh) ? »**  
   *Réponse :* Montrer `b3_b6_paginated_list.dart` L.94 : appelle `fetchSignalements()`, qui remet `_currentPage = 1` et `_hasMore = true` (`signalements_provider.dart` L.35-36).
4. **« Que se passe-t-il si le réseau coupe pendant la pagination `loadMore()` ? »**  
   *Réponse :* Montrer `loadMore()` L.126-136 : `_isLoadingMore` repasse à `false`, mais `_items` déjà chargés sont conservés intacts.
5. **« Et si le réseau coupe au tout premier chargement ? »**  
   *Réponse :* Montrer `fetchSignalements()` L.69-89 : aucune donnée fictive n'est inventée ; le provider lit `B2SqliteDb.getAll()` si un cache SQLite existe, ou affiche un message d'erreur avec bouton **`Réessayer`**.
