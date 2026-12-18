# Guide Code & Oral Complet — Siddick (Étape 02 RSI 2 + UI Auth & Responsive B3)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 02) :** Interface de **Connexion (`LoginScreen`)** et d'**Inscription (`RegisterScreen`)** + réception UI backend (`/siddick/*`).
* **Module Socle Commun :** Ergonomie Flutter, contrainte responsive Web/Mobile et **fix overflow sur la liste (`SignalementsListPage`)**.

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Siddick**.  
> Je suis responsable des écrans d'authentification et de l'ergonomie de l'interface.  
>  
> Dans `login_screen.dart`, j'ai construit deux champs `TextFormField` avec un bouton œil qui bascule le booléen `_obscurePassword`, un état `_isLoading` qui désactive le bouton et affiche un `CircularProgressIndicator` pour bloquer les doubles soumissions, et une bannière d'alerte dynamique pour les erreurs. Depuis le lien **"Pas de compte ? S'inscrire"**, on accède à `register_screen.dart` que j'ai créé pour enregistrer un nouveau compte via `POST /auth/register` avec connexion automatique.  
>  
> Sur la liste des signalements (`b3_b6_paginated_list.dart`), j'utilise `ConstrainedBox(maxWidth: 820)` pour le Web et `Wrap` pour les badges A4/A5 et coordonnées GPS afin d'éviter tout débordement (`overflow`) sur smartphone. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Écran Connexion complet | `mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart` | `_LoginScreenState` (L.19-214), `_obscurePassword` (L.24), `_isLoading` (L.25), `_submit()` (L.28-68), lien `/register` (L.181-196) |
| Écran Inscription complet | `mobile_app_flutter/lib/microservices_rsi2_client/Siddick/register_screen.dart` | `RegisterScreen` (L.16-254), `_submitRegister()` (L.42-92) |
| Routes `/login` et `/register` | `mobile_app_flutter/lib/main.dart` | `MaterialApp.routes` (L.46-50) |
| Menu Drawer Auth (`Se connecter` / `S'inscrire`) | `mobile_app_flutter/lib/widgets/app_drawer.dart` | `AppDrawer` (L.16-214), boutons `Se connecter` & `S'inscrire` (L.168-189) |
| Responsive Liste & Fix Overflow | `mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart` | `ConstrainedBox(maxWidth: 820)` (L.97), `Wrap(spacing: 8, runSpacing: 6)` (L.235-248) |
| Backend métadonnées UI | `backend_api/microservices_rsi2/02_Siddick/login_form_receiver.py` | `preview_login_ui()` (L.10-38), `receive_form()` (L.40-61) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Comment évitez-vous qu'un utilisateur clique 5 fois sur "Se connecter" ? »**  
   *Réponse :* Montrer `login_screen.dart` (`_isLoading = true;` L.41 et `onPressed: _isLoading ? null : _submit` L.154) : le bouton devient inactif et affiche un spinner.
2. **« Comment basculez-vous l'affichage du mot de passe ? »**  
   *Réponse :* Montrer `login_screen.dart` (`obscureText: _obscurePassword` et `suffixIcon: IconButton` qui fait `setState(() => _obscurePassword = !_obscurePassword)`).
3. **« Que fait votre page d'inscription après la création du compte ? »**  
   *Réponse :* Montrer `register_screen.dart` L.64-83 : `AuthHttpClient.register()` reçoit directement un JWT (`201 Created`) du backend, l'enregistre dans `AuthSessionProvider.storeToken()` et ferme l'écran en revenant connecté.
4. **« Pourquoi utiliser `ConstrainedBox` et `Wrap` ? »**  
   *Réponse :* Sur écran PC large, `ConstrainedBox` empêche les cartes de s'étirer sur 1920 px. Sur smartphone étroit (`720x1600`), un `Row` causait un débordement de `78 pixels` : `Wrap` (`b3_b6_paginated_list.dart` L.235) passe proprement les coordonnées à la ligne.
5. **« Pourquoi `/siddick/receive-form` renvoie `"•" * len(password)` ? »**  
   *Réponse :* Montrer `02_Siddick/login_form_receiver.py` L.60 : pour ne jamais renvoyer un mot de passe en clair dans une réponse JSON ou des logs.
