# Guide Code & Oral Complet — Tres_Simple (Étape 12 RSI 2 + A2/A4/A5, Suppression & QA)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 12) :** Preuve formelle de blocage **`401` post-déconnexion** (`12_Tres_Simple`) + Fiche bilan `FICHE_RSI2.md`.
* **Rôle Transversal :** **Coordinateur Intégration Générale, Tests QA, Modèles partagés, Icônes SVG**, **Fonctionnalités Avancées A2, A4, A5** et **Suppression exclusive créateur**.

---

## 2. Discours Oral (60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Tres_Simple**, coordinateur technique du projet.  
>  
> Sur la partie RSI 2, mon module (`12_Tres_Simple/post_logout_blocker.py` et `post_logout_test.dart`) apporte la preuve formelle de fin de session : toute requête présentant un jeton dont le `jti` a été révoqué par Ita est immédiatement rejetée avec **401 Unauthorized**.  
>  
> Au niveau de l'intégration globale, je supervise :  
> 1. Le modèle de données `Signalement` (`models/signalement.dart`) et nos icônes vectorielles SVG (`app_svg_icons.dart` — zéro emoji).  
> 2. Nos **3 fonctionnalités avancées** (`advanced_a2_a4_a5.dart` & `main_server.py`) : **A2** (réactions uniques via table `signalement_reactions`), **A4** (badges d'urgence colorés) et **A5** (routage automatique via `SERVICE_MAP`).  
> 3. La **suppression réservée au créateur** (`DELETE /api/signalements/<id>` avec `403` si autre utilisateur).  
> 4. L'ensemble de la **suite de tests automatisés** (`test/widget_test.dart` : 5/5 PASS et backend `test_lot1.py` : 9/9 PASS). »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Preuve `401` post-logout | `backend_api/microservices_rsi2/12_Tres_Simple/post_logout_blocker.py` & `Tres_Simple/post_logout_test.dart` | `test_post_logout()` (L.12-60), `_runProofTest()` (L.23-59) |
| Modèle de données Dart (B5) | `mobile_app_flutter/lib/models/signalement.dart` | `Signalement`, `fromJson()`, `toJson()`, `allPhotos`, `urgenceColor()` (L.8-145) |
| Avancées A2, A4, A5 (Flutter) | `mobile_app_flutter/lib/core_20_sur_20/advanced_a2_a4_a5.dart` | `A2ReactionBar` (L.14-117), `A4UrgenceBadge` (L.122-151), `A5ServiceBadge` (L.156-198) |
| Avancées A2 & A5 (Backend) | `backend_api/main_server.py` | `SERVICE_MAP` (L.353-360), `react()` + `signalement_reactions` (L.592-662) |
| Suppression créateur uniquement | `backend_api/main_server.py` & `b3_b6_paginated_list.dart` | `delete_signalement()` (`403` si `creator_id != request.user_id`, L.571-590) ; `isCreator` (`b3_b6_paginated_list.dart` L.159-162) |
| Icônes vectorielles SVG | `mobile_app_flutter/lib/widgets/app_svg_icons.dart` | `AppSvgIcons` (`thumbUp`, `thumbDown`, `insister`, `service`, `location`, `delete`, `sync`, `gps`) |
| Tests automatisés Flutter | `mobile_app_flutter/test/widget_test.dart` | 5 tests (`MultiProvider`, `AuthSessionProvider`, `SignalementsProvider`, `B8OfflineQueue`, `A2/A4/A5`) |
| Fiche bilan & Documentation | `backend_api/microservices_rsi2/12_Tres_Simple/FICHE_RSI2.md` & `README.md` | Architecture & bilan 12 membres |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Comment garantissez-vous l'unicité des réactions A2 (1 vote max par personne) ? »**  
   *Réponse :* Montrer `main_server.py` L.96-102 (`PRIMARY KEY (user_id, signalement_id)` dans `signalement_reactions`) et `react()` L.619-646 : cliquer sur le même bouton retire le vote (toggle off), cliquer sur un autre bascule le compteur de l'ancien vers le nouveau.
2. **« Un utilisateur B peut-il supprimer le signalement créé par l'utilisateur A en forgeant une requête DELETE ? »**  
   *Réponse :* **Non.** Montrer `delete_signalement()` dans `main_server.py` L.581-583 : comparaison serveur `if creator_id != request.user_id: return ..., 403`.
3. **« Que contient `b5_https_client.dart` ? Est-il utilisé ? »**  
   *Réponse transparente :* C'est un wrapper de démonstration B5 isolé (`core_20_sur_20/b5_https_client.dart`) illustrant le parsing `401/403/404/500/SocketException`. Dans l'application active, les requêtes passent par `AuthorizedHttpClient` (`Kratos`), `AuthHttpClient` (`Ayouba`) et `SignalementsProvider`.
4. **« Pourquoi `demo_rsi2_panel.dart` est-il encore dans le dossier mais absent du menu ? »**  
   *Réponse :* Sur décision d'équipe avant soutenance, nous avons épuré les menus (`main.dart` et `app_drawer.dart`) pour présenter directement l'application réelle et son code source, tout en conservant `demo_rsi2_panel.dart` archivé sans casser le dépôt.
